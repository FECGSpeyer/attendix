import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../data/models/plan/plan.dart';
import '../utils/plan_utils.dart';
import 'pdf_branding.dart';
import 'pdf_fonts.dart';
import '../../l10n/l10n.dart';
import 'native/native_file_service.dart';
import 'pdf_white_page.dart';

/// One plan page of an export.
class PlanExportPage {
  const PlanExportPage({
    required this.title,
    required this.subtitle,
    required this.time,
    required this.fields,
    this.end,
    this.showTechInfo = false,
  });

  final String title;

  /// Usually the long date ("Samstag, 18.10.2025"), optionally with the plan label.
  final String subtitle;
  final String time;
  final String? end;
  final List<PlanField> fields;

  /// Prints each point's "Info für Technik" under its info line (opt-in in
  /// the share sheet, only for plans linked with the Gemeinde App).
  final bool showTechInfo;
}

/// PDF / image export of Ablaufpläne (Ionic `Utils.createPlanExport`).
///
/// Supports notes (full width, italic), Programmblöcke (bold head with the
/// summed duration, indented Unterpunkte), info lines and the
/// "2x A5 auf A4 quer" layout, plus a real A5 page for printers with A5 paper.
class PlanExportService {
  const PlanExportService();

  /// Font size / cell padding (mm) steps of Ionic's A4 auto-fit
  /// (`createPlanExport` probe1-3: 11 → 9 → 8 → 7).
  static const List<PlanExportStyle> a4FitSteps = [
    PlanExportStyle(11, 3.5),
    PlanExportStyle(9, 2),
    PlanExportStyle(8, 1.5),
    PlanExportStyle(7, 1),
  ];

  /// Font size / padding steps of the real A5 page. A4 scaled down to A5
  /// prints at ~71 % (11 pt → 7.8 pt), so A5 starts larger and only shrinks
  /// when the plan does not fit.
  static const List<PlanExportStyle> a5FitSteps = [
    PlanExportStyle(10, 2.5),
    PlanExportStyle(9, 2),
    PlanExportStyle(8, 1.5),
    PlanExportStyle(7, 1),
  ];

  /// Style of one A5 half in the "2x A5" layout (Ionic: font 8, padding 2 mm).
  static const PlanExportStyle sideBySideStyle = PlanExportStyle(8, 2);

