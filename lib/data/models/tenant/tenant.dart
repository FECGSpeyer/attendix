import 'package:freezed_annotation/freezed_annotation.dart';
import '../../../core/constants/enums.dart';
import '../../../l10n/l10n.dart';
import '../attendance/attendance.dart';

part 'tenant.freezed.dart';
part 'tenant.g.dart';

/// Tenant model - represents an organization/group in the system
@freezed
class Tenant with _$Tenant {
  const factory Tenant({
    int? id,
    @JsonKey(name: 'created_at') DateTime? createdAt,
    required String shortName,
    required String longName,
    @Default(false) bool maintainTeachers,
    @Default(false) bool showHolidays,
    @Default('') String type,
    @Default(true) bool withExcuses,
    String? practiceStart,
    String? practiceEnd,
    String? seasonStart,
    @Default(false) bool? parents,
    @Default(false) bool betaProgram,
    @Default(false) bool showMembersList, // DB_FIX: column "showMembersList"
    String? region,
    int? role,
    @JsonKey(name: 'song_sharing_id') String? songSharingId,
    @JsonKey(name: 'additional_fields') List<ExtraField>? additionalFields,
    String? perc,
    String? percColor,
    @JsonKey(name: 'register_id') String? registerId,
    @JsonKey(name: 'auto_approve_registrations') @Default(false) bool autoApproveRegistrations,
    @JsonKey(name: 'registration_fields') List<String>? registrationFields,
    @Default(false) bool? favorite,
    @JsonKey(name: 'critical_rules') List<CriticalRule>? criticalRules,
    @Default('Europe/Berlin') String timezone,
    // SETTINGS_EXT: Zusatzfelder für Werke + Dateiablage (files bucket)
    @JsonKey(name: 'song_additional_fields') List<ExtraField>? songAdditionalFields,
    @JsonKey(name: 'files_enabled') @Default(false) bool filesEnabled,
    @JsonKey(name: 'files_shared') @Default(false) bool filesShared,
    /// Speicherlimit der Dateiablage in Bytes, null = unbegrenzt.
    @JsonKey(name: 'files_max_bytes') int? filesMaxBytes,
    // ATTENDANCE_SIGNOUT: show all Termine on the signout page, excuse reasons
    @JsonKey(name: 'show_all_attendances') @Default(false) bool showAllAttendances,
    @JsonKey(name: 'show_all_attendances_info_text') String? showAllAttendancesInfoText,
    @JsonKey(name: 'absence_reasons') List<String>? absenceReasons,
    @JsonKey(name: 'late_reasons') List<String>? lateReasons,
    // DUTY: "Meine Termine" als Dienstplan-Ansicht
    @JsonKey(name: 'duty_view') @Default(false) bool dutyView,
    // SETTINGS2: schicht-/arbeitsbedingt entschuldigt zählt als anwesend
    @JsonKey(name: 'shift_excused_as_present') @Default(false) bool shiftExcusedAsPresent,
    // Chat-Assistent: switched on per tenant by an admin (default off).
    @JsonKey(name: 'ai_assistant_enabled') @Default(false) bool aiAssistantEnabled,
  }) = _Tenant;

  factory Tenant.fromJson(Map<String, dynamic> json) => _$TenantFromJson(json);
}

/// Helper extension for Tenant
extension TenantExtension on Tenant {
  /// Get display name (shortName or longName)
  String get name => shortName.isNotEmpty ? shortName : longName;
  
  /// Get description
  String? get description => longName.isNotEmpty && longName != shortName ? longName : null;
  
  /// Get image URL (placeholder for now)
  String? get imageUrl => null;
}

/// Extra field configuration for dynamic forms
@freezed
class ExtraField with _$ExtraField {
  const factory ExtraField({
    required String id,
    required String name,
    required String type,
    dynamic defaultValue,
    List<String>? options,
    // SETTINGS_EXT: Sichtbarkeit/Bearbeitbarkeit für Mitglieder + Anzeige
    bool? visibleToPlayers,
    bool? editableByPlayers,
    /// 'chip' | 'underneath'
    String? displayMode,
  }) = _ExtraField;

  factory ExtraField.fromJson(Map<String, dynamic> json) =>
      _$ExtraFieldFromJson(json);
}

/// Critical rule operator
enum CriticalRuleOperator {
  @JsonValue('AND')
  and,
  @JsonValue('OR')
  or,
}

/// Critical rule threshold type
enum CriticalRuleThresholdType {
  @JsonValue('count')
  count,
  @JsonValue('percentage')
  percentage,
}

/// Critical rule period type
enum CriticalRulePeriodType {
  @JsonValue('days')
  days,
  @JsonValue('season')
  season,
  @JsonValue('all')
  allTime,
}

