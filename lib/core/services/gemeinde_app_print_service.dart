import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show FileOptions, SupabaseClient;

import '../config/supabase_config.dart';
import '../providers/organisation_providers.dart';
import '../providers/tenant_providers.dart';
import 'gemeinde_app_chat_service.dart';

/// Same limit as the download in the Gemeinde App.
const gemeindeAppPrintMaxBytes = 25 * 1024 * 1024;

class GemeindeAppTray {
  const GemeindeAppTray({required this.source, this.name, this.level, this.mediaSize});

  factory GemeindeAppTray.fromJson(Map<dynamic, dynamic> json) => GemeindeAppTray(
        source: '${json['source']}',
        name: json['name'] as String?,
        level: (json['level'] as num?)?.toInt(),
        mediaSize: json['media_size'] as String?,
      );

  final String source;
  final String? name;

  /// 0 = empty, null = unknown.
  final int? level;

  /// "a4", "a5" …
  final String? mediaSize;
}

/// A printer the user may use in the Gemeinde App.
class GemeindeAppPrinter {
  const GemeindeAppPrinter({
    required this.id,
    required this.name,
    this.favorite = false,
    this.site = '',
    this.location = '',
    this.supportsDuplex = false,
    this.colorAllowed = false,
    this.online = true,
    this.trays = const [],
    this.anywhere = false,
    this.onSiteNetwork = false,
    this.wifiSsid,
  });

  factory GemeindeAppPrinter.fromJson(Map<dynamic, dynamic> json) => GemeindeAppPrinter(
        id: '${json['id']}',
        name: '${json['name'] ?? ''}',
        favorite: json['favorite'] == true,
        site: '${json['site'] ?? ''}',
        location: '${json['location'] ?? ''}',
        supportsDuplex: json['supports_duplex'] == true,
        colorAllowed: json['color_allowed'] == true,
        online: json['online'] == true,
        trays: [
          for (final t in json['trays'] as List? ?? const [])
            if (t is Map) GemeindeAppTray.fromJson(t),
        ],
        anywhere: json['anywhere'] == true,
        onSiteNetwork: json['on_site_network'] == true,
        wifiSsid: json['wifi_ssid'] as String?,
      );

  final String id;
  final String name;
  final bool favorite;
  final String site;
  final String location;
  final bool supportsDuplex;
  final bool colorAllowed;
  final bool online;
  final List<GemeindeAppTray> trays;

  /// Prints from everywhere; otherwise only from the Wi-Fi of the building.
  final bool anywhere;
  final bool onSiteNetwork;
  final String? wifiSsid;

  bool get mayPrintHere => anywhere || onSiteNetwork;

  /// "Speyer · Büro".
  String get place => [
        if (site.isNotEmpty) '${site[0].toUpperCase()}${site.substring(1)}',
        if (location.isNotEmpty) location,
      ].join(' · ');
}

/// The printers with the time they were read ("online" gets old).
class GemeindeAppPrinters {
  GemeindeAppPrinters(this.list, {DateTime? loadedAt}) : loadedAt = loadedAt ?? DateTime.now();

  final List<GemeindeAppPrinter> list;
  final DateTime loadedAt;

  bool get isOld => DateTime.now().difference(loadedAt) > const Duration(minutes: 1);
}

class GemeindeAppPrintJob {
  const GemeindeAppPrintJob({
    required this.printer,
    this.copies = 1,
    this.duplex = false,
    this.color = false,
    this.pages = '',
    this.mediaSource,
  });

  final GemeindeAppPrinter printer;
  final int copies;
  final bool duplex;
  final bool color;

  /// "1-3, 5"; empty = all pages.
  final String pages;

  /// Null = automatic.
  final String? mediaSource;
}

/// Chosen without a tap: the favourite, else the only printer.
GemeindeAppPrinter? preselectPrinter(List<GemeindeAppPrinter> printers) =>
    printers.where((p) => p.favorite).firstOrNull ?? (printers.length == 1 ? printers.first : null);

/// The tray holding the file's paper size (A5, A3 …); A4 stays automatic,
/// like in the Gemeinde App.
String? suggestTray(String? pageSize, List<GemeindeAppTray> trays) {
  if (pageSize == null || pageSize.isEmpty || pageSize == 'a4') return null;
  return trays.where((t) => t.mediaSize == pageSize && t.level != 0).firstOrNull?.source;
}

