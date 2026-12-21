import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../core/providers/song_providers.dart';
import '../../../../../core/services/song_file_removed.dart';
import '../../../../../core/utils/error_message.dart';
import '../../../../../core/utils/toast_helper.dart';
import '../../../../../l10n/l10n.dart';
import '../../../../../shared/widgets/adaptive/adaptive.dart';
import '../../../data/work_files_controller.dart';
import 'work_file_actions.dart';

/// "Dateien wiederherstellen" (Werk "•••"): the replaced and deleted files
/// of the Werk, newest first; one of them can be viewed or brought back.
Future<void> rdShowRemovedFiles(
  BuildContext button,
  WidgetRef ref,
  SongDetailData data,
  List<RemovedSongFile> removed,
) async {
  final l10n = button.l10n;
  final songId = data.song.id;
  if (songId == null || removed.isEmpty) return;
  final now = DateTime.now();
  final index = await showAppActionSheet<int>(
    button,
    title: l10n.redesignWorkRestoreTitle,
    message: l10n.redesignWorkRestoreIntro,
    actions: [
      for (var i = 0; i < removed.length; i++)
        AppActionSheetAction(
          value: i,
          icon: Icons.insert_drive_file_outlined,
          label: _name(removed[i]),
          subtitle: rdRemovedFileReason(l10n, removed[i], now),
        ),
    ],
  );
  if (index == null || !button.mounted) return;
  final entry = removed[index];
  final action = await showAppActionSheet<bool>(
    button,
    title: _name(entry),
    message: rdRemovedFileDetail(l10n, entry, now),
    actions: [
      AppActionSheetAction(value: false, icon: Icons.visibility_outlined, label: l10n.redesignWorkRemovedView),
      AppActionSheetAction(value: true, icon: Icons.restore, label: l10n.redesignWorkRemovedRestore),
    ],
  );
  if (action == null || !button.mounted) return;
  if (!action) {
    await rdOpenWorkFile(button, ref, data.song, entry.songFile, removed: true);
    return;
  }
  try {
    final ok = await ref.read(rdWorkFilesProvider(songId).notifier).restore(entry, mainGroupId: data.mainGroupId);
    if (!button.mounted) return;
    if (ok) {
      ToastHelper.showSuccess(button, l10n.redesignWorkRestored(_name(entry)));
    } else {
      ToastHelper.showError(button, l10n.redesignWorkRestoreGone(_name(entry)));
    }
  } catch (e) {
    if (button.mounted) ToastHelper.showError(button, friendlyErrorMessage(e));
  }
}

String _name(RemovedSongFile entry) => entry.songFile.fileName;

/// "ersetzt aus Sibelius · heute, 14:32".
String rdRemovedFileReason(AppLocalizations l10n, RemovedSongFile entry, DateTime now) {
  final when = rdRemovedWhen(l10n, entry.removedAt, now);
  return switch (entry.reason) {
    RemovedFileReason.sibelius => l10n.redesignWorkRemovedSibelius(when),
    RemovedFileReason.replaced =>
      entry.fromSibelius ? l10n.redesignWorkRemovedSibelius(when) : l10n.redesignWorkRemovedReplaced(when),
    RemovedFileReason.deleted => l10n.redesignWorkRemovedDeleted(when),
  };
}

/// "Gelöscht am 26.11., 18:03 · noch 26 Tage".
String rdRemovedFileDetail(AppLocalizations l10n, RemovedSongFile entry, DateTime now) {
  final when = rdRemovedWhen(l10n, entry.removedAt, now);
  final days = rdRemovedDaysLeft(entry, now);
  return switch (entry.reason) {
    RemovedFileReason.sibelius => l10n.redesignWorkRemovedAtSibelius(when, days),
    RemovedFileReason.replaced =>
      entry.fromSibelius
          ? l10n.redesignWorkRemovedAtSibelius(when, days)
          : l10n.redesignWorkRemovedAtReplaced(when, days),
    RemovedFileReason.deleted => l10n.redesignWorkRemovedAtDeleted(when, days),
  };
}

/// Full days until the entry is gone (at least 1 while it is shown).
int rdRemovedDaysLeft(RemovedSongFile entry, DateTime now) {
  final left = entry.expiresAt().difference(now.toUtc());
  final days = (left.inHours / 24).ceil();
  return days < 1 ? 1 : days;
}

/// "heute, 14:32", "gestern, 09:10" or "28.11., 18:03" (local time).
String rdRemovedWhen(AppLocalizations l10n, DateTime at, DateTime now) {
  final local = at.toLocal();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(local.year, local.month, local.day);
  final time = DateFormat('HH:mm').format(local);
  final ago = today.difference(day).inDays;
  if (ago == 0) return l10n.redesignWorkRemovedToday(time);
  if (ago == 1) return l10n.redesignWorkRemovedYesterday(time);
  return '${DateFormat('dd.MM.').format(local)}, $time';
}
