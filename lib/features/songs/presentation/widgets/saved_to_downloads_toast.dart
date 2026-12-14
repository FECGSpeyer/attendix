import 'package:flutter/material.dart';

import '../../../../core/services/native/document_opener.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../l10n/l10n.dart';

/// After "Herunterladen" of Werk files in the Mac app: "In Downloads
/// gespeichert" with "Im Finder zeigen". [path] is where the file went;
/// null (share sheet, browser download) shows nothing.
void showSavedToDownloads(BuildContext context, String? path) {
  if (path == null || !context.mounted) return;
  final l10n = context.l10n;
  ToastHelper.showSuccess(
    context,
    l10n.redesignWorkFileSavedToDownloads,
    duration: const Duration(seconds: 5),
    action: ToastAction(label: l10n.redesignWorkFileShowInFinder, onPressed: () => revealInFinder(path)),
  );
}
