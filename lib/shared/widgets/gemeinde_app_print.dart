import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/tenant_providers.dart';
import '../../core/services/error_reporter.dart';
import '../../core/services/gemeinde_app_chat_service.dart';
import '../../core/services/gemeinde_app_print_service.dart';
import '../../core/services/native/native_file_service.dart';
import '../../core/theme/design_theme.dart';
import '../../core/utils/toast_helper.dart';
import '../../features/attendance/presentation/widgets/event/form_widgets.dart' show RdFieldRow, rdInputDecoration;
import '../../l10n/l10n.dart';
import 'adaptive/adaptive.dart' show AppActionSheetAction, showAppActionSheet;
import 'components/components.dart';

/// One layout of the thing to print (A4, 2 × A5 …).
typedef GemeindeAppPrintOption = ({String label, Future<Uint8List> Function() build});

enum GemeindeAppPrintOutcome {
  sent,

  /// The user wants the system print dialog.
  other,
  cancelled,
}

/// Church printing for everything that goes through
/// [NativeFileService.printPdf]: the print window first, the system dialog
/// behind "Anderer Drucker".
class GemeindeAppPrinting implements ChurchPrinting {
  GemeindeAppPrinting(this._ref, this._context);

  final WidgetRef _ref;
  final BuildContext? Function() _context;

