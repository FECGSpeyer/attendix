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
  const GemeindeAppChats({required this.linked, required this.chats, this.message});

  final bool linked;
  final List<GemeindeAppChat> chats;

  /// Text of the Gemeinde App (e.g. why the group is not linked).
  final String? message;
}

/// Answer of `connect` / `connect_status` ("Mit der Gemeinde App verbinden").
class GemeindeAppConnect {
  const GemeindeAppConnect({required this.linked, this.name, this.code, this.url, this.expiresAt});

  final bool linked;

  /// Name of the Gemeinde App account once linked.
  final String? name;

  /// 6-digit code to type in the Gemeinde App ("Mein Profil › Verknüpfte Konten").
  final String? code;

  /// App link that opens the confirmation in the Gemeinde App.
  final String? url;
  final DateTime? expiresAt;

  bool expiredAt(DateTime now) => expiresAt != null && expiresAt!.isBefore(now);

  factory GemeindeAppConnect.fromJson(Object? data) {
    final map = data is Map ? data : const {};
    String? str(Object? v) => v is String && v.isNotEmpty ? v : null;
    final expires = str(map['expiresAt']);
    return GemeindeAppConnect(
      linked: map['linked'] == true,
      name: str(map['name']),
      code: str(map['code']),
      url: str(map['url']),
      expiresAt: expires == null ? null : DateTime.tryParse(expires),
    );
  }
}

/// The chat to preselect: the last one used in this group if it is still
/// offered, else the first.
String? preselectGemeindeAppChat(List<GemeindeAppChat> chats, String? last) {
  if (chats.isEmpty) return null;
  for (final c in chats) {
    if (c.id == last) return c.id;
  }
  return chats.first.id;
}

/// "482917" -> "482 917".
String formatGemeindeAppCode(String? code) {
  final c = (code ?? '').replaceAll(RegExp(r'\D'), '');
  return c.length == 6 ? '${c.substring(0, 3)} ${c.substring(3)}' : c;
}

/// The call was refused or failed; [message] is shown to the user as is.
class GemeindeAppChatException implements Exception {
  const GemeindeAppChatException(this.message, {this.code});

  /// Message of the edge function (null: use the generic "failed" text).
  final String? message;

  /// Error code of the edge function; `no_account` when the Gemeinde App
  /// does not know this account yet (offer "Mit der Gemeinde App verbinden").
  final String? code;

  bool get noAccount => code == 'no_account';

  @override
  String toString() => message ?? 'GemeindeAppChatException';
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

/// Sends the attendance card, a plan, a file or a link into a chat of the Gemeinde App group
/// linked to this group (edge function `gemeinde-app-chat`, which checks the
/// role and signs the call to the Gemeinde App). Ionic
/// `GemeindeAppChatService`.
class GemeindeAppChatService {
  GemeindeAppChatService(this._supabase);

  final SupabaseClient _supabase;

  Future<dynamic> _call(Map<String, dynamic> body) async {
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

  /// The chats of the linked group; `linked` false when it is not linked.
  Future<GemeindeAppChats> chats(int tenantId) async {
    final data = await _call({'action': 'chats', 'tenantId': tenantId});
    final map = data is Map ? data : const {};
    final message = map['message'];
    return GemeindeAppChats(
      linked: map['linked'] == true,
      message: message is String && message.isNotEmpty ? message : null,
      chats: [
        for (final c in (map['chats'] as List? ?? const []))
          if (c is Map) GemeindeAppChat(id: '${c['id']}', title: '${c['title']}'),
      ],
    );
  }

  /// Starts "Mit der Gemeinde App verbinden": code and link, or `linked`
  /// when the account is already known.
  Future<GemeindeAppConnect> connect(int tenantId) async =>
      GemeindeAppConnect.fromJson(await _call({'action': 'connect', 'tenantId': tenantId}));

  /// Whether the account got confirmed in the Gemeinde App meanwhile.
  Future<GemeindeAppConnect> connectStatus(int tenantId) async =>
      GemeindeAppConnect.fromJson(await _call({'action': 'connect_status', 'tenantId': tenantId}));

  Future<void> sendCard(int tenantId, String chatId, int attendanceId, {String? text}) async {
    await _call({
      'action': 'card',
      'tenantId': tenantId,
      'chatId': chatId,
      'attendanceId': attendanceId,
      if (_clean(text) != null) 'text': _clean(text),
    });
  }

  /// A plain message (a link to a Werk or a plan).
  Future<void> sendText(int tenantId, String chatId, String text) async {
    await _call({'action': 'text', 'tenantId': tenantId, 'chatId': chatId, 'text': text});
  }

  static String? _clean(String? text) {
    final t = text?.trim() ?? '';
    return t.isEmpty ? null : t;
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
    String? text,
  }) async {
    final path = 'gemeinde-app/${DateTime.now().millisecondsSinceEpoch}_${100 + Random().nextInt(900)}$extension';
    await _supabase.storage.from('attendances').uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(upsert: true, contentType: contentType),
        );
    final url = _supabase.storage.from('attendances').getPublicUrl(path);
    try {
      await sendUrl(tenantId, chatId, url, name: '$name$extension', contentType: contentType, text: text);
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

  Future<void> sendUrl(
    int tenantId,
    String chatId,
    String url, {
    required String name,
    String? contentType,
    String? text,
  }) async {
    await _call({
      'action': 'file',
      'tenantId': tenantId,
      'chatId': chatId,
      'url': url,
      'name': name,
      if (contentType != null) 'contentType': contentType,
      if (_clean(text) != null) 'text': _clean(text),
    });
  }
}

final gemeindeAppChatServiceProvider = Provider<GemeindeAppChatService>((ref) {
  return GemeindeAppChatService(ref.watch(supabaseClientProvider));
});
