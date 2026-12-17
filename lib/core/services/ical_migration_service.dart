import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../l10n/l10n.dart';
import '../../shared/widgets/adaptive/adaptive.dart';
import '../config/supabase_config.dart';
import '../theme/design_theme.dart';
import '../utils/toast_helper.dart';
import 'native/native_file_service.dart';

/// SharedPreferences key storing the calendars marked as "Erledigt" (id to
/// timestamp in ms). A calendar listed here is never shown again.
const kIcalMigrationDismissedKey = 'icalMigrationDismissed';

/// SharedPreferences key storing until when "Später" hides the notice (ms).
const kIcalMigrationSnoozedUntilKey = 'icalMigrationSnoozedUntil';

/// How long "Später" hides the notice.
const kIcalMigrationSnooze = Duration(days: 7);

/// One entry returned by Supabase RPC `my_ical_legacy_hits`.
class LegacyIcalHit {
  const LegacyIcalHit({
    required this.fn,
    required this.query,
    required this.lastSeen,
  });

  factory LegacyIcalHit.fromJson(Map<String, dynamic> json) {
    final parsedDate = DateTime.tryParse(json['last_seen']?.toString() ?? '');
    return LegacyIcalHit(
      fn: json['fn']?.toString() ?? '',
      query: json['query']?.toString() ?? '',
      lastSeen: parsedDate ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  final String fn;
  final String query;
  final DateTime lastSeen;
}

/// Stable identifier per calendar subscription so multiple fetches from
/// different devices, languages or `hideExcused` toggles collapse to one notice.
String legacyIcalHitId(LegacyIcalHit hit) {
  final params = Uri(query: hit.query).queryParameters;
  return [
    hit.fn,
    params['tenantId'] ?? '',
    params['personId'] ?? '',
    params['key'] ?? '',
    params['detailed'] ?? '',
  ].join('|');
}

/// Keeps only the newest hit per calendar subscription, capped at 3 feeds.
List<LegacyIcalHit> uniqueLegacyIcalFeeds(List<LegacyIcalHit> hits) {
  final byFeed = <String, LegacyIcalHit>{};
  for (final hit in hits) {
    if (hit.fn.isEmpty) continue;
    final id = legacyIcalHitId(hit);
    final known = byFeed[id];
    if (known == null || hit.lastSeen.isAfter(known.lastSeen)) {
      byFeed[id] = hit;
    }
  }
  return byFeed.values.take(3).toList();
}

/// Drops calendars marked as "Erledigt", then applies [uniqueLegacyIcalFeeds].
///
/// Old calendar apps keep fetching the old address for a while (other devices,
/// a group calendar someone else subscribed), so "Erledigt" hides a calendar
/// for good. Otherwise the notice would come back on every start.
List<LegacyIcalHit> filterOpenLegacyIcalHits(
  List<LegacyIcalHit> hits,
  Map<String, int> dismissedMs,
) {
  return uniqueLegacyIcalFeeds([
    for (final hit in hits)
      if (!dismissedMs.containsKey(legacyIcalHitId(hit))) hit,
  ]);
}

/// Whether "Später" still hides the notice at [now].
bool isIcalMigrationSnoozed(SharedPreferences prefs, DateTime now) {
  try {
    final until = prefs.getInt(kIcalMigrationSnoozedUntilKey);
    return until != null && now.millisecondsSinceEpoch < until;
  } catch (_) {
    return false;
  }
}

/// Extracts the `tenantId` query parameter from a legacy iCal hit, or null.
int? legacyIcalTenantId(LegacyIcalHit hit) =>
    int.tryParse(Uri(query: hit.query).queryParameters['tenantId'] ?? '');

/// Replacement subscription URL pointing to the current Attendix API host.
String legacyIcalReplacementLink(LegacyIcalHit hit, {String? baseUrl}) {
  final root = baseUrl ?? SupabaseConfig.supabaseUrl;
  return '$root/functions/v1/${hit.fn}?${hit.query}';
}

/// Formats one replacement entry with the group name above the URL (when
/// known) and an optional 1-based [index] for multiple feeds.
String legacyIcalDisplayEntry(
  LegacyIcalHit hit,
  String link, {
  Map<int, String> tenantNames = const {},
  int? index,
}) {
  final tenantId = legacyIcalTenantId(hit);
  final name = tenantId == null ? null : tenantNames[tenantId]?.trim();
  final hasName = name != null && name.isNotEmpty;
  if (index != null) {
    return hasName ? '$index. $name\n$link' : '$index. $link';
  }
  return hasName ? '$name\n$link' : link;
}

/// Checks once per app session via `my_ical_legacy_hits` whether the signed-in
/// user still uses old `supabase.co` calendar subscriptions and prompts them
/// with the new link (Ionic 4.19.18 / 4.19.22).
class IcalMigrationService {
  IcalMigrationService._();

  static final IcalMigrationService instance = IcalMigrationService._();

  bool _checked = false;

  bool get hasChecked => _checked;

  /// Resets the per-session guard (on account switch and in tests).
  void reset() {
    _checked = false;
  }

  Future<void> checkOnce({
    required SupabaseClient supabase,
    required BuildContext? Function() contextResolver,
    SharedPreferences? prefs,
    String? baseUrl,
    Future<void> Function(Uri uri)? openGuide,
    Future<Map<int, String>> Function()? tenantNamesResolver,
  }) async {
    if (_checked) return;
    _checked = true;
    final authUserId = supabase.auth.currentUser?.id;

    try {
      final storage = prefs ?? await SharedPreferences.getInstance();
      if (isIcalMigrationSnoozed(storage, DateTime.now())) return;

      final raw = await supabase.rpc('my_ical_legacy_hits');
      if (raw is! List || raw.isEmpty) return;

      final hits = raw
          .whereType<Map>()
          .map((e) => LegacyIcalHit.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      if (hits.isEmpty) return;

      final dismissed = _readDismissed(storage);
      final open = filterOpenLegacyIcalHits(hits, dismissed);
      if (open.isEmpty) return;

      var tenantNames = const <int, String>{};
      if (tenantNamesResolver != null) {
        try {
          tenantNames = await tenantNamesResolver();
        } catch (_) {}
      }
      if (supabase.auth.currentUser?.id != authUserId) return;

      final context = contextResolver();
      if (context == null || !context.mounted) return;

      await showIcalMigrationDialog(
        context,
        open,
        baseUrl: baseUrl,
        openGuide: openGuide,
        tenantNames: tenantNames,
        onDismissed: (ids) => _saveDismissed(storage, ids),
        onSnoozed: () => _saveSnooze(storage),
      );
    } catch (e) {
      debugPrint('[IcalMigration] check failed: $e');
    }
  }

  static Map<String, int> _readDismissed(SharedPreferences prefs) {
    try {
      final raw = prefs.getString(kIcalMigrationDismissedKey);
      if (raw == null || raw.isEmpty) return const {};
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const {};
      return {
        for (final entry in decoded.entries)
          if (entry.value is num) entry.key.toString(): (entry.value as num).toInt(),
      };
    } catch (_) {
      return const {};
    }
  }

  static Future<void> _saveSnooze(SharedPreferences prefs) async {
    try {
      final until = DateTime.now().add(kIcalMigrationSnooze);
      await prefs.setInt(
        kIcalMigrationSnoozedUntilKey,
        until.millisecondsSinceEpoch,
      );
    } catch (_) {}
  }

  static Future<void> _saveDismissed(
    SharedPreferences prefs,
    List<String> ids,
  ) async {
    try {
      final all = Map<String, int>.from(_readDismissed(prefs));
      final now = DateTime.now().millisecondsSinceEpoch;
      for (final id in ids) {
        all[id] = now;
      }
      await prefs.setString(kIcalMigrationDismissedKey, jsonEncode(all));
    } catch (_) {}
  }
}

String? _tenantLabel(LegacyIcalHit hit, Map<int, String> tenantNames) {
  final tenantId = legacyIcalTenantId(hit);
  final name = tenantId == null ? null : tenantNames[tenantId]?.trim();
  if (name == null || name.isEmpty) return null;
  return name;
}

/// Shows the non-dismissible migration notice dialog for affected calendar feeds.
Future<void> showIcalMigrationDialog(
  BuildContext context,
  List<LegacyIcalHit> hits, {
  required Future<void> Function(List<String> ids) onDismissed,
  Future<void> Function()? onSnoozed,
  String? baseUrl,
  Future<void> Function(Uri uri)? openGuide,
  Map<int, String> tenantNames = const {},
}) {
  final links = [
    for (final hit in hits) legacyIcalReplacementLink(hit, baseUrl: baseUrl),
  ];
  final isIos = Theme.of(context).platform == TargetPlatform.iOS;

  return showAppDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      final introText = (links.length == 1
              ? ctx.l10n.icalMigrationMessage('')
              : ctx.l10n.icalMigrationMessageMultiple(''))
          .trimRight();

      Future<bool> copy(String link) async {
        try {
          await Clipboard.setData(ClipboardData(text: link));
        } catch (_) {
          if (ctx.mounted) {
            ToastHelper.showError(ctx, ctx.l10n.settingsFlutterCopyLinkFailed);
          }
          return false;
        }
        if (ctx.mounted) {
          ToastHelper.showSuccess(ctx, ctx.l10n.settingsLinkCopied);
        }
        return true;
      }

      Future<void> launchGuide() async {
        final uri = Uri.parse(
          isIos
              ? 'https://support.apple.com/de-de/102301'
              : 'https://support.google.com/calendar/answer/37100?hl=de&co=GENIE.Platform%3DAndroid',
        );
        try {
          await (openGuide ?? NativeFileService.openLinkInApp)(uri);
        } catch (_) {}
      }

      return AppAlertDialog(
        title: Text(ctx.l10n.icalMigrationHeader),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(introText),
              const SizedBox(height: 14),
              for (var i = 0; i < links.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                _IcalLinkBox(
                  label: _tenantLabel(hits[i], tenantNames),
                  link: links[i],
                  copyTooltip: links.length == 1
                      ? ctx.l10n.settingsCopyLink
                      : ctx.l10n.icalMigrationCopyLinkN(i + 1),
                  onCopy: () => copy(links[i]),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: launchGuide,
            child: Text(ctx.l10n.settingsOpenGuide),
          ),
          TextButton(
            onPressed: () async {
              await onDismissed(hits.map(legacyIcalHitId).toList());
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: Text(ctx.l10n.icalMigrationDone),
          ),
          TextButton(
            onPressed: () async {
              await onSnoozed?.call();
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: Text(ctx.l10n.svcLater),
          ),
        ],
      );
    },
  );
}

class _IcalLinkBox extends StatefulWidget {
  const _IcalLinkBox({
    required this.label,
    required this.link,
    required this.copyTooltip,
    required this.onCopy,
  });

  final String? label;
  final String link;
  final String copyTooltip;
  final Future<bool> Function() onCopy;

  @override
  State<_IcalLinkBox> createState() => _IcalLinkBoxState();
}

class _IcalLinkBoxState extends State<_IcalLinkBox> {
  bool _copied = false;
  Timer? _resetTimer;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  Future<void> _handleCopy() async {
    final ok = await widget.onCopy();
    if (!ok || !mounted) return;
    _resetTimer?.cancel();
    setState(() => _copied = true);
    _resetTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.line),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.label != null) ...[
                    Text(
                      widget.label!,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: p.text,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 3),
                  ],
                  SelectableText(
                    widget.link,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: p.text2,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: _handleCopy,
              tooltip: widget.copyTooltip,
              style: IconButton.styleFrom(
                backgroundColor: _copied ? p.presentSoft : p.soft,
                foregroundColor: _copied ? p.present : p.softText,
                minimumSize: const Size(38, 38),
                fixedSize: const Size(38, 38),
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: Icon(
                _copied ? Icons.check_rounded : Icons.copy_rounded,
                size: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
