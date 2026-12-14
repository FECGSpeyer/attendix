import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../l10n/l10n.dart';
import 'pdf_branding.dart';
import 'pdf_fonts.dart';

/// Colours of the groups in the Bereich „Organisation“ (ARGB), shared by
/// the app (dots, tints) and the printed overviews.
const List<int> kOrgAreaGroupColorValues = [
  0xFF3B82F6, // blue
  0xFFF59E0B, // amber
  0xFF10B981, // green
  0xFFEC4899, // pink
  0xFF8B5CF6, // violet
  0xFF14B8A6, // teal
  0xFFF97316, // orange
  0xFF64748B, // slate
  0xFFEF4444, // red
  0xFF84CC16, // lime
];

/// A group as printed: name, short label and colour position.
class OrgCalendarPdfGroup {
  const OrgCalendarPdfGroup({required this.name, required this.abbreviation, required this.colorIndex});

  final String name;
  final String abbreviation;
  final int colorIndex;
}

/// A Termin as printed.
class OrgCalendarPdfEvent {
  const OrgCalendarPdfEvent({
    required this.day,
    required this.lastDay,
    required this.time,
    required this.title,
    required this.group,
    this.place,
  });

  final DateTime day;
  final DateTime lastDay;

  /// Start time "09:30" (empty for all-day Termine).
  final String time;
  final String title;
  final OrgCalendarPdfGroup group;
  final String? place;

  bool covers(DateTime d) {
    final x = DateTime(d.year, d.month, d.day);
    return !x.isBefore(day) && !x.isAfter(lastDay);
  }
}

/// Printed overviews of the Termine of all groups of an organisation:
/// a month calendar (A4 landscape), a year planner grid (A3 landscape) and
/// a year list (A4 portrait). Colours are light tints with dark text and
/// every entry carries its group's short label, so the print also reads in
/// black and white.
class OrgCalendarPdf {
  OrgCalendarPdf._();

  static PdfColor _base(int colorIndex) =>
      PdfColor.fromInt(kOrgAreaGroupColorValues[colorIndex % kOrgAreaGroupColorValues.length]);

  static PdfColor _mix(PdfColor a, PdfColor b, double t) => PdfColor(
        a.red + (b.red - a.red) * t,
        a.green + (b.green - a.green) * t,
        a.blue + (b.blue - a.blue) * t,
      );

  /// Light fill of a group's entries.
  static PdfColor fillOf(int colorIndex) => _mix(_base(colorIndex), PdfColors.white, 0.78);

  /// Dark text colour on [fillOf].
  static PdfColor textOf(int colorIndex) => _mix(_base(colorIndex), PdfColors.black, 0.6);

  static const _line = PdfColor.fromInt(0xFFD9D9DE);
  static const _weekend = PdfColor.fromInt(0xFFF4F4F6);
  static const _muted = PdfColor.fromInt(0xFF6B7280);

  static List<String> _weekdayNames({bool short = false}) {
    final locale = currentIntlLocale();
    final monday = DateTime(2024, 1, 1);
    return [
      for (var i = 0; i < 7; i++)
        (short ? DateFormat.E(locale) : DateFormat.EEEE(locale)).format(monday.add(Duration(days: i))),
    ];
  }

