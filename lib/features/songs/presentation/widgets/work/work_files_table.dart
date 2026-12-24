part of 'work_files.dart';

// File table UI: toolbar button, drop hint, header/file rows, category
// picker menu, and upload queue progress card.

class _ToolButton extends StatelessWidget {
  const _ToolButton({required this.icon, required this.label, required this.onPressed, this.color});

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      label: Text(label),
      style: TextButton.styleFrom(
        foregroundColor: color ?? p.link,
        minimumSize: const Size(0, 40),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Empty Werk: a frame to drop files into or to click for the picker.
class _DropHint extends StatelessWidget {
  const _DropHint({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return RdCard(
      onTap: onTap,
      border: Border.all(color: p.offBorder, width: 1.5),
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      child: Column(
        children: [
          Icon(Icons.cloud_upload_outlined, size: 36, color: p.text2),
          const SizedBox(height: 8),
          Text(
            isFileDropSupported ? context.l10n.redesignFilesDropHint : context.l10n.redesignFilesPickHint,
            textAlign: TextAlign.center,
            style: RdType.meta(p, size: 15),
          ),
        ],
      ),
    );
  }
}

const double _checkWidth = 44;

/// Left gap of the rows outside selection mode (no checkbox column).
const double _checkGap = 8;
const double _partWidth = 200;
const double _partWidthCompact = 140;
const double _typeWidth = 64;
const double _menuWidth = 44;

/// Label row in the file table where a kind of files starts
/// ("PDF-DATEIEN · 3", "AUDIODATEIEN · 8").
class _GroupLabelRow extends StatelessWidget {
  const _GroupLabelRow({required this.group, required this.count});

  final RdFileGroup group;
  final int count;

  @override
  Widget build(BuildContext context) {
    final label = rdFileGroupLabel(context, group);
    return Semantics(
      header: true,
      child: Padding(
        key: Key('rd-files-group-${group.name}'),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
        child: RdEyebrow('$label · $count'),
      ),
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({
    required this.compact,
    required this.selecting,
    required this.allSelected,
    required this.someSelected,
    required this.onSelectAll,
  });

  final bool compact;
  final bool selecting;
  final bool allSelected;
  final bool someSelected;
  final ValueChanged<bool?> onSelectAll;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final style = TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.text2, letterSpacing: 0.3);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: selecting ? _checkWidth : _checkGap,
            child:
                !selecting
                    ? null
                    : Checkbox(
                      tristate: true,
                      value: allSelected ? true : (someSelected ? null : false),
                      activeColor: p.primary,
                      semanticLabel: l10n.redesignFilesSelectAll,
                      onChanged: (_) => onSelectAll(!allSelected),
                    ),
          ),
          const SizedBox(width: 36),
          Expanded(child: Text(l10n.redesignFilesColName.toUpperCase(), style: style)),
          SizedBox(
            width: compact ? _partWidthCompact : _partWidth,
            child: Text(l10n.redesignFilesColPart.toUpperCase(), style: style),
          ),
          if (!compact) SizedBox(width: _typeWidth, child: Text(l10n.redesignFilesColType.toUpperCase(), style: style)),
          const SizedBox(width: _menuWidth),
        ],
      ),
    );
  }
}

enum _RowAction { sibelius, sibeliusPlugin, word, reveal, finish, share, download, replace, rename, delete }

PopupMenuItem<T> _menuItem<T>(T value, IconData icon, String label, {Color? color, bool enabled = true}) =>
    PopupMenuItem(
      value: value,
      enabled: enabled,
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 12),
          Flexible(child: Text(label, style: TextStyle(color: color), overflow: TextOverflow.ellipsis)),
        ],
      ),
    );

/// What a screen reader reads for a row: name, part and type.
String _rowLabel(BuildContext context, SongFile file, List<Group> groups) =>
    context.l10n.redesignFilesRowLabel(file.fileName, SongUtils.fileLabel(file, groups), rdFileKind(file));

class _FileRow extends StatefulWidget {
  const _FileRow({
    super.key,
    required this.compact,
    required this.selecting,
    this.isLast = false,
    required this.file,
    required this.groups,
    required this.instruments,
    this.openCopy,
    this.offerPlugin = false,
    required this.selected,
    required this.cursor,
    required this.focused,
    required this.renaming,
    required this.renameController,
    required this.renameFocus,
    required this.onTap,
    required this.onToggle,
    required this.onCategory,
    required this.onRenameDone,
    required this.onAction,
  });

