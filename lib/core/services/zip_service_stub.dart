import 'dart:typed_data';
import 'dart:ui' show Rect;

/// Stub implementation - should never be called
Future<void> saveZipFile(
  Uint8List data,
  String fileName, {
  String? text,
  Rect? sharePositionOrigin,
}) async {
  throw UnsupportedError('Platform not supported');
}

/// Stub implementation - should never be called
Future<String?> saveDownload(
  Uint8List data,
  String fileName, {
  String? text,
  Rect? sharePositionOrigin,
}) async {
  throw UnsupportedError('Platform not supported');
}