  static pw.Widget _legend(List<OrgCalendarPdfGroup> groups, {double fontSize = 8}) => pw.Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          for (final g in groups)
            pw.Row(mainAxisSize: pw.MainAxisSize.min, children: [
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                decoration: pw.BoxDecoration(color: fillOf(g.colorIndex), borderRadius: pw.BorderRadius.circular(2)),
                child: pw.Text(
                  g.abbreviation,
                  style: pw.TextStyle(fontSize: fontSize, fontWeight: pw.FontWeight.bold, color: textOf(g.colorIndex)),
                ),
              ),
              pw.SizedBox(width: 4),
              pw.Text(g.name, style: pw.TextStyle(fontSize: fontSize)),
            ]),
        ],
      );

  static pw.Widget _entry(OrgCalendarPdfEvent e, {required double fontSize, bool withTime = true, int maxLines = 1}) {
    final label = [if (withTime && e.time.isNotEmpty) e.time, e.group.abbreviation, e.title].join(' ');
    return pw.Container(
      width: double.infinity,
      margin: const pw.EdgeInsets.only(top: 1.5),
      padding: const pw.EdgeInsets.symmetric(horizontal: 2, vertical: 0.5),
      decoration: pw.BoxDecoration(color: fillOf(e.group.colorIndex), borderRadius: pw.BorderRadius.circular(1.5)),
      child: pw.Text(
        label,
        maxLines: maxLines,
        overflow: pw.TextOverflow.clip,
        style: pw.TextStyle(fontSize: fontSize, color: textOf(e.group.colorIndex)),
      ),
    );
  }

  /// One page per month in [months] (calendar grid, A4 landscape).
  static Future<Uint8List> buildMonths({
    required List<DateTime> months,
    required List<OrgCalendarPdfEvent> events,
    required List<OrgCalendarPdfGroup> groups,
    required String Function(DateTime month) titleOf,
    String? subtitle,
    PdfBranding? branding,
  }) async {
    final doc = pw.Document(theme: await PdfFonts.theme());
    final weekdays = _weekdayNames();
    for (final m in months) {
      final month = DateTime(m.year, m.month);
      final first = month;
      final days = DateTime(month.year, month.month + 1, 0).day;
      final lead = first.weekday - 1;
      final rows = ((lead + days) / 7).ceil();
      doc.addPage(pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(12 * PdfPageFormat.mm),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            buildPdfBrandingHeader(branding: branding, title: titleOf(month), subtitle: subtitle, compact: true),
            pw.Row(children: [
              for (final w in weekdays)
                pw.Expanded(
                  child: pw.Padding(
                    padding: const pw.EdgeInsets.only(left: 3, bottom: 3),
                    child: pw.Text(w, style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: _muted)),
                  ),
                ),
            ]),
            pw.Expanded(
              child: pw.Column(children: [
                for (var r = 0; r < rows; r++)
                  pw.Expanded(
                    child: pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                      children: [
                        for (var c = 0; c < 7; c++)
                          pw.Expanded(child: _monthCell(month, r * 7 + c - lead + 1, days, events)),
                      ],
                    ),
                  ),
              ]),
            ),
            pw.SizedBox(height: 6),
            _legend(groups),
          ],
        ),
      ));
    }
    return doc.save();
  }

  static pw.Widget _monthCell(DateTime month, int dayNumber, int days, List<OrgCalendarPdfEvent> events) {
    final border = pw.Border.all(color: _line, width: 0.5);
    if (dayNumber < 1 || dayNumber > days) {
      return pw.Container(decoration: pw.BoxDecoration(border: border, color: _weekend));
    }
    final day = DateTime(month.year, month.month, dayNumber);
    final weekend = day.weekday >= 6;
    final ofDay = events.where((e) => e.covers(day)).toList();
    const maxShown = 5;
    return pw.Container(
      padding: const pw.EdgeInsets.all(2.5),
      decoration: pw.BoxDecoration(border: border, color: weekend ? _weekend : null),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('$dayNumber',
              style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: weekend ? _muted : PdfColors.black)),
          for (final e in ofDay.take(maxShown)) _entry(e, fontSize: 6.5),
          if (ofDay.length > maxShown)
            pw.Text(l10nWithoutContext.orgAreaPdfMore(ofDay.length - maxShown),
                style: const pw.TextStyle(fontSize: 6, color: _muted)),
        ],
      ),
    );
  }

  /// Year planner: 12 month columns × 31 day rows on one A3 landscape page.
  static Future<Uint8List> buildYearGrid({
    required int year,
    required List<OrgCalendarPdfEvent> events,
    required List<OrgCalendarPdfGroup> groups,
    required String title,
    String? subtitle,
    PdfBranding? branding,
  }) async {
    final doc = pw.Document(theme: await PdfFonts.theme());
    final locale = currentIntlLocale();
    final short = _weekdayNames(short: true);
    final border = pw.Border.all(color: _line, width: 0.4);
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a3.landscape,
      margin: const pw.EdgeInsets.all(10 * PdfPageFormat.mm),
      build: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          buildPdfBrandingHeader(branding: branding, title: title, subtitle: subtitle, compact: true),
          pw.Row(children: [
            pw.SizedBox(width: 14),
            for (var m = 1; m <= 12; m++)
              pw.Expanded(
                child: pw.Padding(
                  padding: const pw.EdgeInsets.only(left: 2, bottom: 2),
                  child: pw.Text(DateFormat.MMMM(locale).format(DateTime(year, m)),
                      style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                ),
              ),
          ]),
          pw.Expanded(
            child: pw.Column(children: [
              for (var d = 1; d <= 31; d++)
                pw.Expanded(
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                    children: [
                      pw.SizedBox(
                        width: 14,
                        child: pw.Align(
                          alignment: pw.Alignment.centerRight,
                          child: pw.Padding(
                            padding: const pw.EdgeInsets.only(right: 2),
                            child: pw.Text('$d', style: const pw.TextStyle(fontSize: 6.5, color: _muted)),
                          ),
                        ),
                      ),
                      for (var m = 1; m <= 12; m++) pw.Expanded(child: _yearCell(year, m, d, events, short, border)),
                    ],
                  ),
                ),
            ]),
          ),
          pw.SizedBox(height: 6),
          _legend(groups, fontSize: 9),
        ],
      ),
    ));
    return doc.save();
  }

  static pw.Widget _yearCell(
    int year,
    int month,
    int dayNumber,
    List<OrgCalendarPdfEvent> events,
    List<String> weekdays,
    pw.Border border,
  ) {
    final days = DateTime(year, month + 1, 0).day;
    if (dayNumber > days) {
      return pw.Container(decoration: pw.BoxDecoration(color: const PdfColor.fromInt(0xFFE9E9EC), border: border));
    }
    final day = DateTime(year, month, dayNumber);
    final weekend = day.weekday >= 6;
    final ofDay = events.where((e) => e.covers(day)).toList();
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 1.5),
      decoration: pw.BoxDecoration(color: weekend ? _weekend : null, border: border),
      child: pw.Row(
        children: [
          pw.SizedBox(
            width: 11,
            child: pw.Text(weekdays[day.weekday - 1].substring(0, weekdays[day.weekday - 1].length.clamp(0, 2)),
                style: pw.TextStyle(fontSize: 5.5, color: weekend ? PdfColors.black : _muted)),
          ),
          if (ofDay.isNotEmpty)
            pw.Expanded(
              child: pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 1.5),
                decoration: pw.BoxDecoration(
                  color: fillOf(ofDay.first.group.colorIndex),
                  borderRadius: pw.BorderRadius.circular(1),
                ),
                child: pw.Text(
                  ofDay.first.title,
                  maxLines: 1,
                  overflow: pw.TextOverflow.clip,
                  style: pw.TextStyle(fontSize: 5.5, color: textOf(ofDay.first.group.colorIndex)),
                ),
              ),
            ),
          for (final e in ofDay.skip(1).take(2))
            pw.Container(
              margin: const pw.EdgeInsets.only(left: 1),
              padding: const pw.EdgeInsets.symmetric(horizontal: 1),
              decoration: pw.BoxDecoration(color: fillOf(e.group.colorIndex), borderRadius: pw.BorderRadius.circular(1)),
              child: pw.Text(e.group.abbreviation,
                  style: pw.TextStyle(fontSize: 5, fontWeight: pw.FontWeight.bold, color: textOf(e.group.colorIndex))),
            ),
          if (ofDay.length > 3) pw.Text('+', style: const pw.TextStyle(fontSize: 5.5, color: _muted)),
        ],
      ),
    );
  }

  /// Year list: all Termine by month in a table (A4 portrait, several pages).
  static Future<Uint8List> buildList({
    required List<DateTime> months,
    required List<OrgCalendarPdfEvent> events,
    required List<OrgCalendarPdfGroup> groups,
    required String title,
    String? subtitle,
    PdfBranding? branding,
  }) async {
    final doc = pw.Document(theme: await PdfFonts.theme());
    final locale = currentIntlLocale();
    final l10n = l10nWithoutContext;
    final dateFormat = DateFormat('E dd.MM.', locale);
    pw.Widget cell(String text, {bool bold = false, PdfColor? color}) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 2.5),
          child: pw.Text(text,
              style: pw.TextStyle(fontSize: 8.5, fontWeight: bold ? pw.FontWeight.bold : null, color: color)),
        );
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(14 * PdfPageFormat.mm),
      header: (ctx) => ctx.pageNumber == 1
          ? buildPdfBrandingHeader(branding: branding, title: title, subtitle: subtitle)
          : pw.SizedBox(),
      footer: (ctx) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text('${ctx.pageNumber} / ${ctx.pagesCount}', style: const pw.TextStyle(fontSize: 7, color: _muted)),
      ),
      build: (_) => [
        _legend(groups),
        pw.SizedBox(height: 8),
        for (final m in months) ...() {
          final ofMonth = events.where((e) => e.day.year == m.year && e.day.month == m.month).toList();
          if (ofMonth.isEmpty) return <pw.Widget>[];
          return <pw.Widget>[
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 8, bottom: 3),
              child: pw.Text(DateFormat.yMMMM(locale).format(m),
                  style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
            ),
            pw.Table(
              columnWidths: const {
                0: pw.FixedColumnWidth(58),
                1: pw.FixedColumnWidth(34),
                2: pw.FixedColumnWidth(30),
                3: pw.FlexColumnWidth(3),
                4: pw.FlexColumnWidth(2),
              },
              border: const pw.TableBorder(horizontalInside: pw.BorderSide(color: _line, width: 0.4)),
              children: [
                pw.TableRow(
                  repeat: true,
                  decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: _muted, width: 0.6))),
                  children: [
                    cell(l10n.orgAreaPdfColDate, bold: true),
                    cell(l10n.orgAreaPdfColTime, bold: true),
                    cell(l10n.orgAreaPdfColGroup, bold: true),
                    cell(l10n.orgAreaPdfColTitle, bold: true),
                    cell(l10n.orgAreaPdfColPlace, bold: true),
                  ],
                ),
                for (final e in ofMonth)
                  pw.TableRow(children: [
                    cell(e.lastDay != e.day
                        ? '${dateFormat.format(e.day)}–${DateFormat('dd.MM.').format(e.lastDay)}'
                        : dateFormat.format(e.day)),
                    cell(e.time),
                    pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 2),
                      child: pw.Container(
                        padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 0.5),
                        decoration: pw.BoxDecoration(
                            color: fillOf(e.group.colorIndex), borderRadius: pw.BorderRadius.circular(2)),
                        child: pw.Text(e.group.abbreviation,
                            style: pw.TextStyle(
                                fontSize: 8, fontWeight: pw.FontWeight.bold, color: textOf(e.group.colorIndex))),
                      ),
                    ),
                    cell(e.title),
                    cell(e.place ?? ''),
                  ]),
              ],
            ),
          ];
        }(),
        if (events.isEmpty) pw.Text(l10n.orgAreaPdfEmpty, style: const pw.TextStyle(fontSize: 10, color: _muted)),
      ],
    ));
    return doc.save();
  }
}
