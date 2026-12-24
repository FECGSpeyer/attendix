import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/providers/group_providers.dart';
import '../../../../core/providers/organisation_providers.dart';
import '../../../../core/providers/player_providers.dart';
import '../../../../core/providers/self_service_providers.dart';
import '../../../../core/providers/song_providers.dart';
import '../../../../core/providers/tenant_providers.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/services/audio_player/audio_player_service.dart';
import '../../../../core/services/song_file_service.dart';
import '../../../../core/services/tracking/tracking_event.dart';
import '../../../../core/services/tracking/tracking_service.dart';
import '../../../../core/theme/design_theme.dart';
import '../../../../core/utils/plan_beamer.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../data/models/instrument/instrument.dart';
import '../../../../data/models/song/song.dart';
import '../../../../data/models/song/song_additional_field.dart';
import '../../../../data/models/tenant/tenant.dart';
import '../../../../l10n/l10n.dart';
import '../utils/song_utils.dart';
import '../widgets/file_drop/file_drop_target.dart' show isFileDropSupported;
import '../../data/providers/shared_library.dart';
import '../../data/providers/work_files_collapsed.dart';
import '../../data/collections_logic.dart';
import '../../../../core/logic/words.dart';
import '../../data/work_files_controller.dart';
import '../../data/work_files_logic.dart';
import '../../data/works_logic.dart';
import '../../../attendance/presentation/widgets/event/record_widgets.dart' show RdUndoBar;
import '../../../../shared/widgets/components/split_view.dart';
import '../../../../shared/widgets/audio_player/audio_player_widget.dart';
import '../../../../shared/widgets/components/components.dart';
import '../../../today/presentation/widgets/today_common.dart' show RdInfoCard;
import '../../../practice/data/metronome_engine.dart' show MetronomeBeat, MetronomeMeter, clampBpm;
import '../../../practice/data/practice_settings.dart' show practiceSettingsProvider;
import '../../../practice/presentation/widgets/metronome_labels.dart' show metronomeTempoLabel;
import '../../../practice/presentation/widgets/song_metronome_row.dart';
import '../../../../core/services/song_file_removed.dart';
import '../../data/removed_files.dart';
import '../widgets/work/work_file_actions.dart';
import '../widgets/work/work_files.dart';
import '../widgets/work/continue_editing_card.dart';
import '../widgets/work/sibelius_actions.dart' show RdSibeliusPluginHintRow, rdWatchOpenCopy;
import '../../data/sibelius/sibelius_logic.dart' show RdSibeliusCheckout, rdIsWordFile;
import '../../../../core/providers/debug_providers.dart' show effectiveRoleProvider;
import '../widgets/works/collections_ui.dart';
import '../widgets/history/played_works_sheet.dart';

part 'work_page_actions.dart';
part 'work_page_cards.dart';
part 'work_page_public.dart';

/// REDESIGN: a work, one page for everybody (canvas "Werke neu gedacht",
/// boards 4 and 12). On top the part to open ("Deine Stimme", for the
/// conductor the score) and the recording with 0,8× to practise along.
/// Below "Noten & Dateien": a tap opens a file right away, "•••" next to it
/// shares, downloads, prints or sends it; people who may edit the Werk also
/// add files here (on the phone too), change the part, rename and delete
/// (with "Rückgängig"), and see which parts are still missing. "Über das
/// Werk" holds the quiet details, rare actions sit in the "•••" at the top.
/// On wide screens editors get the file workspace ([RdWorkFiles]) instead
/// of the list. "Bearbeiten" (fields) still opens the existing page.
class RdWorkPage extends ConsumerWidget {
  const RdWorkPage({super.key, required this.songId});