  final SongFile file;
  final List<Group> groups;

  /// Groups a file can be moved to (as the old category dialog).
  final List<Group> instruments;

  /// Opened in Sibelius or Word through Attendix: a dot at the icon, and the
  /// menu continues there.
  final RdSibeliusCheckout? openCopy;

  /// "Sibelius-Plugin installieren" in the menu of a .sib (not installed yet).
  final bool offerPlugin;
  final bool selected;
  final bool cursor;

  /// The keyboard row while the table has the focus: the focus ring.
  final bool focused;
  final bool compact;

  /// Last row of the table: its bottom corners follow the card.
  final bool isLast;

  /// Selection mode: the checkbox column shows.
  final bool selecting;
  final bool renaming;
  final TextEditingController renameController;
  final FocusNode renameFocus;
  final VoidCallback onTap;
  final ValueChanged<bool?> onToggle;

  /// null: "Sonstige …" (free text); [_newGroupCategory]: "Neues
  /// Instrument anlegen …".
  final ValueChanged<_Category?> onCategory;
  final ValueChanged<bool> onRenameDone;

  /// The row's context comes along as anchor for the share sheet.
  final void Function(_RowAction action, BuildContext row) onAction;

  @override
  State<_FileRow> createState() => _FileRowState();
}

/// Outside selection mode a checkbox takes the place of the file icon
/// while the mouse is over the row (like Gmail or Google Drive); a click on
/// it, or a long press on the row, starts the selection.
class _FileRowState extends State<_FileRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final _FileRow(
      :file,
      :groups,
      :instruments,
      :openCopy,
      :offerPlugin,
      :selected,
      :cursor,
      :focused,
      :compact,
      :isLast,
      :selecting,
      :renaming,
      :renameController,
      :renameFocus,
      :onTap,
      :onToggle,
      :onCategory,
      :onRenameDone,
      :onAction,
    ) = widget;
    final isAudio = SongUtils.isAudio(file);
    final icon =
        isAudio
            ? Icons.graphic_eq
            : (SongUtils.isPdf(file) ? Icons.description_outlined : Icons.insert_drive_file_outlined);

    final name =
        renaming
            ? CallbackShortcuts(
              bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => onRenameDone(false)},
              child: TextField(
                controller: renameController,
                focusNode: renameFocus,
                autofocus: true,
                style: TextStyle(fontSize: 15, color: p.text),
                decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                onSubmitted: (_) => onRenameDone(true),
                onTapOutside: (_) => onRenameDone(true),
              ),
            )
            // The row's label already names the file.
            : ExcludeSemantics(
              child: Text(
                file.fileName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: p.text),
              ),
            );

    final rowRadius = BorderRadius.vertical(bottom: isLast ? Radius.circular(p.cardRadius) : Radius.zero);

    return Semantics(
      container: true,
      selected: selected,
      focused: focused ? true : null,
      label: renaming ? null : _rowLabel(context, file, groups),
      // Focus ring of the keyboard row as on the fields (primary, 2 px),
      // drawn over the background so it shows on selected rows too.
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        // Rectangular like the rows; only the last row follows the card at the
        // bottom. The fill below is clipped the same way.
        decoration: BoxDecoration(
          border: focused ? Border.all(color: p.primary, width: 2) : null,
          borderRadius: rowRadius,
        ),
        child: ClipRRect(
        borderRadius: rowRadius,
        child: Material(
        color: selected ? p.soft : (cursor ? p.track.withValues(alpha: 0.5) : Colors.transparent),
        child: MouseRegion(
          onEnter: (_) => setState(() => _hover = true),
          onExit: (_) => setState(() => _hover = false),
          child: InkWell(
          // Not a Tab stop of its own: Tab reaches the table, ↑ ↓ move the row.
          canRequestFocus: false,
          onTap: onTap,
          onLongPress: renaming ? null : () => onToggle(!selected),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              children: [
                SizedBox(
                  width: selecting ? _checkWidth : _checkGap,
                  child:
                      !selecting
                          ? null
                          : Checkbox(
                            value: selected,
                            activeColor: p.primary,
                            semanticLabel: file.fileName,
                            onChanged: onToggle,
                          ),
                ),
                SizedBox(
                  width: 36,
                  child:
                      !selecting && _hover && !renaming
                          ? Checkbox(
                            key: ValueKey('rd-file-check-${file.url}'),
                            value: false,
                            activeColor: p.primary,
                            semanticLabel: file.fileName,
                            onChanged: onToggle,
                          )
                          : RdOpenDot(copy: openCopy, child: Icon(icon, size: 22, color: p.text2)),
                ),
                Expanded(child: name),
                const SizedBox(width: 8),
                SizedBox(
                  width: compact ? _partWidthCompact : _partWidth,
                  child: _CategoryButton(file: file, groups: groups, instruments: instruments, onSelected: onCategory),
                ),
                if (!compact)
                  SizedBox(
                    width: _typeWidth,
                    child: ExcludeSemantics(child: Text(rdFileKind(file), style: RdType.meta(p, size: 13))),
                  ),
                SizedBox(
                  width: _menuWidth,
                  child: PopupMenuButton<_RowAction>(
                    tooltip: l10n.redesignFilesActions(file.fileName),
                    icon: Icon(Icons.more_horiz, color: p.text2),
                    onSelected: (action) => onAction(action, context),
                    itemBuilder:
                        (_) => [
                          if (rdOpensInSibelius(file)) ...[
                            openCopy != null
                                ? _menuItem(_RowAction.sibelius, Icons.north_east, l10n.redesignFilesContinueSibelius)
                                : _menuItem(_RowAction.sibelius, Icons.edit_note, l10n.redesignFilesSibeliusEdit),
                            if (offerPlugin)
                              _menuItem(
                                _RowAction.sibeliusPlugin,
                                Icons.extension_outlined,
                                l10n.redesignFilesSibeliusPlugin,
                              ),
                          ],
                          if (rdEditsInWord(file))
                            openCopy != null
                                ? _menuItem(_RowAction.word, Icons.north_east, l10n.redesignFilesContinueWord)
                                : _menuItem(_RowAction.word, Icons.edit_note, l10n.redesignFilesWordEdit),
                          if (openCopy != null) ...[
                            _menuItem(_RowAction.reveal, Icons.folder_open_outlined, l10n.redesignFilesContinueReveal),
                            _menuItem(_RowAction.finish, Icons.task_alt, l10n.redesignFilesContinueFinish),
                          ],
                          _menuItem(_RowAction.share, Icons.ios_share, l10n.redesignWorkShare),
                          _menuItem(_RowAction.download, Icons.download_outlined, l10n.redesignFilesDownload),
                          if (!rdIsAudioFile(file))
                            _menuItem(_RowAction.replace, Icons.upload_file_outlined, l10n.redesignFilesReplace),
                          if (rdCanRename(file))
                            _menuItem(_RowAction.rename, Icons.drive_file_rename_outline, l10n.redesignFilesRename),
                          _menuItem(_RowAction.delete, Icons.delete_outline, l10n.redesignFilesDelete, color: p.absent),
                        ],
                  ),
                ),
              ],
            ),
          ),
        ),
        ),
        ),
        ),
      ),
    );
  }
}

