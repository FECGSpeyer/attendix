import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../core/providers/song_providers.dart';
import '../../../../../core/theme/design_theme.dart';
import '../../../../../data/models/song/song.dart';
import '../../../../../l10n/l10n.dart';
import '../../../../../shared/widgets/components/components.dart';
import '../../../data/sibelius/sibelius_logic.dart';
import '../../../data/sibelius/sibelius_sync.dart';
import 'sibelius_actions.dart';

/// "Weiterbearbeiten" above "Noten & Dateien" (Mac and Windows app): the files of this
/// Werk the signed-in user opened in Sibelius or Word through Attendix, each
/// with "Weiter in Sibelius" / "Weiter in Word". Shows "Lädt hoch …" while
/// a save goes up and "Noch nicht hochgeladen" with "Erneut hochladen" when
/// it failed; a save that went up as a copy is noted once. Gone when nothing
/// is open.
class RdContinueEditingCard extends ConsumerWidget {
  const RdContinueEditingCard({super.key, required this.data, required this.files});

  final SongDetailData data;

  /// The files of the Werk shown on the page (a file just deleted is gone).
  final List<SongFile> files;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songId = data.song.id;
    if (!rdSibeliusSupported || songId == null) return const SizedBox.shrink();
    final tenantId = rdSongTenantId(ref);
    if (tenantId == null) return const SizedBox.shrink();
    final state = ref.watch(rdSibeliusSyncProvider);
    final rows = [
      for (final copy in state.open)
        if (copy.tenantId == tenantId && copy.songId == songId)
          if (files.where((f) => copy.matches(tenantId, songId, f)).firstOrNull ?? _unsaved(copy, state)
              case final file?)
            (copy, file),
    ];
    final conflicts = [
      for (final c in state.conflicts)
        if (c.tenantId == tenantId && c.songId == songId) c,
    ];
    if (rows.isEmpty && conflicts.isEmpty) return const SizedBox.shrink();
    final p = context.rd;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: RdCard(
        key: const Key('rd-continue-editing'),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header: true, child: RdEyebrow(context.l10n.redesignFilesContinueTitle)),
            const SizedBox(height: 6),
            for (final conflict in conflicts) _ConflictNote(conflict: conflict),
            for (final (i, (copy, file)) in rows.indexed) ...[
              if (i > 0) Divider(height: 1, thickness: 0.5, color: p.line),
              _OpenFileRow(
                data: data,
                copy: copy,
                file: file,
                uploading: state.uploading.contains(copy.path),
                locked: state.locked.contains(copy.path),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The file of [copy] as it was opened, when it is no longer among the files
/// of the Werk (replaced or deleted in Attendix meanwhile) but a save of it
/// still waits or goes up (as a copy then): it stays in the card until then.
SongFile? _unsaved(RdSibeliusCheckout copy, RdSibeliusState state) {
  if (!rdSibeliusUploadPending(copy) && !state.uploading.contains(copy.path) && !state.locked.contains(copy.path)) {
    return null;
  }
  return SongFile(
    fileName: copy.fileName,
    fileType: '',
    url: copy.url,
    storageName: copy.storageName,
    instrumentId: copy.instrumentId,
    note: copy.note,
  );
}

/// "14:05" today, else "12.12.".
String _when(BuildContext context, int ms) {
  final time = DateTime.fromMillisecondsSinceEpoch(ms);
  final now = DateTime.now();
  final locale = Localizations.localeOf(context).toLanguageTag();
  final today = time.year == now.year && time.month == now.month && time.day == now.day;
  return today ? DateFormat.Hm(locale).format(time) : DateFormat.Md(locale).format(time);
}

enum _Action { reveal, finish }

class _OpenFileRow extends ConsumerWidget {
  const _OpenFileRow({
    required this.data,
    required this.copy,
    required this.file,
    required this.uploading,
    required this.locked,
  });

  final SongDetailData data;
  final RdSibeliusCheckout copy;
  final SongFile file;
  final bool uploading;

  /// Saved, but the file is held open (Word on Windows): goes up once closed.
  final bool locked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final word = rdIsWordFile(file);
    final failed = !uploading && !locked && rdSibeliusUploadPending(copy);

    final Widget? status;
    if (uploading) {
      status = Row(
        children: [
          SizedBox.square(dimension: 12, child: CircularProgressIndicator(strokeWidth: 1.6, color: p.softText)),
          const SizedBox(width: 6),
          Flexible(child: Text(l10n.redesignFilesUploading, style: RdType.meta(p, size: 13))),
        ],
      );
    } else if (locked) {
      status = Text(l10n.redesignFilesContinueWaitsForClose, style: RdType.meta(p, size: 13));
    } else if (failed) {
      // When it was saved (only on this device so far).
      status = Text(
        l10n.redesignFilesContinueNotUploadedAt(_when(context, copy.failedModified!)),
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.late),
      );
    } else if (copy.openedAt != null) {
      status = Text(
        l10n.redesignFilesContinueOpenedAt(_when(context, copy.openedAt!)),
        style: RdType.meta(p, size: 13),
      );
    } else {
      status = null;
    }

    final more = PopupMenuButton<_Action>(
      tooltip: l10n.redesignFilesContinueMore(copy.fileName),
      icon: Icon(Icons.more_horiz, color: p.text2),
      onSelected:
          (action) => switch (action) {
            _Action.reveal => rdRevealOpenCopy(context, copy),
            _Action.finish => rdFinishEditing(context, ref, copy),
          },
      itemBuilder:
          (_) => [
            PopupMenuItem(
              value: _Action.reveal,
              child: _MenuLabel(icon: Icons.folder_open_outlined, label: l10n.redesignFilesContinueReveal),
            ),
            PopupMenuItem(
              value: _Action.finish,
              child: _MenuLabel(icon: Icons.task_alt, label: l10n.redesignFilesContinueFinish),
            ),
          ],
    );
    final button = RdContinueButton(
      label: word ? l10n.redesignFilesContinueWord : l10n.redesignFilesContinueSibelius,
      onPressed: () => rdContinueEditing(context, ref, data, file),
    );

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          copy.fileName,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: p.text),
        ),
        if (status != null) ...[const SizedBox(height: 2), status],
      ],
    );
    // Theme font (web font on the PWA), only size and weight change.
    final actionStyle = (Theme.of(context).textTheme.labelLarge ?? const TextStyle()).copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w600,
    );
    final actions =
        failed
            ? Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                spacing: 4,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  // At least 36 high and growing with large text, 14 like
                  // "Im Ordner zeigen" next to it.
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: p.late,
                      backgroundColor: p.surface,
                      side: BorderSide(color: p.late, width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(p.buttonRadius)),
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      textStyle: actionStyle,
                    ),
                    onPressed: () => ref.read(rdSibeliusSyncProvider.notifier).retry(),
                    child: Text(l10n.redesignFilesContinueRetry),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: p.link,
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      textStyle: actionStyle,
                    ),
                    onPressed: () => rdRevealOpenCopy(context, copy),
                    child: Text(l10n.redesignFilesContinueReveal),
                  ),
                ],
              ),
            )
            : null;

    final row = LayoutBuilder(
      builder: (context, c) {
        // Narrow or large text: the button goes below the name.
        final narrow = c.maxWidth < 480 || MediaQuery.textScalerOf(context).scale(1) > 1.3;
        final icon = RdRowIcon(
          failed ? Icons.cloud_off_outlined : (word ? Icons.description_outlined : Icons.music_note_outlined),
          color: failed ? p.late : p.softText,
          background: failed ? p.lateSoft : p.soft,
        );
        if (narrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(padding: const EdgeInsets.only(top: 2), child: icon),
                  const SizedBox(width: 12),
                  Expanded(child: text),
                  more,
                ],
              ),
              if (actions != null) actions,
              const SizedBox(height: 8),
              button,
            ],
          );
        }
        final lead = [Padding(padding: const EdgeInsets.only(top: 2), child: icon), const SizedBox(width: 12)];
        if (actions != null) {
          // With "Erneut hochladen" below the name the row is taller: the
          // button and ••• sit in its middle, icon and name stay at the top.
          return Row(
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...lead,
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text, actions])),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              button,
              more,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [...lead, Expanded(child: text), const SizedBox(width: 8), button, more],
        );
      },
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child:
          failed
              ? DecoratedBox(
                key: const Key('rd-continue-failed'),
                decoration: BoxDecoration(color: p.lateSoft, borderRadius: BorderRadius.circular(12)),
                child: Padding(padding: const EdgeInsets.fromLTRB(8, 8, 0, 8), child: row),
              )
              : row,
    );
  }
}

