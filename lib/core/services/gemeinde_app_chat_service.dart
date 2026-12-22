import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/organisation/organisation.dart';
import '../config/supabase_config.dart';
import '../constants/enums.dart';

/// A chat of the linked Gemeinde App group the user may write to.
class GemeindeAppChat {
  const GemeindeAppChat({required this.id, required this.title});

  final String id;
  final String title;
}

/// Answer of the `chats` action.
class GemeindeAppChats {
  const GemeindeAppChats({required this.linked, required this.chats});

  final bool linked;
  final List<GemeindeAppChat> chats;
}

/// The call was refused or failed; [message] is shown to the user as is.
class GemeindeAppChatException implements Exception {
  const GemeindeAppChatException(this.message, {this.code});

  /// Message of the edge function (null: use the generic "failed" text).
  final String? message;

  /// Machine-readable reason, e.g. `no_account`.
  final String? code;

  /// The Gemeinde App does not know this Attendix account yet: offer
  /// "Mit der Gemeinde App verbinden".
  bool get noAccount => code == 'no_account';

  @override
  String toString() => message ?? 'GemeindeAppChatException';
}

/// Answer of the `connect` and `connect_status` actions.
class GemeindeAppConnection {
  const GemeindeAppConnection({required this.linked, this.name, this.code, this.url});

  factory GemeindeAppConnection.fromAnswer(dynamic data) {
    final map = data is Map ? data : const {};
    String? text(String key) {
      final value = map[key];
      return value is String && value.isNotEmpty ? value : null;
    }

    return GemeindeAppConnection(
      linked: map['linked'] == true,
      name: text('name'),
      code: text('code'),
      url: text('url'),
    );
  }

  final bool linked;

  /// The connected account of the Gemeinde App.
  final String? name;

  /// Six digits to type into the Gemeinde App (valid for 10 minutes).
  final String? code;

  /// Link that confirms the connection in the Gemeinde App.
  final String? url;
}

/// "482917" → "482 917".
String formatConnectCode(String? code) {
  final digits = (code ?? '').replaceAll(RegExp(r'\D'), '');
  return digits.length == 6 ? '${digits.substring(0, 3)} ${digits.substring(3)}' : digits;
}

/// Roles that lead a group (same as the Telegram card) and may write into the
/// Gemeinde App chat.
const gemeindeAppSenderRoles = {
  Role.admin,
  Role.helper,
  Role.responsible,
  Role.voiceLeader,
  Role.voiceLeaderHelper,
};

/// Offer "In die Gemeinde App senden": organisation linked and the user leads
/// the group (Ionic `canSendToGemeindeApp`).
bool canSendToGemeindeApp(Organisation? org, Role role) =>
    (org?.fecgLinkEnabled ?? false) && gemeindeAppSenderRoles.contains(role);

/// Sends the attendance card or a file into a chat of the Gemeinde App group
/// linked to this group (edge function `gemeinde-app-chat`, which checks the
/// role and signs the call to the Gemeinde App). Ionic
/// `GemeindeAppChatService`.
class GemeindeAppChatService {
  GemeindeAppChatService(this._supabase);

  final SupabaseClient _supabase;

  /// Calls the edge function; also used for printing.
  Future<dynamic> call(Map<String, dynamic> body) async {
    try {
      final response = await _supabase.functions.invoke('gemeinde-app-chat', body: body);
      return response.data;
    } on FunctionException catch (e) {
      final details = e.details;
      final message = details is Map ? details['message'] : null;
      final code = details is Map ? details['error'] : null;
      throw GemeindeAppChatException(
        message is String && message.isNotEmpty ? message : null,
        code: code is String ? code : null,
      );
    }
  }

  /// Starts "Mit der Gemeinde App verbinden": code and link, or linked when
  /// the account already is.
  Future<GemeindeAppConnection> connect(int tenantId) async =>
      GemeindeAppConnection.fromAnswer(await call({'action': 'connect', 'tenantId': tenantId}));

  Future<GemeindeAppConnection> connectStatus(int tenantId) async =>
      GemeindeAppConnection.fromAnswer(await call({'action': 'connect_status', 'tenantId': tenantId}));

  /// The chats of the linked group; `linked` false when it is not linked.
  Future<GemeindeAppChats> chats(int tenantId) async {
    final data = await call({'action': 'chats', 'tenantId': tenantId});
    final map = data is Map ? data : const {};
    return GemeindeAppChats(
      linked: map['linked'] == true,
      chats: [
        for (final c in (map['chats'] as List? ?? const []))
          if (c is Map) GemeindeAppChat(id: '${c['id']}', title: '${c['title']}'),
      ],
    );
  }

  Future<void> sendCard(int tenantId, String chatId, int attendanceId) async {
    await call({'action': 'card', 'tenantId': tenantId, 'chatId': chatId, 'attendanceId': attendanceId});
  }

  /// Sends the run sheet as a plan card (not a file): the Gemeinde App shows
  /// its current state to every chat member. [planUid] is the bridge id
  /// (`att-<attendanceId>-<planIndex>`), see [gemeindeAppPlanUid].
  Future<void> sendPlan(int tenantId, String chatId, String planUid) async {
    await call({'action': 'plan', 'tenantId': tenantId, 'chatId': chatId, 'plan': planUid});
  }

  /// Uploads the bytes shortly to the storage (like the Telegram flow) and lets
  /// the Gemeinde App fetch them.
  Future<void> sendBytes(
    int tenantId,
    String chatId,
    Uint8List bytes, {
    required String name,
    required String extension,
    required String contentType,
  }) async {
    final path = 'gemeinde-app/${DateTime.now().millisecondsSinceEpoch}_${100 + Random().nextInt(900)}$extension';
    await _supabase.storage.from('attendances').uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(upsert: true, contentType: contentType),
        );
    final url = _supabase.storage.from('attendances').getPublicUrl(path);
    try {
      await sendUrl(tenantId, chatId, url, name: '$name$extension', contentType: contentType);
    } finally {
      Future<void>.delayed(const Duration(seconds: 15), () async {
        try {
          await _supabase.storage.from('attendances').remove([path]);
        } catch (_) {
          // best effort clean-up
        }
      });
    }
  }

  Future<void> sendUrl(int tenantId, String chatId, String url, {required String name, String? contentType}) async {
    await call({
      'action': 'file',
      'tenantId': tenantId,
      'chatId': chatId,
      'url': url,
      'name': name,
      if (contentType != null) 'contentType': contentType,
    });
  }
}

final gemeindeAppChatServiceProvider = Provider<GemeindeAppChatService>((ref) {
  return GemeindeAppChatService(ref.watch(supabaseClientProvider));
});

/// Id under which the Gemeinde App knows a plan of an Termin (fecg-bridge
/// `att-<attendanceId>-<index>`, index into `[plan, ...extraPlans]`), or null
/// when the Termin is not saved yet.
String? gemeindeAppPlanUid(int? attendanceId, int planIndex) =>
    attendanceId == null || planIndex < 0 ? null : 'att-$attendanceId-$planIndex';
