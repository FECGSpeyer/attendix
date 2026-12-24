part of 'work_page.dart';

/// One file: a tap opens it, "•••" holds the rest.
class _FileRow extends StatelessWidget {
  const _FileRow({
    required this.file,
    required this.label,
    required this.detail,
    required this.onOpen,
    required this.onMore,
    this.checked,
    this.onLongPress,
    this.openCopy,
  });

  final SongFile file;
  final String label;
  final String detail;
  final VoidCallback onOpen;
  final void Function(BuildContext button) onMore;

  /// Selecting several files (after a long press): whether this one is
  /// picked; null outside selection mode. A circle takes the place of the
  /// icon and "•••", as in "Mitglieder".
  final bool? checked;
  final VoidCallback? onLongPress;

  /// Opened in Sibelius or Word through Attendix (Mac app): a dot at the icon.
  final RdSibeliusCheckout? openCopy;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final audio = rdIsAudioFile(file);
    final isChecked = checked;
    return Semantics(
      checked: isChecked,
      child: RdListRow(
        leading:
            isChecked != null
                ? SizedBox.square(
                  dimension: 32,
                  child: Icon(
                    isChecked ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: isChecked ? p.primary : p.text2,
                  ),
                )
                : RdOpenDot(
                  copy: openCopy,
                  child: RdRowIcon(
                    audio
                        ? Icons.graphic_eq
                        : (SongUtils.isPdf(file) ? Icons.description_outlined : Icons.insert_drive_file_outlined),
                    color: audio ? p.text2 : p.softText,
                    background: audio ? p.track : p.soft,
                  ),
                ),
        title: label,
        subtitle: detail,
        showChevron: false,
        selected: isChecked == true,
        onTap: onOpen,
        onLongPress: onLongPress,
        trailing:
            isChecked != null
                ? const SizedBox.square(dimension: 48)
                : Builder(
                  builder:
                      (button) => IconButton(
                        tooltip: context.l10n.redesignWorkFileMore(label),
                        icon: Icon(Icons.more_horiz, color: p.link),
                        onPressed: () => onMore(button),
                      ),
                ),
      ),
    );
  }
}

/// "Keine Noten: Horn": somebody plays in these groups, but there are no
/// Noten for them yet. Calm neutral pill under "Noten & Dateien" showing all
/// affected groups inline without an upload CTA.
class _MissingPill extends StatelessWidget {
  const _MissingPill({required this.missing});

  final List<Group> missing;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final names = [for (final g in missing) g.name].join(', ');
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.track,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1.5),
              child: Icon(Icons.info_outline, size: 14, color: p.text2),
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                context.l10n.redesignWorkNoNotesFor(names),
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.text2, height: 1.35),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Floating single-row selection bar for picked work files (Option A): close
/// icon + selection count on the left, tonal delete icon and primary share /
/// download button on the right, using [context.rd] surface/status tokens.
class _WorkFileSelectionBar extends StatelessWidget {
  const _WorkFileSelectionBar({
    super.key,
    required this.label,
    required this.primaryIcon,
    required this.primaryLabel,
    required this.onPrimary,
    required this.onClose,
    this.deleteTooltip,
    this.onDelete,
  });