/// "Stimme" cell: the current part; a click opens the parts to move to.
class _CategoryButton extends StatelessWidget {
  const _CategoryButton({
    required this.file,
    required this.groups,
    required this.instruments,
    required this.onSelected,
  });

  final SongFile file;
  final List<Group> groups;
  final List<Group> instruments;
  final ValueChanged<_Category?> onSelected;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final options = <(_Category, String)>[
      for (final g in instruments)
        if (g.id != null) ((id: g.id, note: null), g.name),
      ((id: 1, note: null), l10n.songsRecording),
      ((id: 2, note: null), l10n.songsLyrics),
      ((id: null, note: 'Partitur'), 'Partitur'),
      ((id: null, note: 'Klavierauszug'), 'Klavierauszug'),
      ((id: null, note: 'Sibelius'), 'Sibelius'),
      ((id: null, note: 'MIDI'), 'MIDI'),
    ];
    final partCount = instruments.where((g) => g.id != null).length;
    return PopupMenuButton<int>(
      tooltip: l10n.songsChangeCategory,
      position: PopupMenuPosition.under,
      onSelected: (i) => onSelected(i == -2 ? _newGroupCategory : (i < 0 ? null : options[i].$1)),
      itemBuilder:
          (_) => [
            for (var i = 0; i < options.length; i++) ...[
              // "Neues Instrument anlegen …" closes the parts.
              if (i == partCount) ...[
                PopupMenuItem(
                  value: -2,
                  child: Row(
                    children: [
                      Icon(Icons.add, size: 20, color: p.link),
                      const SizedBox(width: 12),
                      Flexible(child: Text(rdNewPartGroupLabel(context), style: TextStyle(color: p.link))),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
              ],
              CheckedPopupMenuItem(
                value: i,
                checked:
                    options[i].$1.id == file.instrumentId &&
                    (options[i].$1.id != null || options[i].$1.note == file.note),
                child: Text(options[i].$2),
              ),
            ],
            const PopupMenuDivider(),
            PopupMenuItem(value: -1, child: Text(l10n.redesignFilesOtherCategory)),
          ],
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Flexible(
              child: Text(
                SongUtils.fileLabel(file, groups),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 14, color: p.link, fontWeight: FontWeight.w500),
              ),
            ),
            Icon(Icons.arrow_drop_down, color: p.link),
          ],
        ),
      ),
    );
  }
}