  final int songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The real width of this page (window minus side bar and split list).
    // The metronome of this Werk stops when the page closes.
    return SongMetronomeScope(
      songId: songId,
      child: LayoutBuilder(builder: (context, constraints) => _content(context, ref, constraints.maxWidth)),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref, double width) {
    final p = context.rd;
    final l10n = context.l10n;
    final params = (songId: songId, sharingId: null);
    final async = ref.watch(songDetailDataProvider(params));
    final data = async.valueOrNull;

    final back =
        RdSplitScope.of(context)?.isDetail ?? false
            ? const SizedBox(height: 44)
            : RdBackLink(
              label: l10n.redesignTabWorks,
              onTap: () => context.canPop() ? context.pop() : context.go(RedesignRoutes.works),
            );

    if (data == null) {
      return RdPage(
        children: [
          Row(children: [Expanded(child: back)]),
          const SizedBox(height: 8),
          async.isLoading
              ? RdInfoCard(text: l10n.redesignTodayLoading, loading: true)
              : RdInfoCard(
                text: async.hasError ? l10n.redesignTodayLoadFailed : l10n.redesignWorkNotFound,
                icon: Icons.music_off_outlined,
                // Retry only helps after an error, not when it is gone.
                action: async.hasError
                    ? RdOutlineButton(
                      label: l10n.redesignCommonRetry,
                      onPressed: () => ref.invalidate(songDetailDataProvider(params)),
                    )
                    : null,
              ),
        ],
      );
    }

    final canEdit = _canEdit(ref, data);
    final filesState = canEdit ? ref.watch(rdWorkFilesProvider(songId)) : null;
    // "Dateien wiederherstellen" in the "•••": only for those who edit files.
    final removed =
        canEdit ? ref.watch(rdRemovedFilesProvider(songId)).valueOrNull ?? const <RemovedSongFile>[] : const <RemovedSongFile>[];
    final groups = ref.watch(groupsProvider).valueOrNull ?? data.partGroups;

    // Last played / planned come from the list (enriched with the history).
    final listed = ref.watch(songsProvider).valueOrNull?.where((s) => s.id == songId).firstOrNull;
    final files = _visibleFiles(ref, data, groups);
    final song = data.song.copyWith(
      files: files,
      lastSung: listed?.lastSung,
      nextPlanned: listed?.nextPlanned,
      conductor: listed?.conductor,
      collectionId: listed?.collectionId ?? data.song.collectionId,
    );
    // Sammlungen (null while the database has none, or on the public page).
    final collections = data.isPublic ? null : ref.watch(songCollectionsProvider).valueOrNull;
    final collection = rdCollectionById(collections ?? const [], song.collectionId);
    // A Werk of a Sammlung hidden from the viewer (e.g. "Nur Leitung"),
    // opened from a link or the overview: not shown, like in the list.
    // While the visibility is unknown (Sammlungen loading or failed) a
    // member does not see it either.
    if (!data.isPublic && song.collectionId != null && !ref.watch(effectiveRoleProvider).isConductor) {
      final visible = ref.watch(rdVisibleCollectionsProvider);
      if (visible == null || !visible.any((c) => c.id == song.collectionId)) {
        final loading = visible == null && ref.watch(songCollectionsProvider).isLoading;
        return RdPage(
          children: [
            Row(children: [Expanded(child: back)]),
            const SizedBox(height: 8),
            loading
                ? RdInfoCard(text: l10n.redesignTodayLoading, loading: true)
                : RdInfoCard(text: l10n.redesignWorkNotFound, icon: Icons.music_off_outlined),
          ],
        );
      }
    }
    final groupId = ref.watch(currentSelfServicePlayerProvider).valueOrNull?.instrument;
    final ownGroup = groups.where((g) => g.id == groupId).firstOrNull;
    final lead = rdWorkLead(song, groupId, isMainGroup: ownGroup?.maingroup ?? false, choir: data.isChoir);
    final part = rdMemberPartFiles(song, groupId, choir: data.isChoir);
    final recording = rdRecording(song);
    final score = rdScore(song);
    // Choirs: the practice recording of the voice ("Sopran.mp3").
    final practice = lead == RdWorkLead.part ? part.where(rdIsAudioFile).firstOrNull : null;
    final workspace = canEdit && width >= rdWorkFilesMinWidth;
    // Several files picked after a long press (phone list); files deleted
    // elsewhere drop out.
    final selection = workspace ? null : ref.watch(rdWorkFileSelectionProvider(songId));
    final picked = [
      for (final f in files)
        if (selection?.contains(f.url) ?? false) f,
    ];
    final missing =
        canEdit && data.isOrchestra
            ? rdWorkMissingGroups(song, groups, ref.watch(missingGroupsPlayerCountsProvider))
            : const <Group>[];
    final copyTargets =
        data.isPublic
            ? const <Tenant>[]
            : rdCopyTargets(
              ref.watch(linkedTenantsProvider).valueOrNull ?? const [],
              ref.watch(userTenantsProvider).valueOrNull ?? const [],
              ref.watch(currentTenantIdProvider),
            );
    final meta = [
      if (collection != null) collection.name,
      if (song.fullNumber.isNotEmpty) l10n.redesignWorkNumber(song.fullNumber),
      ...rdCategoryNames(song, data.categories),
    ].join(' · ');
    final banner = rdCollectionBanner(l10n, collection, groups);
    final songs = ref.watch(songsProvider).valueOrNull;
    final intoRepertoire =
        collection != null && songs != null ? rdMoveNumbering(song, null, collections!, songs) : null;

    void more(BuildContext button, SongFile file) => rdShowWorkFileActions(button, ref, data, file, groups);
    // Cards above the file list: no "Stimme ändern" (only in Noten & Dateien).
    void cardMore(BuildContext button, SongFile file) =>
        rdShowWorkFileActions(button, ref, data, file, groups, withPart: false);
    // The recordings as rows under the card on top; the player itself is the
    // bar at the bottom of the app (one player only).
    final recordingRows = [
      if (practice != null && practice.url != part.first.url)
        _RecordingRow(
          song: song,
          file: practice,
          title: l10n.redesignWorkPractice(ownGroup?.name ?? SongUtils.fileLabel(practice, groups)),
          onMore: (button) => cardMore(button, practice),
        ),
      if (recording != null)
        _RecordingRow(song: song, file: recording, onMore: (button) => cardMore(button, recording)),
      // Werk tempo: start the metronome right here (Mehr › Metronom keeps
      // its own setting).
      if (!data.isPublic && showSongMetronome(song, ref.watch(practiceSettingsProvider.select((s) => s.mode))))
        SongMetronomeRow(song: song),
    ];
    Future<void> pick() => _pickFiles(context, ref, data);
    // Mac app: a file opened in Sibelius or Word through Attendix opens
    // there again (the same copy), also from the cards on top.
    final editable = canEdit ? data : null;
    String? continueLabel(SongFile? file) {
      if (file == null || editable == null || rdWatchOpenCopy(ref, songId, file) == null) return null;
      return rdIsWordFile(file) ? l10n.redesignFilesContinueWord : l10n.redesignFilesContinueSibelius;
    }

    final header = Row(
      children: [
        Expanded(child: back),
        if (canEdit)
          RdTextLink(label: l10n.redesignWorkEdit, onTap: () => context.push(RedesignRoutes.workEdit(songId))),
        if (rdCanShareWorkLink(data)) ...[
          const SizedBox(width: 4),
          Builder(
            builder:
                (button) => RdCircleButton(
                  key: const Key('rd-work-share-link'),
                  icon: Icons.ios_share,
                  label: l10n.redesignWorkShareLink,
                  onPressed: () {
                    ref.read(trackingServiceProvider).track(TrackingEvent.songShared);
                    rdShareWorkLink(button, data);
                  },
                ),
          ),
        ],
        if (rdWorkMenuHasActions(data, files, copyTargets, removed: removed)) ...[
          const SizedBox(width: 4),
          Builder(
            builder:
                (button) => RdCircleButton(
                  icon: Icons.more_horiz,
                  label: l10n.redesignWorkMore,
                  onPressed:
                      () => rdShowWorkMenu(
                        button,
                        ref,
                        data: data,
                        files: files,
                        groups: groups,
                        copyTargets: copyTargets,
                        removed: removed,
                      ),
                ),
          ),
        ],
      ],
    );

    final page = RdPage(
      maxWidth: workspace ? 1000 : 720,
      // Room for the selection bar.
      padding: EdgeInsets.fromLTRB(20, 12, 20, files.isNotEmpty ? 108 : 32),
      onRefresh: () async {
        ref.invalidate(songDetailDataProvider(params));
        ref.invalidate(songByIdProvider(songId));
      },
      children: [
        header,
        const SizedBox(height: 4),
        if (meta.isNotEmpty) Text(meta, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.text2)),
        const SizedBox(height: 4),
        Semantics(header: true, child: Text(song.name, style: RdType.title(p).copyWith(fontSize: 28))),
        if ((song.composer ?? '').isNotEmpty)
          Padding(padding: const EdgeInsets.only(top: 2), child: Text(song.composer!, style: RdType.meta(p, size: 15))),
        if (banner != null) ...[
          const SizedBox(height: 14),
          RdInfoCard(
            key: const Key('rd-work-collection-banner'),
            text: banner,
            icon: rdCollectionIcon(collection),
            action:
                !canEdit
                    ? null
                    : collection?.visibleTo == SongCollectionVisibility.leads
                    ? RdOutlineButton(
                      key: const Key('rd-work-into-repertoire'),
                      label: l10n.collectionsIntoRepertoire(
                        intoRepertoire == null ? song.fullNumber : '${intoRepertoire.prefix}${intoRepertoire.number}',
                      ),
                      onPressed: () => rdMoveWorkToCollection(context, ref, song, to: -1),
                    )
                    : RdOutlineButton(
                      label: l10n.collectionsMove,
                      onPressed: () => rdMoveWorkToCollection(context, ref, song),
                    ),
          ),
        ],
        const SizedBox(height: 14),
        ...switch (lead) {
          RdWorkLead.part => [
            _PartCard(
              eyebrow: l10n.redesignWorkYourPart,
              // A choir without an own file gets "Chor (alle)".
              title:
                  part.first.instrumentId == groupId
                      ? ownGroup?.name ?? SongUtils.fileLabel(part.first, groups)
                      : SongUtils.fileLabel(part.first, groups, isChoir: data.isChoir),
              detail: [
                rdFileKind(part.first),
                if (part.length > 1) l10n.redesignWorkFileCount(part.length),
              ].join(' · '),
              onOpen: () => rdOpenWorkFile(context, ref, song, part.first, editable: editable),
              continueLabel: continueLabel(part.first),
              recordings: recordingRows,
            ),
            const SizedBox(height: 12),
          ],
          RdWorkLead.score => [
            _PartCard(
              eyebrow: l10n.redesignWorkForConductors,
              title: l10n.redesignWorkScore,
              detail: rdFileKind(score!),
              onOpen: () => rdOpenWorkFile(context, ref, song, score, editable: editable),
              continueLabel: continueLabel(score),
              recordings: recordingRows,
            ),
            const SizedBox(height: 12),
          ],
          RdWorkLead.allParts => [
            _PartCard(
              eyebrow: l10n.redesignWorkAllParts,
              title: l10n.redesignWorkFileCount(files.where(rdIsGroupPart).length),
              detail: song.name,
              onOpen: () => _showParts(context, ref, song, groups, groupId),
              recordings: recordingRows,
            ),
            const SizedBox(height: 12),
          ],
          RdWorkLead.noPart => [
            RdInfoCard(text: l10n.redesignWorkNoPart, icon: Icons.description_outlined),
            const SizedBox(height: 12),
            if (recordingRows.isNotEmpty) ...[_RecordingsCard(rows: recordingRows), const SizedBox(height: 12)],
          ],
          RdWorkLead.none => [
            if (recordingRows.isNotEmpty) ...[_RecordingsCard(rows: recordingRows), const SizedBox(height: 12)],
          ],
        },
        const SizedBox(height: 12),
        if (editable != null) RdContinueEditingCard(data: editable, files: files),
        if (workspace) ...[
          if (missing.isNotEmpty) ...[
            Align(alignment: Alignment.centerLeft, child: _MissingPill(missing: missing)),
            const SizedBox(height: 12),
          ],
          RdSibeliusPluginHintRow(files: files),
          RdWorkFiles(data: data, groups: groups),
        ] else
          ..._fileSection(
            context,
            ref,
            data,
            song,
            files,
            groups,
            recording,
            groupId,
            missing,
            filesState,
            more,
            pick,
            selection == null ? null : picked,
          ),
        const SizedBox(height: 24),
        RdSectionHeader(l10n.redesignWorkAbout),
        RdGroupedList(
          children: [
            // Where the Werk lives; leads move it from here.
            if (collections != null && collections.isNotEmpty)
              RdListRow(
                key: const Key('rd-work-collection-row'),
                title: l10n.collectionsRow,
                value: collection?.name ?? l10n.collectionsRepertoire,
                showChevron: canEdit,
                onTap: canEdit ? () => rdMoveWorkToCollection(context, ref, song) : null,
              ),
            ..._aboutRows(context, ref, data, song, files, groups),
          ],
        ),
      ],
    );
    final selectionBar =
        picked.isEmpty
            ? null
            : Positioned(
              left: 12,
              right: 12,
              bottom: 12 + MediaQuery.of(context).padding.bottom,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: _WorkFileSelectionBar(
                    key: const Key('rd-work-files-bar'),
                    label: l10n.redesignFilesSelected(picked.length),
                    onClose: () => ref.read(rdWorkFileSelectionProvider(songId).notifier).state = null,
                    primaryIcon: kIsWeb ? Icons.download_outlined : Icons.ios_share,
                    primaryLabel: kIsWeb ? l10n.redesignFilesDownload : l10n.redesignWorkShare,
                    onPrimary: () async {
                      final ok =
                          kIsWeb
                              ? await rdDownloadWorkFiles(context, ref, song, picked)
                              : await rdShareWorkFiles(context, ref, song, picked);
                      if (ok && context.mounted) {
                        ref.read(rdWorkFileSelectionProvider(songId).notifier).state = null;
                      }
                    },
                    deleteTooltip: l10n.redesignFilesDelete,
                    onDelete:
                        canEdit
                            ? () {
                              ref.read(rdWorkFileSelectionProvider(songId).notifier).state = null;
                              ref
                                  .read(rdWorkFilesProvider(songId).notifier)
                                  .delete(
                                    picked,
                                    mainGroupId: data.mainGroupId,
                                    notice:
                                        picked.length == 1
                                            ? l10n.redesignFilesDeletedOne(picked.single.fileName)
                                            : l10n.redesignFilesDeletedMany(picked.length),
                                  );
                            }
                            : null,
                  ),
                ),
              ),
            );
    // Back ends the selection first. Always the same Stack, so the page
    // keeps its scroll position when the bar comes and goes.
    Widget selectable(Widget child) => PopScope(
      canPop: selection == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) ref.read(rdWorkFileSelectionProvider(songId).notifier).state = null;
      },
      child: child,
    );
    if (!canEdit) return selectable(Stack(children: [page, if (selectionBar != null) selectionBar]));

    final controller = ref.read(rdWorkFilesProvider(songId).notifier);
    final notice = filesState?.notice;
    return RdWorkDropArea(
      data: data,
      child: selectable(Stack(
        children: [
          page,
          if (selectionBar != null) selectionBar,
          if (notice != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: SafeArea(
                top: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: RdUndoBar(
                      text: notice,
                      onUndo:
                          controller.canUndoDelete
                              ? () => controller.undoDelete(notice: l10n.redesignFilesRestored)
                              : null,
                    ),
                  ),
                ),
              ),
            ),
        ],
      )),
    );
  }

  /// "Noten & Dateien" on the phone: every file for editors (with "fehlt"
  /// and the upload queue), for members their part, the score and the other
  /// files, the parts of the other groups behind "Alle Stimmen".
  List<Widget> _fileSection(
    BuildContext context,
    WidgetRef ref,
    SongDetailData data,
    Song song,
    List<SongFile> files,
    List<Group> groups,
    SongFile? recording,
    int? groupId,
    List<Group> missing,
    RdWorkFilesState? filesState,
    void Function(BuildContext button, SongFile file) more,
    Future<void> Function() pick,
    List<SongFile>? picked,
  ) {
    final l10n = context.l10n;
    final canEdit = filesState != null;
    final member = canEdit ? null : rdMemberFiles(files, groupId, recording);
    final rows = canEdit ? files : member!.shown;
    final selecting = picked != null;
    final selection = ref.read(rdWorkFileSelectionProvider(songId).notifier);
    // Folded by a tap on the heading (kept for all Werke); never while
    // selecting, so the ticked rows stay in view.
    final foldable = files.isNotEmpty && !selecting;
    final collapsed = foldable && ref.watch(rdWorkFilesCollapsedProvider);
    final fold = ref.read(rdWorkFilesCollapsedProvider.notifier);
    // A long press starts selecting; the last file unticked ends it.
    void toggle(SongFile file) {
      final next = {...?selection.state};
      if (!next.remove(file.url)) next.add(file.url);
      selection.state = next.isEmpty ? null : next;
    }

    Widget fileRow(SongFile f) => _FileRow(
      file: f,
      label: SongUtils.fileLabel(f, groups),
      detail: _fileDetail(context, f, rows, groups, canEdit: canEdit, groupId: groupId),
      checked: selecting ? picked.contains(f) : null,
      onOpen: selecting ? () => toggle(f) : () => rdOpenWorkFile(context, ref, song, f, editable: canEdit ? data : null),
      onLongPress: () => toggle(f),
      onMore: (button) => more(button, f),
      openCopy: canEdit ? rdWatchOpenCopy(ref, songId, f) : null,
    );
    final othersRow =
        member == null || member.others.isEmpty
            ? null
            : IgnorePointer(
              ignoring: selecting,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 120),
                opacity: selecting ? 0.45 : 1,
                child: RdListRow(
                  leading: RdRowIcon(Icons.library_music_outlined, color: context.rd.softText, background: context.rd.soft),
                  title: l10n.redesignWorkAllParts,
                  subtitle: {for (final f in member.others) SongUtils.fileLabel(f, groups)}.join(', '),
                  value: '${member.others.length}',
                  onTap: () => _showParts(context, ref, song, groups, groupId),
                ),
              ),
            );
    // PDF, audio and other files under their own label once there is more
    // than one kind (one audio per voice no longer mixes into the Noten).
    // Each group folds by its label; while selecting all stay open.
    final kinds = rdGroupFiles(rows);
    final foldedGroups = ref.watch(rdWorkFileGroupsCollapsedProvider);
    final groupFold = ref.read(rdWorkFileGroupsCollapsedProvider.notifier);
    bool groupFolded(RdFileGroup g) => !selecting && foldedGroups.contains(g.name);

    return [
      RdSectionHeader(
        files.isEmpty ? l10n.redesignWorkFiles : '${l10n.redesignWorkFiles} · ${files.length}',
        singleLine: true,
        collapsed: foldable ? collapsed : null,
        onToggle: foldable ? fold.toggle : null,
        // Without files the card below is the one way to add them. While
        // selecting the bar below counts; "Fertig" ends it. Keep a fixed 44px
        // slot for all states so entering selection never shifts rows below.
        action:
            selecting
                ? RdTextLink(
                  key: const Key('rd-work-files-select-done'),
                  label: l10n.redesignCommonDone,
                  onTap: () => selection.state = null,
                )
                : canEdit && files.isNotEmpty
                ? _AddLink(
                  label: l10n.redesignWorkAdd,
                  // The new files show in the list: open it again.
                  onTap: () {
                    fold.set(false);
                    groupFold.openAll();
                    pick();
                  },
                )
                : files.isNotEmpty
                ? const SizedBox(height: 44)
                : null,
      ),
      if (filesState != null && filesState.uploads.isNotEmpty) ...[
        RdUploadQueue(
          state: filesState,
          groups: groups,
          onRetry: (id) => ref.read(rdWorkFilesProvider(songId).notifier).retry(id),
          onDismiss: () => ref.read(rdWorkFilesProvider(songId).notifier).dismissFinished(),
        ),
        const SizedBox(height: 12),
      ],
      if (files.isEmpty)
        canEdit
            ? _AddFilesCard(onPick: pick)
            : RdInfoCard(text: l10n.redesignWorkNoFilesYet, icon: Icons.folder_open_outlined)
      else if (!collapsed) ...[
        if (missing.isNotEmpty) ...[
          Align(alignment: Alignment.centerLeft, child: _MissingPill(missing: missing)),
          const SizedBox(height: 10),
        ],
        if (kinds.length < 2)
          RdGroupedList(children: [for (final f in rows) fileRow(f), if (othersRow != null) othersRow])
        else ...[
          for (final (i, kind) in kinds.indexed) ...[
            if (i > 0) const SizedBox(height: 8),
            _FileGroupLabel(
              group: kind.group,
              count: kind.files.length,
              collapsed: groupFolded(kind.group),
              onToggle: selecting ? null : () => groupFold.toggle(kind.group.name),
            ),
            if (!groupFolded(kind.group)) RdGroupedList(children: [for (final f in kind.files) fileRow(f)]),
          ],
          if (othersRow != null) ...[const SizedBox(height: 16), RdGroupedList(children: [othersRow])],
        ],
      ],
    ];
  }

  /// Leads edit the Werk; Werke of another group only as lead there (the
  /// Werke tab says whose they are).
  bool _canEdit(WidgetRef ref, SongDetailData data) =>
      !data.readOnly && !data.isPublic && ref.watch(rdLibraryEditableProvider);

  /// The files of the Werk in list order; files deleted a moment ago are
  /// gone at once (until "Rückgängig").
  List<SongFile> _visibleFiles(WidgetRef ref, SongDetailData data, List<Group> groups) {
    final canEdit = _canEdit(ref, data);
    final hidden = canEdit ? ref.watch(rdWorkFilesProvider(songId)).hidden : const <String>{};
    return SongUtils.sortedFiles([
      for (final f in data.song.files ?? const <SongFile>[])
        if (!hidden.contains(f.url)) f,
    ], groups);
  }

  /// Second line of a file row: the file name for editors; for members the
  /// kind ("PDF · deine Stimme"), or the file name when another file of
  /// [list] has the same label (two Klarinette PDFs stay apart).
  String _fileDetail(
    BuildContext context,
    SongFile file,
    List<SongFile> list,
    List<Group> groups, {
    required bool canEdit,
    int? groupId,
  }) {
    if (canEdit) return file.fileName;
    final label = SongUtils.fileLabel(file, groups);
    final twin = list.where((o) => SongUtils.fileLabel(o, groups) == label).length > 1;
    return [
      twin ? file.fileName : rdFileKind(file),
      if (groupId != null && file.instrumentId == groupId) context.l10n.redesignWorkPartOwn,
    ].join(' · ');
  }
}
