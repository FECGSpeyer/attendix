import 'dart:async';

import 'package:attendix/core/theme/app_icons.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';
import 'package:printing/printing.dart' show Printing;
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/services/downloads_folder.dart';
import '../../../../core/services/native/native_file_service.dart';
import '../../../../core/services/pdf_bytes_loader.dart';
import '../../../../core/services/web_window.dart' as web_window;
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/error_message.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/adaptive/adaptive.dart';
import '../../../../shared/widgets/common/escape_to_close.dart';
import '../../../practice/presentation/widgets/metronome_floating_bar.dart';

/// How the PDF viewer shows the pages (remembered on the device; until
/// switched, tablets start page by page and phones scroll).
enum PdfViewMode {
  /// All pages below each other, scrolled freely.
  scroll,

  /// One page at a time, a vertical swipe snaps to the next page.
  pages,
}

const pdfViewModeStorageKey = 'pdfViewer.mode';

/// In-app PDF viewer. PDF_SCROLL: a full-screen page (not a bottom sheet, its
/// drag-to-close gesture took every vertical swipe). Either all pages below
/// each other (scroll with one finger, zoom with two) or page by page (a
/// vertical swipe or a tap on the top / bottom edge turns the page; while
/// zoomed in, a swipe moves the page). The page pill at the bottom shows
/// "Seite x von y" and jumps a page up or down.
class PdfViewerPage extends StatefulWidget {
  final String url;
  final String fileName;

  const PdfViewerPage({
    super.key,
    required this.url,
    required this.fileName,
  });

  /// Tests: treat the platform as the web (`kIsWeb` is fixed per build).
  @visibleForTesting
  static bool? debugIsWebOverride;

  /// Tests: stands in for the print dialog. Completes with false when the
  /// person cancelled.
  @visibleForTesting
  static Future<bool> Function(Uint8List bytes, String fileName)? debugPrintOverride;

  /// The web print gives up after this (the browser never loaded the PDF),
  /// so the button never stays locked.
  @visibleForTesting
  static const webPrintTimeout = Duration(seconds: 25);

  @override
  State<PdfViewerPage> createState() => _PdfViewerPageState();
}

class _PdfViewerPageState extends State<PdfViewerPage> {
  static bool get _isWeb => PdfViewerPage.debugIsWebOverride ?? kIsWeb;

  PdfDocument? _document;
  Uint8List? _bytes;
  PdfControllerPinch? _scrollController;
  PdfController? _pagesController;
  PdfViewMode _mode = PdfViewMode.scroll;
  bool _isLoading = true;
  String? _error;
  int _currentPage = 1;
  int _totalPages = 0;
  bool _isPrinting = false;

  /// The user has a church printer in the Gemeinde App: print is offered on
  /// every device.
  bool _churchPrinters = false;

  @override
  void initState() {
    super.initState();
    _loadPdf();
    _checkChurchPrinters();
  }

  Future<void> _checkChurchPrinters() async {
    final available = await NativeFileService.churchPrinting?.available() ?? false;
    if (available && mounted) setState(() => _churchPrinters = true);
  }

  @override
  void dispose() {
    _disposeControllers();
    _document?.close();
    super.dispose();
  }

  void _disposeControllers() {
    _scrollController?.dispose();
    _pagesController?.dispose();
    _scrollController = null;
    _pagesController = null;
  }

  /// A controller for the current mode, starting on the current page.
  void _createController() {
    final document = _document;
    if (document == null) return;
    _disposeControllers();
    if (_mode == PdfViewMode.scroll) {
      _scrollController = PdfControllerPinch(
        document: Future.value(document),
        initialPage: _currentPage,
      );
    } else {
      _pagesController = PdfController(
        document: Future.value(document),
        initialPage: _currentPage,
      );
    }
  }