/// The upload queue: "Hochladen: 3 von 7", a bar and one row per file.
class RdUploadQueue extends StatelessWidget {
  const RdUploadQueue({
    super.key,
    required this.state,
    required this.groups,
    required this.onRetry,
    required this.onDismiss,
  });

  final RdWorkFilesState state;
  final List<Group> groups;
  final ValueChanged<int> onRetry;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final finished = state.doneCount + state.failedCount;
    return RdCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    state.busy
                        ? l10n.redesignFilesQueueTitle(finished, state.total)
                        : l10n.redesignFilesQueueDone(state.doneCount),
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: p.text),
                  ),
                ),
              ),
              if (!state.busy) RdTextLink(label: l10n.redesignFilesDismiss, onTap: onDismiss),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              minHeight: 4,
              value: state.total == 0 ? 0 : finished / state.total,
              color: state.failedCount > 0 ? p.late : p.primary,
              backgroundColor: p.track,
            ),
          ),
          const SizedBox(height: 4),
          for (final u in state.uploads)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: LayoutBuilder(
                builder: (context, c) {
                  final part = SongUtils.fileLabel(
                    SongFile(fileName: u.file.name, fileType: '', url: '', instrumentId: u.instrumentId, note: u.note),
                    groups,
                  );
                  // Phones: the part goes under the name, the status gets
                  // only the room it needs.
                  final compact = c.maxWidth < 520;
                  final name = Text(
                    u.file.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14, color: p.text),
                  );
                  return Row(
                    children: [
                      SizedBox(width: 28, child: _statusIcon(p, u.status)),
                      Expanded(
                        child:
                            compact
                                ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    name,
                                    Text(
                                      part,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: RdType.meta(p, size: 13),
                                    ),
                                  ],
                                )
                                : name,
                      ),
                      const SizedBox(width: 8),
                      if (!compact)
                        SizedBox(
                          width: 160,
                          child: Text(
                            part,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: RdType.meta(p, size: 13),
                          ),
                        ),
                      SizedBox(
                        width: compact ? null : 150,
                        child:
                            u.status == RdUploadStatus.failed
                                ? Align(
                                  alignment: Alignment.centerRight,
                                  child: Tooltip(
                                    message: u.error ?? '',
                                    child: RdTextLink(label: l10n.redesignCommonRetry, onTap: () => onRetry(u.id)),
                                  ),
                                )
                                : Text(
                                  switch (u.status) {
                                    RdUploadStatus.waiting => l10n.redesignFilesWaiting,
                                    RdUploadStatus.uploading => l10n.redesignFilesUploading,
                                    _ => l10n.redesignFilesDone,
                                  },
                                  textAlign: TextAlign.end,
                                  style: RdType.meta(p, size: 13),
                                ),
                      ),
                      const SizedBox(width: 6),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _statusIcon(RdPalette p, RdUploadStatus status) => switch (status) {
    RdUploadStatus.waiting => Icon(Icons.schedule, size: 18, color: p.text2),
    // Same 18px box as the icons, the ring inset like their glyphs, so
    // it sits centred in the column exactly where the check and clock do.
    RdUploadStatus.uploading => Center(
      child: SizedBox(
        width: 18,
        height: 18,
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: CircularProgressIndicator(strokeWidth: 2, color: p.primary),
        ),
      ),
    ),
    RdUploadStatus.done => Icon(Icons.check_circle, size: 18, color: p.present),
    RdUploadStatus.failed => Icon(Icons.error_outline, size: 18, color: p.absent),
  };
}
