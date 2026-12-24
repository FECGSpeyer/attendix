import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/providers/group_providers.dart';
import '../../../../../core/providers/song_providers.dart';
import '../../../../../core/services/audio_player/audio_player_service.dart';
import '../../../../../core/services/part_vision_service.dart';
import '../../../../../core/services/song_file_service.dart';
import '../../../../../core/services/zip_service.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/design_theme.dart';
import '../../../../../core/utils/error_message.dart';
import '../../../../../core/utils/choir_file_utils.dart' show kChoirAllNote;
import '../../../../../core/utils/instrument_matcher.dart';
import '../../../../../core/utils/toast_helper.dart';
import '../../../../../data/models/instrument/instrument.dart';
import '../../../../../data/models/song/song.dart';
import '../../../../../l10n/l10n.dart';
import '../../../../../shared/widgets/adaptive/app_dialog.dart';
import '../../../../../shared/widgets/adaptive/app_select.dart';
import '../../utils/song_utils.dart';
import '../file_drop/file_drop_target.dart';
import '../../../data/file_category_guess.dart' show learnableTerm;
import '../song_file_opener.dart';
import '../../../data/import/import_ai.dart' show rdImportAiProvider;
import '../../../data/import/import_logic.dart' show RdImportCategory, RdImportPlan, RdImportQuestion;
import '../../../../../core/logic/words.dart';
import '../../../data/work_files_controller.dart';
import '../../../data/work_files_logic.dart';
import '../../../data/work_upload_logic.dart';
import '../../../data/works_logic.dart';
import '../../../data/sibelius/sibelius_logic.dart' show RdSibeliusCheckout, rdIsSibeliusFile;
import '../../../data/sibelius/sibelius_sync.dart';
import '../../../../../shared/widgets/components/actions.dart';
import '../import/import_widgets.dart' show rdImportCategoryLabel, rdImportCategoryOptions;
import 'file_category_sheet.dart';
import 'new_part_group.dart';
import 'continue_editing_card.dart' show RdOpenDot;
import 'sibelius_actions.dart';
import 'work_file_actions.dart' show rdDownloadWorkFiles, rdReplaceWorkFile, rdIsAudioFile, rdFileGroupLabel;
import '../../../../../shared/widgets/components/components.dart';

/// File workspace of a Werk (shown on wide screens to people who may edit
/// it): the files as a table with part, type and actions, multi-select with
/// ZIP download, the upload queue and keys. Files dropped anywhere on the
/// Werk (see [RdWorkDropArea]) or picked with "Hochladen" go through
/// [rdAddWorkFiles].

part 'work_files_upload.dart';
part 'work_files_table.dart';
part 'work_files_dialogs.dart';
part 'work_files_actions.dart';

/// Longest the upload waits for page-1 reading of a whole drop.
const Duration rdVisionBudget = Duration(minutes: 1);

/// Width from which the Werk page shows the workspace.
const double rdWorkFilesMinWidth = 560;

/// Files of [data] that are not deleted a moment ago.
List<SongFile> rdVisibleFiles(SongDetailData data, Set<String> hidden) =>
    (data.song.files ?? const <SongFile>[]).where((f) => !hidden.contains(f.url)).toList();


/// The whole Werk page as drop target: while files are dragged over it, a
/// frame with "Loslassen, um sie zu „…“ hochzuladen" covers it.
class RdWorkDropArea extends ConsumerWidget {
  const RdWorkDropArea({super.key, required this.data, required this.child});