  /// Builds the PDF. Every page in [pages] becomes its own PDF page.
  ///
  /// [branding] (logo + text) is drawn in the letterhead of every page
  /// (Ionic `Utils.addBrandingHeader`); without it only title/subtitle/rule.
  /// A4 plans shrink font and padding step by step until they fit on one
  /// page, like Ionic `createPlanExport`. [a5] makes each plan a real A5
  /// portrait page (same auto-fit with [a5FitSteps]) instead of A4.
  Future<Uint8List> buildPdf(List<PlanExportPage> pages,
      {bool sideBySide = false, bool a5 = false, PdfBranding? branding}) async {
    final doc = await PdfFonts.document();
    for (final page in pages) {
      if (sideBySide) {
        doc.addPage(pw.Page(
          pageTheme: whitePageTheme(PdfPageFormat.a4.landscape, const pw.EdgeInsets.all(20)),
          build: (_) => pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(child: _withHeader(page, branding)),
              pw.Container(
                width: 1,
                margin: const pw.EdgeInsets.symmetric(horizontal: 12),
                color: PdfColors.grey400,
                height: PdfPageFormat.a4.landscape.availableHeight,
              ),
              pw.Expanded(child: _withHeader(page, branding)),
            ],
          ),
        ));
      } else if (a5) {
        final style = await fitA5Style(page, branding: branding);
        _addA5Page(doc, page, branding, style);
      } else {
        final style = await fitA4Style(page, branding: branding);
        _addA4Page(doc, page, branding, style);
      }
    }
    return doc.save();
  }

  /// Ionic dry-run auto-fit: the first step whose table fits on one A4 page;
  /// the smallest step when none does.
  Future<PlanExportStyle> fitA4Style(PlanExportPage page, {PdfBranding? branding}) async {
    for (var i = 0; i < a4FitSteps.length - 1; i++) {
      if (await a4PageCount(page, a4FitSteps[i], branding: branding) <= 1) return a4FitSteps[i];
    }
    return a4FitSteps.last;
  }

  /// Number of A4 pages [page] takes with [style] (probe render).
  Future<int> a4PageCount(PlanExportPage page, PlanExportStyle style, {PdfBranding? branding}) async {
    final probe = await PdfFonts.document();
    _addA4Page(probe, page, branding, style);
    await probe.save();
    return probe.document.pdfPageList.pages.length;
  }

  /// Like [fitA4Style] for the A5 page.
  Future<PlanExportStyle> fitA5Style(PlanExportPage page, {PdfBranding? branding}) async {
    for (var i = 0; i < a5FitSteps.length - 1; i++) {
      if (await a5PageCount(page, a5FitSteps[i], branding: branding) <= 1) return a5FitSteps[i];
    }
    return a5FitSteps.last;
  }

  /// Number of A5 pages [page] takes with [style] (probe render).
  Future<int> a5PageCount(PlanExportPage page, PlanExportStyle style, {PdfBranding? branding}) async {
    final probe = await PdfFonts.document();
    _addA5Page(probe, page, branding, style);
    await probe.save();
    return probe.document.pdfPageList.pages.length;
  }

  /// A5 portrait: narrower margins and the compact letterhead of the
  /// "2x A5" half (same width), but its own, larger auto-fit font.
  void _addA5Page(pw.Document doc, PlanExportPage page, PdfBranding? branding, PlanExportStyle style) {
    doc.addPage(pw.MultiPage(
      pageTheme: whitePageTheme(PdfPageFormat.a5, const pw.EdgeInsets.fromLTRB(24, 20, 24, 24)),
      header: (_) => buildPdfBrandingHeader(
        branding: branding,
        title: page.title,
        subtitle: page.subtitle,
        compact: true,
      ),
      build: (_) => [_planContent(page, style: style, small: true)],
    ));
  }

  void _addA4Page(pw.Document doc, PlanExportPage page, PdfBranding? branding, PlanExportStyle style) {
    doc.addPage(pw.MultiPage(
      pageTheme: whitePageTheme(PdfPageFormat.a4, const pw.EdgeInsets.fromLTRB(36, 28, 36, 36)),
      header: (_) => buildPdfBrandingHeader(
        branding: branding,
        title: page.title,
        subtitle: page.subtitle,
      ),
      build: (_) => [_planContent(page, style: style, small: false)],
    ));
  }

  /// Renders the first page of the PDF as PNG (for "Als Bild").
  Future<Uint8List> buildImage(List<PlanExportPage> pages, {bool sideBySide = false, PdfBranding? branding}) async {
    final pdf = await buildPdf(pages, sideBySide: sideBySide, branding: branding);
    await for (final page in Printing.raster(pdf, pages: const [0], dpi: 150)) {
      return page.toPng();
    }
    throw StateError(l10nWithoutContext.coreFlutterExportPdfRenderFailed);
  }

  /// Saves the PDF like Ionic `Utils.downloadFileNative`: browser download /
  /// share sheet on the web, cache dir + system viewer in the native app.
  /// File name `{fileName}.pdf`, `{fileName}_2x.pdf` for "2x A5",
  /// `{fileName}_A5.pdf` for the A5 page.
  Future<void> savePdf(List<PlanExportPage> pages,
      {bool sideBySide = false, bool a5 = false, required String fileName, PdfBranding? branding}) async {
    final bytes = await buildPdf(pages, sideBySide: sideBySide, a5: a5, branding: branding);
    final suffix = sideBySide ? '_2x' : (a5 ? '_A5' : '');
    await NativeFileService.saveBytes(bytes, '$fileName$suffix.pdf');
  }

  /// Saves the PNG via the share sheet / download.
  Future<void> shareImage(List<PlanExportPage> pages,
      {bool sideBySide = false, required String fileName, PdfBranding? branding}) async {
    final bytes = await buildImage(pages, sideBySide: sideBySide, branding: branding);
    await NativeFileService.saveBytes(bytes, '$fileName.png');
  }

  pw.Widget _withHeader(PlanExportPage page, PdfBranding? branding) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        buildPdfBrandingHeader(
          branding: branding,
          title: page.title,
          subtitle: page.subtitle,
          compact: true,
        ),
        _planContent(page, style: sideBySideStyle, small: true),
      ],
    );
  }

  pw.Widget _planContent(PlanExportPage page, {required PlanExportStyle style, required bool small}) {
    final fontSize = style.fontSize;
    final pad = style.paddingMm * PdfPageFormat.mm;
    final fields = page.fields;
    // Ionic `fieldDisplayName(field, topNumbers(fields))`: "TOP n · Titel".
    final numbers = PlanUtils.topNumbers(fields);
    final hasConductors = fields.any((f) => (f.conductor ?? '').trim().isNotEmpty);
    final start = PlanUtils.parseTimeToMinutes(page.time) ?? 0;

    pw.Widget cell(String text, {bool bold = false, bool italic = false, PdfColor? color, double indent = 0}) {
      return pw.Padding(
        padding: pw.EdgeInsets.fromLTRB(pad + indent, pad, pad, pad),
        child: pw.Text(
          text,
          style: pw.TextStyle(
            fontSize: fontSize,
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            fontStyle: italic ? pw.FontStyle.italic : pw.FontStyle.normal,
            color: color ?? PdfColors.grey900,
          ),
        ),
      );
    }

    pw.Widget nameCell(PlanField f, String name, {bool bold = false, double indent = 0}) {
      final info = (f.info ?? '').trim();
      final tech = page.showTechInfo ? (f.techInfo ?? '').trim() : '';
      return pw.Padding(
        padding: pw.EdgeInsets.fromLTRB(pad + indent, pad, pad, pad),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(name,
                style: pw.TextStyle(
                  fontSize: fontSize,
                  fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                )),
            if (info.isNotEmpty)
              pw.Text(info,
                  style: pw.TextStyle(
                    fontSize: fontSize - 1.5,
                    fontStyle: pw.FontStyle.italic,
                    color: PdfColors.grey700,
                  )),
            if (tech.isNotEmpty)
              pw.Text('${l10nWithoutContext.planningFlutterExportTechInfoPrefix}: $tech',
                  style: pw.TextStyle(
                    fontSize: fontSize - 1.5,
                    fontStyle: pw.FontStyle.italic,
                    color: PdfColors.orange900,
                  )),
          ],
        ),
      );
    }

    final l10n = l10nWithoutContext;
    final rows = <pw.TableRow>[
      pw.TableRow(
        decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey600, width: 0.8)),
        ),
        children: [
          cell(l10n.exportTime, bold: true),
          cell(l10n.exportProgrammeItem, bold: true),
          if (hasConductors) cell(l10n.exportPerformer, bold: true),
          cell(l10n.exportDuration, bold: true),
        ],
      ),
    ];

    var current = start;
    var stripe = false;
    for (final f in fields) {
      if (PlanUtils.isAgendaPlaceholder(f)) continue;
      if (PlanUtils.isNote(f)) {
        final colCount = hasConductors ? 4 : 3;
        rows.add(pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFEBEBEB)),
          children: [
            cell(PlanUtils.fieldDisplayName(f, numbers), italic: true, color: PdfColors.grey700),
            for (var i = 1; i < colCount; i++) pw.SizedBox(),
          ],
        ));
        continue;
      }
      final head = PlanUtils.isGroupHead(f);
      final child = f.groupId != null;
      final minutes = PlanUtils.displayMinutes(f, fields);
      stripe = !stripe;
      rows.add(pw.TableRow(
        decoration: stripe ? const pw.BoxDecoration(color: PdfColor.fromInt(0xFFF5F5F5)) : null,
        children: [
          cell(l10n.attendanceTimeOClock(PlanUtils.formatMinutes(current)),
              color: child ? PdfColors.grey700 : null),
          nameCell(f, PlanUtils.fieldDisplayName(f, numbers), bold: head, indent: child ? 5 * PdfPageFormat.mm : 0),
          if (hasConductors) cell(f.conductor ?? ''),
          cell(l10n.attendanceMinutesShort(minutes), bold: head),
        ],
      ));
      current += PlanUtils.fieldMinutes(f);
    }

    // Ionic draws only the table (no extra "Ende" line).
    return pw.Table(
      columnWidths: {
        0: pw.FixedColumnWidth((small ? 20 : 28) * PdfPageFormat.mm),
        1: const pw.FlexColumnWidth(3),
        if (hasConductors) 2: const pw.FlexColumnWidth(2),
        // Sized to its widest cell (header "Dauer", "120 min", …) so neither
        // the header nor a value wraps onto a second line.
        (hasConductors ? 3 : 2): const pw.IntrinsicColumnWidth(),
      },
      children: rows,
    );
  }
}

/// Font size (pt) and cell padding (mm) of a plan export table.
class PlanExportStyle {
  const PlanExportStyle(this.fontSize, this.paddingMm);

  final double fontSize;
  final double paddingMm;
}

final planExportServiceProvider = Provider<PlanExportService>((ref) => const PlanExportService());

/// Share sheet switch "Info für Technik mit ausgeben" (off by default).
final planExportTechInfoProvider = StateProvider<bool>((ref) => false);
