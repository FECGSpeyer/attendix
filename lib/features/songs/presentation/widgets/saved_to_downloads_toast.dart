import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/services/native/document_opener.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/design_theme.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../l10n/l10n.dart';

/// After "Herunterladen" of Werk files in the Mac or Windows app: "In Downloads
/// gespeichert" with "Im Ordner zeigen". [path] is where the file went;
/// null (share sheet, browser download) shows nothing.
///
/// Floating at the bottom like the other confirmations of the new design
/// (`RdUndoBar`, `snackBarTheme`: toast colours of the colour world, radius
/// 14, at most 560 wide), so it never covers the header ("Bearbeiten").
/// When the bar is narrow or the text large, the action moves below the
/// message; × closes it.
///
/// From a bottom sheet (the song menu of "Ablauf" and "Nächste Lieder") the
/// page's bar would sit behind the sheet: there the toast of the root
/// overlay shows it above every sheet ([ToastHelper]). When "Im Ordner
/// zeigen" cannot open the folder, a short error says so.
void showSavedToDownloads(BuildContext context, String? path) {
  if (path == null || !context.mounted) return;
  final l10n = context.l10n;
  final route = ModalRoute.of(context);
  if (route is PopupRoute || (route != null && !route.isCurrent)) {
    final root = Navigator.maybeOf(context, rootNavigator: true)?.context;
    ToastHelper.showSuccess(
      context,
      l10n.redesignWorkFileSavedToDownloads,
      duration: const Duration(seconds: 6),
      action: ToastAction(
        label: l10n.redesignWorkFileShowInFolder,
        onPressed: () => _reveal(path, root, l10n),
      ),
    );
    return;
  }
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final p = context.rd;
  final width = math.min(560.0, MediaQuery.sizeOf(context).width - 32);
  late final ScaffoldFeatureController<SnackBar, SnackBarClosedReason> bar;
  final action = TextButton(
    onPressed: () {
      bar.close();
      _reveal(path, messenger.context, l10n);
    },
    style: TextButton.styleFrom(
      foregroundColor: p.toastAction,
      minimumSize: const Size(44, 44),
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    ),
    child: Text(l10n.redesignWorkFileShowInFolder, textAlign: TextAlign.end),
  );
  final message = Row(
    children: [
      Icon(AppIcons.checkCircle, color: p.toastAction, size: 20),
      const SizedBox(width: 10),
      Expanded(child: Text(l10n.redesignWorkFileSavedToDownloads)),
    ],
  );
  messenger.hideCurrentSnackBar();
  bar = messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      width: width,
      duration: const Duration(seconds: 6),
      showCloseIcon: true,
      closeIconColor: p.toastText,
      padding: const EdgeInsetsDirectional.only(start: 16),
      content: LayoutBuilder(
        // Narrow or large text: "Im Ordner zeigen" below the message, so
        // neither is squeezed; it wraps instead of overflowing.
        builder:
            (context, constraints) =>
                constraints.maxWidth < 400 || MediaQuery.textScalerOf(context).scale(15) > 20
                    ? Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(padding: const EdgeInsets.only(top: 4), child: message),
                        Align(alignment: AlignmentDirectional.centerEnd, child: action),
                      ],
                    )
                    : Row(
                      children: [
                        Expanded(child: message),
                        ConstrainedBox(constraints: BoxConstraints(maxWidth: constraints.maxWidth / 2), child: action),
                      ],
                    ),
      ),
    ),
  );
}

/// "Im Ordner zeigen"; when nothing opened, the error toast at [toastContext]
/// (a context that outlives the page: root navigator or messenger).
Future<void> _reveal(String path, BuildContext? toastContext, AppLocalizations l10n) async {
  final shown = await revealInFolder(path);
  if (!shown && toastContext != null && toastContext.mounted) {
    ToastHelper.showError(toastContext, l10n.redesignWorkFileShowInFolderFailed);
  }
}
