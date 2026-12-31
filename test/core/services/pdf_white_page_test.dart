import 'package:attendix/core/services/pdf_white_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  test('fills the whole sheet white, also behind the margins', () async {
    final doc = pw.Document(compress: false)
      ..addPage(pw.Page(
        pageTheme: whitePageTheme(PdfPageFormat.a4, const pw.EdgeInsets.all(36)),
        build: (_) => pw.SizedBox(),
      ));
    final source = String.fromCharCodes(await doc.save());

    // White fill colour and a rectangle as large as the A4 sheet.
    expect(source, contains('1 1 1 rg'));
    expect(source, matches(RegExp(r'0 0 595\.\d+ 841\.\d+ re')));
  });
}