/// Critical rule for attendance monitoring
@freezed
class CriticalRule with _$CriticalRule {
  const factory CriticalRule({
    required String id,
    String? name,
    @JsonKey(name: 'attendance_type_ids') required List<String> attendanceTypeIds,
    required List<int> statuses,
    @JsonKey(name: 'threshold_type') required CriticalRuleThresholdType thresholdType,
    // Ionic allows decimals (e.g. 33.5 %), so keep the stored number as is.
    @JsonKey(name: 'threshold_value') required num thresholdValue,
    @JsonKey(name: 'period_type') CriticalRulePeriodType? periodType,
    @JsonKey(name: 'period_days') int? periodDays,
    // "Seit dem letzten Termin dieser Art(en)" (e.g. Vortrag): stored with
    // period_type 'all' so older apps still read the rule; non-empty = the
    // rule counts after the newest past Termin of one of these types
    // (Ionic 4.19.54, `evaluate-critical-rules/period.ts`).
    @JsonKey(name: 'since_type_ids') List<String>? sinceTypeIds,
    required CriticalRuleOperator operator,
    @Default(true) bool enabled,
  }) = _CriticalRule;

  factory CriticalRule.fromJson(Map<String, dynamic> json) =>
      _$CriticalRuleFromJson(json);
}

/// Ionic general.page `getAvailableStatuses` (status options of a rule).
const criticalRuleStatuses = [
  AttendanceStatus.present,
  AttendanceStatus.absent,
  AttendanceStatus.excused,
  AttendanceStatus.late,
  AttendanceStatus.lateExcused,
];

/// Ionic general.page `getStatusName`.
String criticalRuleStatusName(int status, [AppLocalizations? l10n]) {
  final t = l10n ?? l10nWithoutContext;
  return switch (status) {
    1 => t.commonStatusPresent,
    4 => t.commonStatusAbsent,
    2 => t.commonStatusExcused,
    3 => t.commonStatusLateShort,
    5 => t.generalSettingsLateExcusedShort,
    0 => t.generalSettingsNeutral,
    _ => t.commonUnknown,
  };
}

/// Extension for CriticalRule
extension CriticalRuleExtension on CriticalRule {
  /// Threshold, statuses and period of the rule, e.g.
  /// "3x Abwesend, Verspätet in 30 Tagen".
  String get description {
    final l10n = l10nWithoutContext;
    final threshold = thresholdType == CriticalRuleThresholdType.count
        ? '${thresholdValue}x'
        : '$thresholdValue%';
    final statusNames =
        statuses.map((s) => criticalRuleStatusName(s, l10n)).join(', ');
    final period = (sinceTypeIds?.isNotEmpty ?? false) ? l10n.rdCriticalPeriodSinceAny : switch (periodType) {
      CriticalRulePeriodType.days => l10n.homeDashboardInDays(periodDays ?? 30),
      CriticalRulePeriodType.season => l10n.coreFlutterRuleSinceSeasonStart,
      CriticalRulePeriodType.allTime => l10n.coreFlutterRuleOverall,
      // Ionic fallback for legacy rules without period_type (the edge
      // function counts their period_days, otherwise all time).
      null => periodDays != null
          ? l10n.homeDashboardInDays(periodDays!)
          : l10n.coreFlutterRuleOverall,
    };
    return '$threshold $statusNames $period';
  }

  /// Ionic general.page `getCriticalRuleDescription`, e.g.
  /// "Name: 3x Abwesend, Verspätet in 30 Tagen (Probe, Konzert)" – the
  /// names of [types] in the rule, or "Alle Typen" for none. Without
  /// parentheses when no type name resolves (types loading or failed).
  String describe(List<AttendanceType> types) {
    final typeNames = attendanceTypeIds.isNotEmpty
        ? types
            .where((t) => attendanceTypeIds.contains(t.id))
            .map((t) => t.name)
            .join(', ')
        : l10nWithoutContext.generalSettingsAllTypes;
    final prefix = (name ?? '').isNotEmpty ? '$name: ' : '';
    if (typeNames.isEmpty) return '$prefix$description';
    return '$prefix$description ($typeNames)';
  }

  /// Display name (name or auto-generated description)
  String get displayName => name ?? description;
}

/// Tenant user association
@freezed
class TenantUser with _$TenantUser {
  const factory TenantUser({
    int? id,
    @JsonKey(name: 'created_at') DateTime? createdAt,
    required int tenantId,
    required String userId,
    required int role,
    String? email,
    @JsonKey(name: 'telegram_chat_id') String? telegramChatId,
    @Default(false) bool favorite,
    @JsonKey(name: 'parent_id') int? parentId,
  }) = _TenantUser;

  factory TenantUser.fromJson(Map<String, dynamic> json) =>
      _$TenantUserFromJson(json);
}

/// Extension for TenantUser
extension TenantUserExtension on TenantUser {
  Role get roleEnum => Role.fromValue(role);
  bool get isAdmin => roleEnum.isAdmin;
  bool get canEdit => roleEnum.canEdit;
}