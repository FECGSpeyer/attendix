import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:printing/printing.dart';

/// PNG of a rasterised PDF page on white paper. `Printing.raster` leaves
/// everything the page does not paint transparent, which dark mode photo
/// viewers and chats show as black behind the dark text.
Future<Uint8List> rasterToPng(PdfRaster page) async {
  final source = await page.toImage();
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder)
    ..drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src)
    ..drawImage(source, ui.Offset.zero, ui.Paint());
  final picture = recorder.endRecording();
  final image = await picture.toImage(page.width, page.height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  source.dispose();
  picture.dispose();
  image.dispose();
  return data!.buffer.asUint8List();
}
