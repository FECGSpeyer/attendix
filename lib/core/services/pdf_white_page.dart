import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Page theme with a white sheet behind the content.
///
/// A PDF page has no background of its own, so the PNG of "Als Bild" came out
/// transparent and looked dark on dark mode devices.
pw.PageTheme whitePageTheme(PdfPageFormat format, pw.EdgeInsets margin) => pw.PageTheme(
      pageFormat: format,
      margin: margin,
      buildBackground: (_) => pw.FullPage(ignoreMargins: true, child: pw.Container(color: PdfColors.white)),
    );
