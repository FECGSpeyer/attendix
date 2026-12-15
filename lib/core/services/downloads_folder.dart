import 'dart:convert' show utf8;

import '../../l10n/l10n.dart';

/// Werk files downloaded in the Mac app land in "Downloads" (no share
/// sheet). Shared by the platform savers (`zip_service_io.dart` writes the
/// file, the web and stub savers never do) and the toast after saving.

/// NUL, control characters (C0, DEL, C1) and invisible marks: direction
/// marks and overrides (U+061C, U+200E/F, U+202A–U+202E, U+2066–U+2069),
/// zero-width characters (U+200B–U+200D, U+2060–U+2065, U+FEFF) and the
/// line and paragraph separators. macOS cuts a path at the first NUL
/// ("test.command\x00.pdf" would become "test.command"), and the direction
/// marks can make "rdp.exe" look like "exe.pdf".
final _invisible = RegExp('[\\x00-\\x1f\\x7f-\\x9f\u061c\u200b-\u200f\u2028-\u202e\u2060-\u2069\ufeff]');

/// Longest stem (the name before the extension) in UTF-8 bytes; macOS
/// allows 255 bytes for the whole name, the rest is for " (12)" and ".pdf".
const maxFileStemBytes = 200;

/// [name] without NUL, control and invisible characters, without leading
/// dots (no hidden files, also not ". .zshrc") and without surrounding
/// spaces.
String stripUnsafeNameChars(String name) => name.replaceAll(_invisible, '').replaceFirst(RegExp(r'^[\s.]+'), '').trim();

/// Characters Windows does not allow in a file or folder name.
final windowsForbiddenNameChars = RegExp(r'[<>:"/\\|?*]');

/// Device names Windows reserves, also with spaces or an extension after
/// them ("CON", "nul.txt", "COM1 .sib", "LPT¹").
final _windowsReservedName = RegExp(r'^(con|prn|aux|nul|com[0-9¹²³]|lpt[0-9¹²³])\s*(\..*)?$', caseSensitive: false);

/// [name] as Windows can store it: the characters `< > : " / \ | ? *`
/// become [replacement], trailing dots and spaces go (Windows drops them
/// itself, so "Lied." and "Lied" would be the same file) and a reserved
/// device name ("CON", "AUX.sib", "COM1", "LPT1" …) gets a leading "_".
/// Does nothing else (see [stripUnsafeNameChars]); may return "".
String windowsSafeName(String name, {String replacement = '_'}) {
  var s = name.replaceAll(windowsForbiddenNameChars, replacement).replaceFirst(RegExp(r'[\s.]+$'), '');
  if (_windowsReservedName.hasMatch(s)) s = '_$s';
  return s;
}

/// [text] shortened to at most [maxBytes] UTF-8 bytes, never in the middle
/// of a character.
String truncateUtf8(String text, int maxBytes) {
  if (utf8.encode(text).length <= maxBytes) return text;
  final out = StringBuffer();
  var bytes = 0;
  for (final rune in text.runes) {
    final char = String.fromCharCode(rune);
    final size = utf8.encode(char).length;
    if (bytes + size > maxBytes) break;
    bytes += size;
    out.write(char);
  }
  return out.toString();
}

/// Where the extension of [name] starts (the dot), or -1 when it has none.
/// Only a real extension counts: 1 to 8 letters or digits with at least
/// one letter ("Noten.pdf", "Lied.mp3"), not the end of "Mozart Op. 42"
/// or "Op.42".
int fileExtensionStart(String name) {
  final dot = name.lastIndexOf('.');
  if (dot <= 0) return -1;
  final ext = name.substring(dot + 1);
  return RegExp(r'^(?=.*[A-Za-z])[A-Za-z0-9]{1,8}$').hasMatch(ext) ? dot : -1;
}

/// Name of the [n]th try for [fileName] in "Downloads", like the Finder
/// and Safari: `Noten.pdf`, `Noten (1).pdf`, `Noten (2).pdf` … Characters a
/// file name cannot hold (`/`, `:`, NUL, control and direction characters)
/// go, leading dots too; a long stem is shortened before the extension; an
/// empty name is "datei".
String downloadFileName(String fileName, int n) {
  var name = stripUnsafeNameChars(fileName.replaceAll(RegExp(r'[/\\:]'), '_'));
  if (name.isEmpty) name = 'datei';
  final dot = fileExtensionStart(name);
  final ext = dot < 0 ? '' : name.substring(dot);
  var stem = dot < 0 ? name : name.substring(0, dot);
  stem = truncateUtf8(stem, maxFileStemBytes).trimRight();
  if (stem.isEmpty) stem = 'datei';
  return n == 0 ? '$stem$ext' : '$stem ($n)$ext';
}

/// The sandboxed Mac app gets "Downloads" inside its container
/// (`~/Library/Containers/<id>/Data/Downloads`). When [path] (symlinks
/// already resolved) is still inside the container, this is the real
/// `~/Downloads` the user sees in the Finder (as in `sibelius_sync.dart`).
String withoutSandboxContainer(String path) {
  final container = path.indexOf('/Library/Containers/');
  return container > 0 ? '${path.substring(0, container)}/Downloads' : path;
}

/// The file could not be written to "Downloads" (folder missing, no
/// permission, disk full). [cause] is the original error, for the log.
class DownloadsFolderException implements Exception {
  const DownloadsFolderException([this.cause]);

  final Object? cause;

  String message(AppLocalizations l10n) => l10n.redesignWorkFileSaveToDownloadsFailed;

  @override
  String toString() => 'DownloadsFolderException: $cause';
}