  final String label;
  final IconData primaryIcon;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final VoidCallback onClose;
  final String? deleteTooltip;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    const radius = BorderRadius.all(Radius.circular(18));

    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: radius,
        border: Border.all(color: p.line),
        boxShadow: [
          BoxShadow(
            color: p.text.withValues(alpha: p.brightness == Brightness.dark ? 0.35 : 0.10),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              IconButton(
                tooltip: l10n.redesignCommonCancel,
                onPressed: onClose,
                style: IconButton.styleFrom(
                  foregroundColor: p.text2,
                  minimumSize: const Size(36, 36),
                  fixedSize: const Size(36, 36),
                  padding: EdgeInsets.zero,
                ),
                icon: const Icon(Icons.close, size: 20),
              ),
              const SizedBox(width: 2),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: p.text),
                  ),
                ),
              ),
              if (onDelete != null) ...[
                IconButton(
                  tooltip: deleteTooltip ?? l10n.redesignFilesDelete,
                  onPressed: onDelete,
                  style: IconButton.styleFrom(
                    backgroundColor: p.absentSoft,
                    foregroundColor: p.absent,
                    minimumSize: const Size(40, 40),
                    fixedSize: const Size(40, 40),
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.delete_outline, size: 20),
                ),
                const SizedBox(width: 8),
              ],
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: p.primary,
                  foregroundColor: p.onPrimary,
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(p.buttonRadius)),
                  textStyle: (Theme.of(context).textTheme.labelLarge ?? const TextStyle()).copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onPressed: onPrimary,
                icon: Icon(primaryIcon, size: 18),
                label: Text(primaryLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "+ Hinzufügen" on the right of "Noten & Dateien".
class _AddLink extends StatelessWidget {
  const _AddLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add, size: 20, color: p.link),
                const SizedBox(width: 4),
                Text(label, style: TextStyle(fontSize: 17, color: p.link)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Werk without files, for editors: the next step right there.
class _AddFilesCard extends StatelessWidget {
  const _AddFilesCard({required this.onPick});

  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    return RdCard(
      onTap: onPick,
      border: Border.all(color: p.offBorder, width: 1.5),
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: Column(
        children: [
          RdRowIcon(Icons.upload_outlined, color: p.softText, background: p.soft),
          const SizedBox(height: 10),
          Text(l10n.redesignWorkAddTitle, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: p.text)),
          const SizedBox(height: 4),
          Text(l10n.redesignWorkAddHint, textAlign: TextAlign.center, style: RdType.meta(p, size: 14)),
          const SizedBox(height: 12),
          RdPrimaryButton(
            label: l10n.redesignWorkAddPick,
            icon: Icons.folder_open_outlined,
            height: 44,
            onPressed: onPick,
          ),
          // "Am Computer": not on a phone-sized browser window.
          if (isFileDropSupported && MediaQuery.sizeOf(context).width >= 600) ...[
            const SizedBox(height: 8),
            Text(l10n.redesignWorkAddDrop, textAlign: TextAlign.center, style: RdType.meta(p, size: 13)),
          ],
        ],
      ),
    );
  }
}

/// The top card of the Werk page alone (layout tests).
@visibleForTesting
Widget rdWorkPartCardForTest({required String title, required String detail, String? continueLabel}) =>
    _PartCard(eyebrow: 'Für die Leitung', title: title, detail: detail, onOpen: () {}, continueLabel: continueLabel);

/// The top card with "Öffnen": "Deine Stimme" (the person's part), or for
/// conductors the score or all parts. The whole card opens it too; sharing
/// and the rest are in the file's "•••" under Noten & Dateien.
class _PartCard extends StatelessWidget {
  const _PartCard({
    required this.eyebrow,
    required this.title,
    required this.detail,
    required this.onOpen,
    this.recordings = const [],
    this.continueLabel,
  });

  final String eyebrow;
  final String title;
  final String detail;
  final VoidCallback onOpen;

  /// "Weiter in Sibelius" instead of "Öffnen" while the file is open there.
  final String? continueLabel;

  /// Recording rows in the same card, below the file.
  final List<Widget> recordings;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    // Only "Öffnen": the file's "•••" is in Noten & Dateien below.
    final actions = [
      FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: p.onPrimary,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(p.buttonRadius)),
          // Theme font (web font on the PWA), like RdPrimaryButton.
          textStyle: (Theme.of(context).textTheme.labelLarge ?? const TextStyle()).copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        onPressed: onOpen,
        child:
            continueLabel == null
                ? Text(l10n.redesignWorkOpen)
                : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: Text(continueLabel!)),
                    const SizedBox(width: 6),
                    const Icon(Icons.north_east, size: 18),
                  ],
                ),
      ),
    ];
    final info = Row(
      children: [
        ExcludeSemantics(
          child: Container(
            width: 52,
            height: 68,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            decoration: BoxDecoration(
              color: p.bg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: p.offBorder),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [for (var i = 0; i < 5; i++) Container(height: 2, color: p.text2.withValues(alpha: 0.5))],
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RdEyebrow(eyebrow),
              const SizedBox(height: 2),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: p.text),
              ),
              Text(detail, maxLines: 1, overflow: TextOverflow.ellipsis, style: RdType.meta(p, size: 13)),
            ],
          ),
        ),
      ],
    );
    final file = LayoutBuilder(
      builder: (context, constraints) {
        // Small phones and large text: the buttons move below the text,
        // next to it they would squeeze the title into one letter a line.
        // "Weiter in Sibelius" is longer than "Öffnen".
        final compact =
            constraints.maxWidth < MediaQuery.textScalerOf(context).scale(continueLabel == null ? 300 : 400);
        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              info,
              const SizedBox(height: 10),
              // Flexible: a longer label ("Continue in Sibelius") wraps
              // inside the button instead of running out of the card.
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [for (final a in actions) Flexible(child: a)]),
            ],
          );
        }
        return Row(children: [Expanded(child: info), const SizedBox(width: 8), ...actions]);
      },
    );
    if (recordings.isEmpty) return RdCard(padding: const EdgeInsets.all(14), onTap: onOpen, child: file);
    return RdCard(
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(onTap: onOpen, child: Padding(padding: const EdgeInsets.all(14), child: file)),
          for (final row in recordings) ...[Divider(height: 1, thickness: 1, color: p.line), row],
        ],
      ),
    );
  }
}

