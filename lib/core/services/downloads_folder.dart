import '../../l10n/l10n.dart';

/// Werk files downloaded in the Mac app land in "Downloads" (no share
/// sheet). Shared by the platform savers (`zip_service_io.dart` writes the
/// file, the web and stub savers never do) and the toast after saving.

/// Name of the [n]th try for [fileName] in "Downloads", like the Finder
/// and Safari: `Noten.pdf`, `Noten (1).pdf`, `Noten (2).pdf` … Characters a
/// file name cannot hold (`/`, `:`) become `_`; an empty name is "datei".
String downloadFileName(String fileName, int n) {
  var name = fileName.trim().replaceAll(RegExp(r'[/\\:]'), '_');
  if (name.isEmpty || name == '.' || name == '..') name = 'datei';
  if (n == 0) return name;
  final dot = name.lastIndexOf('.');
  // ".hidden" has no extension; "noten.tar" does.
  if (dot <= 0) return '$name ($n)';
  return '${name.substring(0, dot)} ($n)${name.substring(dot)}';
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