/// The file is larger than the Gemeinde App takes.
class GemeindeAppPrintTooLarge implements Exception {
  const GemeindeAppPrintTooLarge();
}

/// Printing on the church printers through the Gemeinde App (edge function
/// `gemeinde-app-chat`). Printers, shares and the job log stay there.
class GemeindeAppPrintService {
  GemeindeAppPrintService(this._supabase, this._chat);

  static const _bucket = 'attendances';

  final SupabaseClient _supabase;
  final GemeindeAppChatService _chat;

  /// The user's printers, favourite first; empty when the Gemeinde App does
  /// not know the account.
  Future<List<GemeindeAppPrinter>> printers(int tenantId) async {
    final data = await _chat.call({'action': 'printers', 'tenantId': tenantId});
    final list = data is Map ? data['printers'] : null;
    return [
      for (final p in list is List ? list : const [])
        if (p is Map) GemeindeAppPrinter.fromJson(p),
    ];
  }

  /// Remembers the favourite printer (null = none).
  Future<void> setFavorite(int tenantId, String? printerId) async {
    await _chat.call({'action': 'print_favorite', 'tenantId': tenantId, 'printerId': printerId});
  }

  /// Hands the PDF to the Gemeinde App and prints it.
  Future<void> print(int tenantId, Uint8List pdf, String name, GemeindeAppPrintJob job) async {
    if (pdf.length > gemeindeAppPrintMaxBytes) throw const GemeindeAppPrintTooLarge();
    // Signed upload: members have no write access to the storage of their own.
    final slot = await _chat.call({'action': 'print_upload', 'tenantId': tenantId});
    final path = slot is Map ? slot['path'] : null;
    final token = slot is Map ? slot['token'] : null;
    if (path is! String || token is! String) throw const GemeindeAppChatException(null);
    final storage = _supabase.storage.from(_bucket);
    await storage.uploadBinaryToSignedUrl(path, token, pdf, const FileOptions(contentType: 'application/pdf'));
    final title = name.length > 190 ? name.substring(0, 190) : name;
    final file = await _chat.call({
      'action': 'print_file',
      'tenantId': tenantId,
      'name': '$title.pdf',
      'path': path,
      'url': storage.getPublicUrl(path),
    });
    final uploadId = file is Map ? file['id'] : null;
    if (uploadId == null) throw const GemeindeAppChatException(null);
    final pages = job.pages.trim();
    final tray = job.mediaSource ?? suggestTray((file as Map)['page_size'] as String?, job.printer.trays);
    await _chat.call({
      'action': 'print',
      'tenantId': tenantId,
      'uploadId': uploadId,
      'printerId': job.printer.id,
      'copies': job.copies,
      'duplex': job.duplex && job.printer.supportsDuplex,
      'color': job.color && job.printer.colorAllowed,
      if (pages.isNotEmpty) 'pages': pages,
      if (tray != null) 'mediaSource': tray,
    });
  }
}

final gemeindeAppPrintServiceProvider = Provider<GemeindeAppPrintService>((ref) {
  return GemeindeAppPrintService(ref.watch(supabaseClientProvider), ref.watch(gemeindeAppChatServiceProvider));
});

/// The church printers of the signed-in user in the current group; empty
/// outside the linked organisations (FECG Speyer, FECG Schwegenheim).
final gemeindeAppPrintersProvider = FutureProvider<GemeindeAppPrinters>((ref) async {
  final userId = ref.watch(currentAuthUserIdProvider);
  final tenantId = ref.watch(currentTenantIdProvider);
  if (userId == null || tenantId == null) return GemeindeAppPrinters(const []);
  final org = await ref.watch(currentOrganisationProvider.future);
  if (!(org?.fecgLinkEnabled ?? false)) return GemeindeAppPrinters(const []);
  final printers =
      await ref.watch(gemeindeAppPrintServiceProvider).printers(tenantId).timeout(const Duration(seconds: 5));
  return GemeindeAppPrinters(printers);
});

/// Shows the print entries next to the PDF exports: only for people with a
/// church printer, everyone else keeps the plain export.
final hasGemeindeAppPrintersProvider = Provider<bool>(
  (ref) => ref.watch(gemeindeAppPrintersProvider).valueOrNull?.list.isNotEmpty ?? false,
);
