import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/enums.dart';
import '../models/plan/plan.dart';
import 'base_repository.dart';


/// Provider for LiveActivityRepository (without tenant; use
/// liveActivityRepositoryWithTenantProvider).
final liveActivityRepositoryProvider = Provider<LiveActivityRepository>((ref) {
  return LiveActivityRepository(ref);
});

/// Columns Ionic's LiveActivityService loads for running plans.
const String liveActivityAttendanceColumns =
    'id, date, plan, extra_plans, duration_days, share_plan, type_id, typeInfo, is_org_plan';

/// Data access for the iOS Live Activity (Ionic `live-activity.service.ts`).
///
/// Tables:
/// - attendance (`tenantId`): Termine with a plan around now
/// - notifications (one row per user, `id` = auth uid, no tenant column):
///   `live_activity` switch
/// - live_activity_tokens (`user_id`, no tenant column; RLS owner only):
///   ActivityKit push tokens
class LiveActivityRepository extends BaseRepository with TenantAwareRepository {
  LiveActivityRepository(super.ref);

  /// Which plans of the current tenant the Gemeinde App already shows as Live
  /// Activity for this user (edge function `live-skip-status`, same rule as
  /// live-activity-tick). Errors count as "none", so Attendix keeps showing them.
  Future<({bool orgPlans, bool groupPlans})> getGemeindeAppLiveSkip() async {
    try {
      final res = await supabase.functions.invoke(
        'live-skip-status',
        body: {'tenantId': currentTenantId},
      );
      final data = res.data;
      if (data is! Map) return (orgPlans: false, groupPlans: false);
      return (orgPlans: data['orgPlans'] == true, groupPlans: data['groupPlans'] == true);
    } catch (e, stack) {
      handleError(e, stack, 'getGemeindeAppLiveSkip');
      return (orgPlans: false, groupPlans: false);
    }
  }

  /// Termine of the current tenant with a plan whose date lies in
  /// [[from], [to]] (Ionic `runningPlans` query), excluding archived Termine.
  Future<List<PlanAttendance>> getPlanAttendancesBetween(DateTime from, DateTime to) async {
    try {
      final response = await supabase
          .from('attendance')
          .select(liveActivityAttendanceColumns)
          .eq('tenantId', currentTenantId)
          .not('archived', 'is', true)
          .gte('date', from.toUtc().toIso8601String())
          .lte('date', to.toUtc().toIso8601String())
          .not('plan', 'is', null);

      return (response as List)
          .map((e) => PlanAttendance.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e, stack) {
      handleError(e, stack, 'getPlanAttendancesBetween');
      rethrow;
    }
  }

  /// Attendance IDs from [attendanceIds] (already scoped to [currentTenantId])
  /// that a player may receive Live Activities for: when [showAllAttendances]
  /// is false, only Termine with an own `person_attendances` row; in both cases
  /// Termine where the player signed out (excused/absent) are excluded.
  Future<Set<int>> getPlayerVisibleAttendanceIds(
    int personId,
    List<int> attendanceIds, {
    required bool showAllAttendances,
  }) async {
    if (attendanceIds.isEmpty) return const {};
    try {
      // SEC: attendanceIds belong to currentTenantId; additionally scoped to
      // person_id and inner-joined attendance.tenantId = currentTenantId.
      final response = await supabase
          .from('person_attendances')
          .select('attendance_id, status, attendance:attendance_id!inner(tenantId)')
          .eq('person_id', personId)
          .eq('attendance.tenantId', currentTenantId)
          .inFilter('attendance_id', attendanceIds);

      final own = <int>{};
      final signedOut = <int>{};
      for (final raw in response as List) {
        final row = raw as Map<String, dynamic>;
        final attId = (row['attendance_id'] as num?)?.toInt();
        if (attId == null) continue;
        own.add(attId);
        final statusVal = (row['status'] as num?)?.toInt();
        final status = statusVal == null ? AttendanceStatus.neutral : AttendanceStatus.fromValue(statusVal);
        if (status == AttendanceStatus.excused || status == AttendanceStatus.absent) {
          signedOut.add(attId);
        }
      }
      if (showAllAttendances) {
        return {
          for (final id in attendanceIds)
            if (!signedOut.contains(id)) id,
        };
      }
      return own.difference(signedOut);
    } catch (e, stack) {
      handleError(e, stack, 'getPlayerVisibleAttendanceIds');
      rethrow;
    }
  }

  /// `notifications.live_activity` of the user; null/true = on.
  Future<bool> isLiveActivityEnabled(String userId) async {
    try {
      // notifications has no tenantId: one row per user (id = auth uid)
      final data = await supabase
          .from('notifications')
          .select('live_activity')
          .eq('id', userId)
          .maybeSingle();
      return data?['live_activity'] != false;
    } catch (e, stack) {
      handleError(e, stack, 'isLiveActivityEnabled');
      rethrow;
    }
  }

  /// Stores an ActivityKit token (Ionic `saveToken`).
  ///
  /// kind 'start' = push-to-start token of the device (attendance_id 0,
  /// plan_key ''); kind 'update' = token of one running Live Activity.
  Future<void> saveToken({
    required String userId,
    required String kind,
    required String token,
    required String platform,
    int attendanceId = 0,
    String planKey = '',
  }) async {
    try {
      // live_activity_tokens has no tenantId: rows belong to the user
      // (user_id, RLS `user_id = auth.uid()`), like device_tokens.
      await supabase.from('live_activity_tokens').upsert({
        'user_id': userId,
        'kind': kind,
        'attendance_id': attendanceId,
        'plan_key': planKey,
        'token': token,
        'platform': platform,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id,kind,attendance_id,plan_key');
    } catch (e, stack) {
      handleError(e, stack, 'saveToken');
      rethrow;
    }
  }

  /// SOL_FIX15: deletes this device's token rows of [userId] on logout.
  /// live_activity_tokens has no tenant column (rows belong to the user,
  /// RLS `user_id = auth.uid()`): scoped by user_id and the device's tokens,
  /// so the user's other devices keep theirs.
  Future<void> removeTokens({
    required String userId,
    required List<String> tokens,
  }) async {
    if (tokens.isEmpty) return;
    try {
      await supabase
          .from('live_activity_tokens')
          .delete()
          .eq('user_id', userId)
          .inFilter('token', tokens);
    } catch (e, stack) {
      handleError(e, stack, 'removeTokens');
      rethrow;
    }
  }
}