  /// The printers, read again when the last answer is old or failed. Empty
  /// when the Gemeinde App does not answer: printing must never hang on it.
  Future<List<GemeindeAppPrinter>> _printers() async {
    final last = _ref.read(gemeindeAppPrintersProvider);
    if (last.hasError || (last.valueOrNull?.isOld ?? false)) _ref.invalidate(gemeindeAppPrintersProvider);
    try {
      final printers = await _ref.read(gemeindeAppPrintersProvider.future).timeout(const Duration(seconds: 6));
      return printers.list;
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<bool> available() async => (await _printers()).isNotEmpty;

  @override
  Future<bool> print(Uint8List pdf, String name) async {
    final printers = await _printers();
    final context = _context();
    if (printers.isEmpty || context == null || !context.mounted) return false;
    final outcome = await showGemeindeAppPrintSheet(
      context,
      printers: printers,
      title: name.replaceFirst(RegExp(r'\.pdf$', caseSensitive: false), ''),
      options: [(label: 'PDF', build: () async => pdf)],
      otherPrinter: true,
    );
    return outcome != GemeindeAppPrintOutcome.other;
  }
}

/// Print window for the church printers (Ionic `GemeindeAppPrintComponent`).
Future<GemeindeAppPrintOutcome> showGemeindeAppPrintSheet(
  BuildContext context, {
  required List<GemeindeAppPrinter> printers,
  required String title,
  required List<GemeindeAppPrintOption> options,
  bool otherPrinter = false,
}) async {
  final outcome = await showRdSheet<GemeindeAppPrintOutcome>(
    context,
    GemeindeAppPrintSheet(printers: printers, title: title, options: options, otherPrinter: otherPrinter),
  );
  return outcome ?? GemeindeAppPrintOutcome.cancelled;
}

class GemeindeAppPrintSheet extends ConsumerStatefulWidget {
  const GemeindeAppPrintSheet({
    super.key,
    required this.printers,
    required this.title,
    required this.options,
    this.otherPrinter = false,
  });

  final List<GemeindeAppPrinter> printers;
  final String title;
  final List<GemeindeAppPrintOption> options;

  /// Offers the system print dialog as well.
  final bool otherPrinter;

  @override
  ConsumerState<GemeindeAppPrintSheet> createState() => _GemeindeAppPrintSheetState();
}

class _GemeindeAppPrintSheetState extends ConsumerState<GemeindeAppPrintSheet> {
  static const _maxCopies = 50;

  final _pages = TextEditingController();
  GemeindeAppPrinter? _printer;
  String? _favoriteId;

  /// All printers, or only the chosen one (after a tap or with a favourite).
  bool _showAll = true;
  int _option = 0;
  int _copies = 1;
  bool _duplex = false;
  bool _color = false;
  GemeindeAppTray? _tray;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _printer = preselectPrinter(widget.printers);
    _favoriteId = widget.printers.where((p) => p.favorite).firstOrNull?.id;
    _showAll = _favoriteId == null;
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _choose(GemeindeAppPrinter printer) => setState(() {
        if (_printer?.id != printer.id) _tray = null;
        _printer = printer;
        _showAll = false;
      });

  Future<void> _toggleFavorite(GemeindeAppPrinter printer) async {
    final tenantId = ref.read(currentTenantIdProvider);
    if (tenantId == null) return;
    final before = _favoriteId;
    final next = before == printer.id ? null : printer.id;
    setState(() => _favoriteId = next);
    try {
      await ref.read(gemeindeAppPrintServiceProvider).setFavorite(tenantId, next);
      if (mounted) ref.invalidate(gemeindeAppPrintersProvider);
    } catch (e) {
      if (!mounted) return;
      setState(() => _favoriteId = before);
      ToastHelper.showError(context, _errorText(e));
    }
  }

  String _errorText(Object error) {
    if (error is GemeindeAppPrintTooLarge) return context.l10n.gemeindeAppPrintTooLarge;
    final message = error is GemeindeAppChatException ? error.message : null;
    return message ?? context.l10n.gemeindeAppPrintFailed;
  }

  Future<void> _print() async {
    final printer = _printer;
    final tenantId = ref.read(currentTenantIdProvider);
    if (printer == null || tenantId == null || _sending) return;
    setState(() => _sending = true);
    try {
      final pdf = await widget.options[_option].build();
      await ref.read(gemeindeAppPrintServiceProvider).print(
            tenantId,
            pdf,
            widget.title,
            GemeindeAppPrintJob(
              printer: printer,
              copies: _copies,
              duplex: _duplex,
              color: _color,
              pages: _pages.text,
              mediaSource: _tray?.source,
            ),
          );
      if (!mounted) return;
      ToastHelper.showSuccess(context, context.l10n.gemeindeAppPrintSent(printer.name));
      Navigator.of(context).pop(GemeindeAppPrintOutcome.sent);
    } catch (e, st) {
      if (e is! GemeindeAppChatException && e is! GemeindeAppPrintTooLarge) {
        ErrorReporter.report(e, st, where: 'gemeinde_app_print.print');
      }
      if (!mounted) return;
      setState(() => _sending = false);
      ToastHelper.showError(context, _errorText(e));
    }
  }

  String _trayLabel(GemeindeAppTray tray) {
    final l10n = context.l10n;
    final number = RegExp(r'^tray-(\d+)$').firstMatch(tray.source)?.group(1);
    final name = number != null
        ? l10n.gemeindeAppPrintTrayN(number)
        : switch (tray.source) {
            'by-pass-tray' || 'bypass-tray' => l10n.gemeindeAppPrintTrayBypass,
            'manual' => l10n.gemeindeAppPrintTrayManual,
            'main' => l10n.gemeindeAppPrintTrayMain,
            _ => (tray.name ?? '').isEmpty ? tray.source : tray.name!,
          };
    final size = tray.mediaSize;
    return size == null || size.isEmpty ? name : '$name · ${size.toUpperCase()}';
  }

  Future<void> _pickTray(List<GemeindeAppTray> trays) async {
    final l10n = context.l10n;
    // -1 = automatic (null is "cancelled").
    final index = await showAppActionSheet<int>(
      context,
      title: l10n.gemeindeAppPrintTray,
      actions: [
        AppActionSheetAction(value: -1, label: l10n.gemeindeAppPrintTrayDefault),
        for (final (i, tray) in trays.indexed) AppActionSheetAction(value: i, label: _trayLabel(tray)),
      ],
    );
    if (index == null || !mounted) return;
    setState(() => _tray = index < 0 ? null : trays[index]);
  }

  Widget _printerRow(GemeindeAppPrinter printer) {
    final l10n = context.l10n;
    final p = context.rd;
    final selected = _printer?.id == printer.id;
    final favorite = _favoriteId == printer.id;
    final warning = !printer.online
        ? l10n.gemeindeAppPrintOffline
        : (printer.mayPrintHere ? null : l10n.gemeindeAppPrintOnlyOnSite);
    return Semantics(
      selected: selected,
      child: RdListRow(
        key: ValueKey('gemeinde-app-printer-${printer.id}'),
        leading: Icon(selected ? Icons.check_circle : Icons.print_outlined, color: selected ? p.primary : p.text2),
        title: printer.name,
        subtitle: [if (printer.place.isNotEmpty) printer.place, if (warning != null) warning].join(' · '),
        subtitleColor: warning == null ? null : p.late,
        showChevron: false,
        onTap: _sending ? null : () => _choose(printer),
        trailing: widget.printers.length < 2
            ? null
            : IconButton(
                tooltip: favorite
                    ? l10n.gemeindeAppPrintFavoriteRemove(printer.name)
                    : l10n.gemeindeAppPrintFavoriteSet(printer.name),
                icon: Icon(favorite ? Icons.star : Icons.star_border, color: favorite ? p.primary : p.text2),
                onPressed: () => _toggleFavorite(printer),
              ),
      ),
    );
  }

  List<Widget> _settings(GemeindeAppPrinter printer) {
    final l10n = context.l10n;
    final p = context.rd;
    final trays = printer.trays.where((t) => t.source != 'auto').toList();
    final tray = _tray;
    final ssid = printer.wifiSsid ?? '';
    final hint = !printer.mayPrintHere
        ? '${l10n.gemeindeAppPrintOnlyOnSiteHint}${ssid.isEmpty ? '' : ' ($ssid)'}'
        : (printer.online ? null : l10n.gemeindeAppPrintOfflineHint);
    return [
      if (widget.options.length > 1) ...[
        const SizedBox(height: 16),
        RdSegmented<int>(
          values: [for (var i = 0; i < widget.options.length; i++) i],
          selected: _option,
          labelOf: (i) => widget.options[i].label,
          semanticLabel: l10n.gemeindeAppPrintLayout,
          onChanged: (i) => setState(() => _option = i),
        ),
      ],
      const SizedBox(height: 16),
      RdGroupedList(
        children: [
          RdListRow(
            title: l10n.gemeindeAppPrintCopies,
            showChevron: false,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: l10n.gemeindeAppPrintLess,
                  icon: const Icon(Icons.remove),
                  onPressed: _copies > 1 ? () => setState(() => _copies--) : null,
                ),
                Semantics(liveRegion: true, child: Text('$_copies', style: RdType.cardTitle(p))),
                IconButton(
                  tooltip: l10n.gemeindeAppPrintMore,
                  icon: const Icon(Icons.add),
                  onPressed: _copies < _maxCopies ? () => setState(() => _copies++) : null,
                ),
              ],
            ),
          ),
          if (printer.supportsDuplex)
            RdSwitchRow(
              title: l10n.gemeindeAppPrintDuplex,
              value: _duplex,
              onChanged: (v) => setState(() => _duplex = v),
            ),
          if (printer.colorAllowed)
            RdSwitchRow(
              title: l10n.gemeindeAppPrintColor,
              value: _color,
              onChanged: (v) => setState(() => _color = v),
            ),
          RdFieldRow(
            label: l10n.gemeindeAppPrintPages,
            child: TextField(
              key: const Key('gemeinde-app-print-pages'),
              controller: _pages,
              inputFormatters: [LengthLimitingTextInputFormatter(200)],
              decoration: rdInputDecoration(p, l10n.gemeindeAppPrintPagesPlaceholder),
            ),
          ),
          if (trays.isNotEmpty)
            RdListRow(
              title: l10n.gemeindeAppPrintTray,
              value: tray == null ? l10n.gemeindeAppPrintTrayDefault : _trayLabel(tray),
              onTap: () => _pickTray(trays),
            ),
        ],
      ),
      const SizedBox(height: 16),
      if (hint != null) ...[RdHintBox(hint, liveRegion: true), const SizedBox(height: 12)],
      RdPrimaryButton(
        key: const Key('gemeinde-app-print-send'),
        label: _sending ? l10n.gemeindeAppPrintSending : l10n.gemeindeAppPrintPrintOn(printer.name),
        icon: Icons.print_outlined,
        loading: _sending,
        wrapLabel: true,
        onPressed: printer.mayPrintHere ? _print : null,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final printer = _printer;
    final visible = _showAll || printer == null ? widget.printers : [printer];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(l10n.gemeindeAppPrintTitle, style: RdType.section(context.rd)),
            ),
            const SizedBox(height: 2),
            Text(widget.title, style: RdType.meta(context.rd, size: 14)),
            const SizedBox(height: 16),
            RdGroupLabel(l10n.gemeindeAppPrintPrinter),
            RdGroupedList(
              children: [
                for (final p in visible) _printerRow(p),
                if (visible.length < widget.printers.length)
                  RdListRow(
                    title: l10n.gemeindeAppPrintChange,
                    titleColor: context.rd.primary,
                    showChevron: false,
                    onTap: _sending ? null : () => setState(() => _showAll = true),
                  ),
              ],
            ),
            if (visible.length > 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                child: Text(l10n.gemeindeAppPrintFavoriteHint, style: RdType.meta(context.rd, size: 13)),
              ),
            if (printer != null) ..._settings(printer),
            if (widget.otherPrinter) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: _sending ? null : () => Navigator.of(context).pop(GemeindeAppPrintOutcome.other),
                child: Text(l10n.gemeindeAppPrintOtherPrinter, textAlign: TextAlign.center),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