/// The recordings without a card on top (no own part / nothing on top).
class _RecordingsCard extends StatelessWidget {
  const _RecordingsCard({required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return RdCard(
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: p.line),
            rows[i],
          ],
        ],
      ),
    );
  }
}

/// A recording as one row: play / pause, title, "Läuft · 1:12 von 3:48"
/// while it is the loaded track, and "•••". Progress, seeking and 0,8× are
/// in the player bar at the bottom of the app.
class _RecordingRow extends ConsumerWidget {
  const _RecordingRow({required this.song, required this.file, this.title, this.onMore, this.public = false});

  final Song song;
  final SongFile file;

  /// Public Werk page: the system player gets no group logo (the visitor
  /// may be signed in to another group).
  final bool public;

  /// Instead of "Aufnahme vom …" (practice recording of a voice).
  final String? title;
  final void Function(BuildContext button)? onMore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final audio = ref.watch(audioPlayerServiceProvider);
    final service = ref.read(audioPlayerServiceProvider.notifier);
    final mine = audio.currentUrl == file.url;
    final playing = mine && audio.isPlaying;
    final created = DateTime.tryParse(file.createdAt ?? '');
    final name =
        title ??
        (created == null
            ? l10n.redesignWorkRecording
            : l10n.redesignWorkRecordingFrom(DateFormat.Md(currentIntlLocale()).format(created.toLocal())));
    final position = AudioPlayerService.formatTime(audio.currentTime);
    final length = audio.duration > Duration.zero ? AudioPlayerService.formatTime(audio.duration) : '–:––';
    final detail =
        !mine
            ? rdFileKind(file)
            : playing
            ? l10n.redesignWorkPlayingAt(position, length)
            : l10n.redesignWorkPausedAt(position, length);

    void toggle() {
      if (mine) {
        service.togglePlayPause();
      } else {
        service.playFromUrl(file.url, file.fileName, song.name, brandedCover: !public);
      }
    }

    return InkWell(
      onTap: toggle,
      child: Padding(
        // Same right edge as the "•••" of the file rows below.
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Row(
          children: [
            Semantics(
              container: true,
              button: true,
              label: playing ? l10n.redesignWorkPause : l10n.redesignWorkPlay,
              excludeSemantics: true,
              child: Material(
                color: playing ? p.primary : p.soft,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: toggle,
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(playing ? Icons.pause : Icons.play_arrow, color: playing ? p.onPrimary : p.softText),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: p.text),
                  ),
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: mine ? FontWeight.w600 : FontWeight.w400,
                      color: mine ? p.link : p.text2,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            if (onMore != null)
              Builder(
                builder:
                    (button) => IconButton(
                      tooltip: l10n.redesignWorkFileMore(name),
                      icon: Icon(Icons.more_horiz, color: p.link),
                      onPressed: () => onMore!(button),
                    ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Label over one group of „Noten & Dateien“ ("PDF-DATEIEN · 3"): a tap
/// folds the group, the chevron shows its state. Without [onToggle] (while
/// selecting) a plain label.
class _FileGroupLabel extends StatelessWidget {
  const _FileGroupLabel({required this.group, required this.count, required this.collapsed, this.onToggle});

  final RdFileGroup group;
  final int count;
  final bool collapsed;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final label = rdFileGroupLabel(context, group);
    final text = RdEyebrow('$label · $count');
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        header: true,
        button: onToggle != null,
        expanded: onToggle == null ? null : !collapsed,
        child: InkWell(
          key: Key('rd-work-file-group-${group.name}'),
          onTap: onToggle,
          borderRadius: BorderRadius.circular(8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: text),
                if (onToggle != null) ...[
                  const SizedBox(width: 2),
                  AnimatedRotation(
                    turns: collapsed ? -0.25 : 0,
                    duration: const Duration(milliseconds: 160),
                    child: Icon(Icons.expand_more_rounded, size: 18, color: p.softText),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