  /// The mode chosen before on this device, null when never switched.
  static Future<PdfViewMode?> _storedMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final name = prefs.getString(pdfViewModeStorageKey);
      return PdfViewMode.values.where((m) => m.name == name).firstOrNull;
    } catch (_) {
      return null;
    }
  }

  void _toggleMode() {
    setState(() {
      _mode = _mode == PdfViewMode.scroll ? PdfViewMode.pages : PdfViewMode.scroll;
      _createController();
    });
    final mode = _mode;
    SharedPreferences.getInstance()
        .then((prefs) => prefs.setString(pdfViewModeStorageKey, mode.name))
        .catchError((_) => false);
  }

  Future<void> _loadPdf() async {
    try {
      // Cached on iOS/Android: opens offline after the first time.
      final bytes = await PdfBytesLoader.load(widget.url);
      // pdf.js (web) takes over the buffer it gets and leaves it empty: keep
      // an own copy, but only where print or share needs it (no second copy
      // in a phone browser's memory).
      final keepBytes = _needsBytes;
      final document =
          await PdfDocument.openData(_isWeb && keepBytes ? Uint8List.fromList(bytes) : bytes);
      final stored = await _storedMode();

      if (!mounted) {
        document.close();
        return;
      }
      // Tablets (on the stand) start page by page, phones scroll.
      final mode = stored ??
          (MediaQuery.sizeOf(context).shortestSide >= 600 ? PdfViewMode.pages : PdfViewMode.scroll);
      setState(() {
        _document = document;
        _bytes = keepBytes ? bytes : null;
        _totalPages = document.pagesCount;
        _mode = mode;
        _createController();
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = friendlyErrorMessage(e);
          _isLoading = false;
        });
      }
    }
  }

  void _goToPage(int page) {
    if (page < 1 || page > _totalPages) return;
    const duration = Duration(milliseconds: 300);
    _scrollController?.animateToPage(pageNumber: page, duration: duration, curve: Curves.easeInOut);
    _pagesController?.animateToPage(page, duration: duration, curve: Curves.easeInOut);
  }

  Future<void> _openExternally() async {
    await launchUrl(Uri.parse(widget.url), mode: LaunchMode.externalApplication);
  }

  /// iPhone/iPad and Android: the system share sheet (on iOS also print,
  /// AirDrop, mail, save in Dateien …). Not on the web.
  static bool get _canShareFile =>
      !_isWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  /// Mac, Android (and other desktops): print straight from the app, their
  /// share menus have no print. Web on a computer (Chrome, Safari, Firefox,
  /// Edge): print through the browser's print dialog; phone and tablet
  /// browsers keep "open externally" only (`printing` would just download the
  /// file there, their PDF viewer prints or shares it).
  static bool get _canPrintDirectly {
    final desktop = defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux;
    if (_isWeb) return desktop;
    return desktop || defaultTargetPlatform == TargetPlatform.android;
  }

  /// Print and share work on the loaded bytes; elsewhere they are not kept.
  static bool get _needsBytes => _canShareFile || _canPrintDirectly;

  /// "Open externally" only where neither print nor share exists (phone and
  /// tablet browsers: the only way to download or open the file there) and
  /// when loading failed.
  bool get _canOpenExternally => !_needsBytes || _error != null;

  /// The file name with ".pdf" (also when it is empty).
  String get _pdfFileName {
    final name = widget.fileName.trim();
    if (name.isEmpty) return 'datei.pdf';
    return name.toLowerCase().endsWith('.pdf') ? name : '$name.pdf';
  }

  /// Opens the print dialog (church printers first). False when the person
  /// cancelled it.
  Future<bool> _sendToPrinter(Uint8List bytes) async {
    if (await NativeFileService.churchPrinting?.print(bytes, _pdfFileName) ?? false) return true;
    // Phone and tablet browsers have no print dialog for a file.
    if (_isWeb && !_canPrintDirectly) {
      await _openExternally();
      return true;
    }
    final override = PdfViewerPage.debugPrintOverride;
    if (_isWeb) {
      final printing = override != null
          ? override(bytes, _pdfFileName)
          : web_window.printPdfInBrowser(bytes).then((_) => true);
      return printing.timeout(PdfViewerPage.webPrintTimeout);
    }
    if (override != null) return override(bytes, _pdfFileName);
    return Printing.layoutPdf(onLayout: (_) async => bytes, name: _pdfFileName);
  }

  Future<void> _print() async {
    if (_document == null || _isPrinting) return;
    setState(() => _isPrinting = true);
    try {
      // Not kept in phone browsers (see _loadPdf).
      final bytes = _bytes ?? await PdfBytesLoader.load(widget.url);
      if (bytes.isEmpty) throw StateError('PDF bytes are empty');
      // False: cancelled by the person, nothing to report.
      await _sendToPrinter(bytes);
    } catch (_) {
      if (!mounted) return;
      ToastHelper.showError(context, context.l10n.songsFlutterPrintFileFailed);
      // No printer dialog here: the external viewer can still print.
      if (!_isWeb) {
        try {
          await _openExternally();
        } catch (_) {
          // The message above already tells what failed.
        }
      }
    } finally {
      if (mounted) setState(() => _isPrinting = false);
    }
  }

  Future<void> _share(BuildContext button) async {
    final bytes = _bytes;
    if (bytes == null) return _openExternally();
    // Measured on tap: the iPad popover points at the button.
    final box = button.findRenderObject() as RenderBox?;
    final origin = box == null || !box.hasSize ? null : box.localToGlobal(Offset.zero) & box.size;
    // share_plus writes the file under this name into the temporary folder.
    final name = shareFileName(_pdfFileName);
    try {
      final result = await Share.shareXFiles(
        [XFile.fromData(bytes, name: name, mimeType: 'application/pdf')],
        subject: widget.fileName,
        fileNameOverrides: [name],
        sharePositionOrigin: origin,
      );
      if (result.status != ShareResultStatus.unavailable) return;
    } catch (_) {
      // No file sharing here: fall back to the external viewer.
    }
    await _openExternally();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      // Grey behind the white pages, like iOS Vorschau.
      backgroundColor: theme.brightness == Brightness.dark
          ? Colors.black
          : const Color(0xFFE5E5EA),
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(AppIcons.close),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          widget.fileName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        // Same distance to the edge as the close button on the left.
        actionsPadding: const EdgeInsets.only(right: 8),
        actions: [
          if (_document != null && _totalPages > 1)
            IconButton(
              icon: Icon(_mode == PdfViewMode.scroll
                  ? AppIcons.autoStoriesOutlined
                  : AppIcons.viewAgendaOutlined),
              tooltip: _mode == PdfViewMode.scroll
                  ? context.l10n.songsFlutterPdfPagedMode
                  : context.l10n.songsFlutterPdfScrollMode,
              onPressed: _toggleMode,
            ),
          if (_canShareFile && _error == null)
            Builder(
              builder: (button) => IconButton(
                icon: Icon(AppIcons.adaptiveShare),
                tooltip: context.l10n.redesignWorkFileShare,
                onPressed: _bytes == null ? null : () => _share(button),
              ),
            ),
          if ((_canPrintDirectly || _churchPrinters) && _error == null)
            IconButton(
              icon: Icon(AppIcons.printOutlined),
              tooltip: context.l10n.redesignWorkFilePrint,
              onPressed: _document == null || _isPrinting ? null : _print,
            ),
          if (_canOpenExternally)
            IconButton(
              icon: Icon(AppIcons.openInNew),
              tooltip: context.l10n.coreFlutterOpenExternally,
              onPressed: _openExternally,
            ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(child: _buildContent()),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: AppDimensions.paddingM),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // The metronome started on the Werk keeps playing here.
                    const MetronomeFloatingBar(),
                    if (!_isLoading && _error == null && _totalPages > 1) Center(child: _buildPagePill()),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const AppSpinner(),
            const SizedBox(height: AppDimensions.paddingM),
            Text(context.l10n.songsFlutterPdfLoading),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.paddingL),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(AppIcons.errorOutline, size: 64, color: AppColors.danger),
              const SizedBox(height: AppDimensions.paddingM),
              Text(
                context.l10n.songsFlutterPdfLoadFailed,
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppDimensions.paddingS),
              Text(
                _error!,
                style: TextStyle(color: AppColors.mediumOf(context)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppDimensions.paddingL),
              IonButton(
                onPressed: () {
                  setState(() {
                    _isLoading = true;
                    _error = null;
                  });
                  _loadPdf();
                },
                icon: AppIcons.refresh,
                label: context.l10n.messagesRetry,
              ),
              // Fallback when the in-app viewer is unavailable (e.g. pdf.js
              // blocked on web): open the file in the browser / system viewer.
              const SizedBox(height: AppDimensions.paddingS),
              TextButton.icon(
                onPressed: _openExternally,
                icon: Icon(AppIcons.openInNew),
                label: IonButtonLabel(context.l10n.coreFlutterOpenExternally),
              ),
            ],
          ),
        ),
      );
    }

    final builders = PdfViewBuilders<DefaultBuilderOptions>(
      options: const DefaultBuilderOptions(),
      documentLoaderBuilder: (_) => const Center(child: AppSpinner()),
      pageLoaderBuilder: (_) => const Center(child: AppSpinner()),
      errorBuilder: (_, error) => Center(
        child: Text(context.l10n.songsFlutterErrorWith(friendlyErrorMessage(error))),
      ),
    );

    final pagesController = _pagesController;
    if (pagesController != null) {
      // One page at a time, fitted to the screen; a vertical swipe snaps to
      // the next page. A tap on the top / bottom fifth turns the page too
      // (the edge areas only take taps, drags reach the pages).
      return LayoutBuilder(
        builder: (context, constraints) {
          final edge = constraints.maxHeight / 5;
          return Stack(
            children: [
              Positioned.fill(
                child: PdfView(
                  key: const ValueKey('pdf-pages'),
                  controller: pagesController,
                  scrollDirection: Axis.vertical,
                  pageSnapping: true,
                  onPageChanged: (page) => setState(() => _currentPage = page),
                  builders: builders,
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: edge,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  excludeFromSemantics: true,
                  onTap: () => _goToPage(_currentPage - 1),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: edge,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  excludeFromSemantics: true,
                  onTap: () => _goToPage(_currentPage + 1),
                ),
              ),
            ],
          );
        },
      );
    }

    // All pages below each other, fitted to the width.
    return PdfViewPinch(
      key: const ValueKey('pdf-scroll'),
      controller: _scrollController!,
      scrollDirection: Axis.vertical,
      padding: 8,
      onPageChanged: (page) {
        setState(() => _currentPage = page);
      },
      builders: PdfViewPinchBuilders<DefaultBuilderOptions>(
        options: const DefaultBuilderOptions(),
        documentLoaderBuilder: (_) => const Center(
          child: AppSpinner(),
        ),
        pageLoaderBuilder: (_) => const Center(
          child: AppSpinner(),
        ),
        errorBuilder: (_, error) => Center(
          child: Text(context.l10n.songsFlutterErrorWith(friendlyErrorMessage(error))),
        ),
      ),
    );
  }

  /// Floating "Seite x von y" with a page up / down.
  Widget _buildPagePill() {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface.withValues(alpha: 0.94),
      elevation: 3,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: Icon(AppIcons.keyboardArrowUp),
            onPressed: _currentPage > 1 ? () => _goToPage(_currentPage - 1) : null,
            tooltip: context.l10n.songsFlutterPreviousPage,
          ),
          Text(
            context.l10n.protocolPage(_currentPage, _totalPages),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          IconButton(
            icon: Icon(AppIcons.keyboardArrowDown),
            onPressed: _currentPage < _totalPages
                ? () => _goToPage(_currentPage + 1)
                : null,
            tooltip: context.l10n.songsFlutterNextPage,
          ),
        ],
      ),
    );
  }
}

/// Opens [url] in the full-screen PDF viewer (above the tab bar).
Future<void> showPdfViewer(
  BuildContext context, {
  required String url,
  required String fileName,
}) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (context) => EscapeToClose(
        child: PdfViewerPage(
          url: url,
          fileName: fileName,
        ),
      ),
    ),
  );
}