  final SongDetailData data;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FileDropTarget(
      onFiles: (files) => rdAddWorkFiles(context, ref, data, files),
      builder: (context, hovering) {
        final p = context.rd;
        return Stack(
          children: [
            child,
            if (hovering)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    margin: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: p.soft.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(p.cardRadius),
                      border: Border.all(color: p.primary, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.cloud_upload_outlined, size: 48, color: p.primary),
                        const SizedBox(height: 12),
                        Text(
                          context.l10n.redesignFilesDropOverlay(data.song.name),
                          textAlign: TextAlign.center,
                          style: RdType.section(p).copyWith(color: p.softText),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// A part / category of the "Stimme" menu.
typedef _Category = ({int? id, String? note});

/// Picked "Neues Instrument anlegen …" in a part menu.
const _Category _newGroupCategory = (id: null, note: '\u0000newGroup');

class RdWorkFiles extends ConsumerStatefulWidget {
  const RdWorkFiles({super.key, required this.data, required this.groups});

  final SongDetailData data;

  /// All groups (labels of the files).
  final List<Group> groups;

  @override
  ConsumerState<RdWorkFiles> createState() => _RdWorkFilesState();
}

class _RdWorkFilesState extends ConsumerState<RdWorkFiles> {
  final _focus = FocusNode(debugLabel: 'rd-work-files');
  final _rename = TextEditingController();
  final _renameFocus = FocusNode(debugLabel: 'rd-work-files-rename');

  /// Selected files (by URL).
  Set<String> _selected = {};

  /// Selection mode (the checkbox that shows on hovering a row, a long
  /// press, ⌘/Strg- or Umschalt-click): a click toggles a row instead of
  /// opening it. Without it a click opens the file.
  bool _selecting = false;

  /// Keyboard row (by URL) and start of a Umschalt range.
  String? _cursor;
  String? _anchor;

  /// The keyboard row is marked only once the keyboard is used (↑ ↓, or a
  /// first Enter / Entf / F2); a click moves it without a mark, so a file
  /// opened with the mouse does not stay grey once its PDF closes again.
  bool _cursorShown = false;

  /// The table itself has the keyboard focus (not a button in it): only
  /// then the keyboard row gets its focus ring and Enter, Entf, F2 act on it.
  bool _tableFocused = false;

  /// File being renamed (by URL).
  String? _renaming;
  bool _busy = false;

  /// Parts exported from Sibelius are being offered.
  bool _takingParts = false;

  int get _songId => widget.data.song.id!;

  void _update(VoidCallback fn) => setState(fn);

  /// A Tab key-down is being handled right now: the focus it moves comes in
  /// the same turn of the event loop. Read from the key event, not from the
  /// pressed keys (on the web the browser may keep Tab's key-up).
  bool _tabPending = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onTableFocus);
    HardwareKeyboard.instance.addHandler(_watchTab);
  }

  bool _watchTab(KeyEvent event) {
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.tab) {
      _tabPending = true;
      // After the focus change (a microtask), before any later click.
      Timer.run(() => _tabPending = false);
    }
    return false;
  }

  /// Tab into the table marks the keyboard row (the first row when there is
  /// none yet), so Tab and then Enter open the row everybody sees. A click
  /// or a dialog closing focuses the table without a mark (see
  /// [_cursorShown]).
  void _onTableFocus() {
    final focused = _focus.hasPrimaryFocus;
    final byTab = focused && _tabPending;
    if (focused == _tableFocused && !byTab) return;
    _update(() {
      _tableFocused = focused;
      if (!byTab) return;
      final files = _current;
      if (files.isEmpty) return;
      if (!files.any((f) => f.url == _cursor)) _cursor = files.first.url;
      _anchor ??= _cursor;
      _cursorShown = true;
    });
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_watchTab);
    _focus.removeListener(_onTableFocus);
    _focus.dispose();
    _rename.dispose();
    _renameFocus.dispose();
    super.dispose();
  }

  /// PDFs first, then audio, then the rest (as on the phone), each in the
  /// usual category order; keyboard and range selection follow this order.
  List<SongFile> _files(Set<String> hidden) =>
      rdFilesInGroupOrder(SongUtils.sortedFiles(rdVisibleFiles(widget.data, hidden), widget.groups));

  List<SongFile> get _current => _files(ref.read(rdWorkFilesProvider(_songId)).hidden);

  /// The files an action is about: the selection, else the keyboard row
  /// (only while it is marked).
  List<SongFile> _targets() {
    final files = _current;
    final selected = files.where((f) => _selected.contains(f.url)).toList();
    if (selected.isNotEmpty || !_cursorShown) return selected;
    return files.where((f) => f.url == _cursor).toList();
  }

  // ------------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final state = ref.watch(rdWorkFilesProvider(_songId));
    final files = _files(state.hidden);
    var open = const <RdSibeliusCheckout>[];
    var pluginInstalled = true;
    if (rdSibeliusSupported) {
      if (rdSibeliusPluginSupported && files.any(rdIsSibeliusFile)) {
        pluginInstalled = ref.watch(rdSibeliusPluginInstalledProvider).valueOrNull ?? true;
      }
      final tenantId = rdSongTenantId(ref);
      open = [
        if (tenantId != null)
          for (final c in ref.watch(rdSibeliusSyncProvider.select((s) => s.open)))
            if (c.tenantId == tenantId && c.songId == _songId) c,
      ];
      final parts = tenantId == null
          ? null
          : ref.watch(rdSibeliusSyncProvider.select((s) => s.partsFor(tenantId, _songId)));
      if (parts != null && !_takingParts) {
        _takingParts = true;
        WidgetsBinding.instance.addPostFrameCallback((_) => _takeSibeliusParts(parts.folder));
      }
    }
    final urls = {for (final f in files) f.url};
    // Rows that disappeared (deleted elsewhere) leave the selection.
    final selected = _selected.where(urls.contains).toSet();
    final allSelected = files.isNotEmpty && selected.length == files.length;
    // Checkboxes show only while selecting (also when keys or ⌘-clicks
    // picked rows), so a plain click reads as "open".
    final selecting = _selecting || selected.isNotEmpty;
    final toolbar = Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              !selecting
                  ? '${l10n.redesignFilesTitle} · ${files.length}'
                  : (selected.isEmpty ? l10n.redesignFilesSelectHint : l10n.redesignFilesSelected(selected.length)),
              style: RdType.section(p),
            ),
          ),
        ),
        if (selecting) ...[
          _ToolButton(
            icon: Icons.download_outlined,
            label: selected.length > 1 ? l10n.redesignFilesDownloadZip : l10n.redesignFilesDownload,
            onPressed:
                _busy || selected.isEmpty
                    ? null
                    : () => _download(files.where((f) => selected.contains(f.url)).toList()),
          ),
          _ToolButton(
            icon: Icons.delete_outline,
            label: l10n.redesignFilesDelete,
            color: p.absent,
            onPressed: selected.isEmpty ? null : () => _delete(files.where((f) => selected.contains(f.url)).toList()),
          ),
          IconButton(
            tooltip: l10n.redesignCommonCancel,
            icon: Icon(Icons.close, color: p.text2),
            onPressed: _stopSelecting,
          ),
        ] else ...[
          RdPrimaryButton(
            label: l10n.redesignFilesUpload,
            icon: Icons.upload_outlined,
            height: 40,
            onPressed: _pickAndUpload,
          ),
        ],
      ],
    );

    // The keys work wherever the focus is in the workspace (toolbar, a row's
    // menu); Enter, Entf and F2 on the keyboard row only while the table
    // itself is focused. Tab reaches the table (its rows are no Tab stops),
    // ↑ ↓ move the keyboard row inside it.
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          toolbar,
          const SizedBox(height: 10),
          // Collapses smoothly once everything is uploaded (see rdUploadQueueHideDelay).
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child:
                state.uploads.isEmpty
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: RdUploadQueue(
                        state: state,
                        groups: widget.groups,
                        onRetry: (id) => ref.read(rdWorkFilesProvider(_songId).notifier).retry(id),
                        onDismiss: () => ref.read(rdWorkFilesProvider(_songId).notifier).dismissFinished(),
                      ),
                    ),
          ),
          if (_busy) ...[
            LinearProgressIndicator(minHeight: 2, color: p.primary, backgroundColor: p.track),
            const SizedBox(height: 8),
          ],
          Focus(
            focusNode: _focus,
            // Screen readers follow the keyboard row (its own focused flag).
            includeSemantics: false,
            // Empty: the frame itself is the Tab stop.
            skipTraversal: files.isEmpty,
            child:
                files.isEmpty
                    ? _DropHint(onTap: _pickAndUpload)
                    : RdCard(
                      padding: EdgeInsets.zero,
                      child: LayoutBuilder(
                        builder: (context, c) {
                          // Narrow pages: smaller part column, no type column.
                          final compact = c.maxWidth < 680;
                          final mixedKinds = rdGroupFiles(files).length > 1;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _HeaderRow(
                                compact: compact,
                                selecting: selecting,
                                allSelected: allSelected,
                                someSelected: selected.isNotEmpty,
                                onSelectAll: (v) => _selectAll(files, v ?? false),
                              ),
                              for (final (i, file) in files.indexed) ...[
                                // A label row where the next kind starts
                                // (PDF, Audio, Weitere), once there are two.
                                if (mixedKinds && (i == 0 || rdFileGroup(files[i - 1]) != rdFileGroup(file))) ...[
                                  Divider(height: 1, thickness: 0.5, color: p.line),
                                  _GroupLabelRow(group: rdFileGroup(file), count: files.where((f) => rdFileGroup(f) == rdFileGroup(file)).length),
                                ],
                                Divider(height: 1, thickness: 0.5, color: p.line),
                                _FileRow(
                                  key: ValueKey('rd-file-${file.url}'),
                                  isLast: file == files.last,
                                  compact: compact,
                                  selecting: selecting,
                                  file: file,
                                  groups: widget.groups,
                                  instruments: widget.data.partGroups,
                                  openCopy: open.where((c) => c.matches(c.tenantId, _songId, file)).firstOrNull,
                                  offerPlugin: !pluginInstalled,
                                  selected: selected.contains(file.url),
                                  cursor: _cursorShown && _cursor == file.url,
                                  focused: _tableFocused && _cursorShown && _cursor == file.url,
                                  renaming: _renaming == file.url,
                                  renameController: _rename,
                                  renameFocus: _renameFocus,
                                  onTap: () => _tapRow(file),
                                  onToggle: (v) => _toggle(file, v),
                                  onCategory: (c) => _setCategory(file, c),
                                  onRenameDone: (save) => _endRename(save: save),
                                  onAction: (action, row) {
                                    switch (action) {
                                      case _RowAction.share:
                                        rdShareSongFile(
                                          row,
                                          ref,
                                          file,
                                          subject:
                                              '${widget.data.song.name} · ${SongUtils.fileLabel(file, widget.groups)}',
                                          copiedMessage: l10n.songsLinkCopied,
                                        );
                                      case _RowAction.download:
                                        _download([file]);
                                      case _RowAction.rename:
                                        _startRename(file);
                                      case _RowAction.delete:
                                        _delete([file]);
                                      case _RowAction.sibelius:
                                        rdEditInSibelius(context, ref, widget.data, file);
                                      case _RowAction.sibeliusPlugin:
                                        rdInstallSibeliusPlugin(context, ref);
                                      case _RowAction.word:
                                        rdEditInWord(context, ref, widget.data, file);
                                      case _RowAction.reveal:
                                        final copy =
                                            open.where((c) => c.matches(c.tenantId, _songId, file)).firstOrNull;
                                        if (copy != null) rdRevealOpenCopy(context, copy);
                                      case _RowAction.finish:
                                        final copy =
                                            open.where((c) => c.matches(c.tenantId, _songId, file)).firstOrNull;
                                        if (copy != null) rdFinishEditing(context, ref, copy);
                                      case _RowAction.replace:
                                        rdReplaceWorkFile(context, ref, _songId, file);
                                    }
                                  },
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                    ),
          ),
          if (files.isNotEmpty && isFileDropSupported) ...[
            const SizedBox(height: 8),
            Text(l10n.redesignFilesDropHint, style: RdType.meta(p, size: 13)),
          ],
        ],
      ),
    );
  }
}