class _MenuLabel extends StatelessWidget {
  const _MenuLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return Row(
      children: [Icon(icon, size: 20, color: p.text2), const SizedBox(width: 12), Flexible(child: Text(label))],
    );
  }
}

/// A save that went up as a copy: noted once, closed with ×.
class _ConflictNote extends ConsumerWidget {
  const _ConflictNote({required this.conflict});

  final RdSibeliusConflict conflict;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final word = rdIsWordName(conflict.fileName);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: DecoratedBox(
        decoration: BoxDecoration(color: p.soft, borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 0, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Icon(Icons.call_split, size: 18, color: p.softText),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    word
                        ? l10n.redesignFilesWordSavedAsCopy(conflict.fileName, conflict.copyName)
                        : l10n.redesignFilesSibeliusSavedAsCopy(conflict.fileName, conflict.copyName),
                    style: TextStyle(fontSize: 14, color: p.text),
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.redesignFilesDismiss,
                icon: Icon(Icons.close, size: 20, color: p.text2),
                onPressed: () => ref.read(rdSibeliusSyncProvider.notifier).dismissConflict(conflict),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Weiter in Sibelius ↗" / "Weiter in Word ↗": soft pill that opens the
/// open copy again.
class RdContinueButton extends StatelessWidget {
  const RdContinueButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return Material(
      color: p.soft,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.softText)),
                ),
                const SizedBox(width: 4),
                Icon(Icons.north_east, size: 16, color: p.softText),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Small dot at the icon of a file opened in Sibelius or Word through
/// Attendix (amber while a save is not uploaded yet).
class RdOpenDot extends StatelessWidget {
  const RdOpenDot({super.key, required this.copy, required this.child});

  final RdSibeliusCheckout? copy;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final copy = this.copy;
    if (copy == null) return child;
    final p = context.rd;
    final failed = rdSibeliusUploadPending(copy);
    // Sized by [child] (also in a wider slot such as the 36 px icon column
    // of the table): the child keeps its place, the dot sits at its corner.
    return Center(
      widthFactor: 1,
      heightFactor: 1,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          child,
          Positioned(
            top: -2,
            right: -2,
            child: Semantics(
              label: failed ? context.l10n.redesignFilesSibeliusWaiting : context.l10n.redesignFilesContinueTitle,
              child: Container(
                key: const Key('rd-open-dot'),
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: failed ? p.late : p.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: p.surface, width: 1.5),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
