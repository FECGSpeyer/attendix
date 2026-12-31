import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:attendix/core/services/pdf_raster_png.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:printing/printing.dart';

void main() {
  testWidgets('a transparent page becomes white, painted pixels stay', (tester) async {
    await tester.runAsync(() async {
      // Left pixel transparent (unpainted paper), right pixel opaque black.
      final page = PdfRaster(2, 1, Uint8List.fromList([0, 0, 0, 0, 0, 0, 0, 255]));

      final png = await rasterToPng(page);

      final codec = await ui.instantiateImageCodec(png);
      final image = (await codec.getNextFrame()).image;
      final rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      expect(rgba!.buffer.asUint8List(), [255, 255, 255, 255, 0, 0, 0, 255]);
    });
  });
}
