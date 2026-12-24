part of 'work_page.dart';

/// Metadata rows, file picker, link launcher, history sheet, and all-parts sheet
/// for [RdWorkPage].
extension _RdWorkPageActions on RdWorkPage {
  /// "Über das Werk": the quiet details. Termine only as "Als Nächstes" and
  /// "Zuletzt gespielt"; the Besetzung is what the Noten say (without Noten
  /// the groups the Werk was given).
  List<Widget> _aboutRows(
    BuildContext context,
    WidgetRef ref,
    SongDetailData data,
    Song song,
    List<SongFile> files,
    List<Group> groups,
  ) {
    final l10n = context.l10n;
    // A practice recording is no Noten: same groups as "X fehlt".
    final fileGroups = data.isOrchestra ? rdFileGroups([...files.where(rdIsNotes)], groups) : const <Group>[];
    final instrumentation = _instrumentationRow(
      l10n,
      ref.watch(rdGroupKindProvider),
      fromFiles: fileGroups,
      given: data.isOrchestra ? rdGivenGroups(song, groups) : const [],
    );
    final beamer = !data.isPublic && PlanBeamer.active(ref.watch(currentOrganisationProvider).valueOrNull, true);
    // The leads (who see the Verlauf) can add a date it was played, like in
    // "Gespielte Werke"; general groups keep no Werkhistorie.
    final canAddPlayed = !data.readOnly && !data.isPublic && data.tenantType != 'general';
    return [
      if (song.nextPlanned != null)
        RdListRow(title: l10n.redesignWorkNext, value: SongUtils.formatDate(song.nextPlanned), showChevron: false),
      RdListRow(
        title: data.isOrchestra ? l10n.redesignWorkLastPlayed : l10n.redesignWorkLastSung,
        value:
            song.lastSung == null
                ? l10n.redesignWorkNever
                : [
                  SongUtils.formatDate(song.lastSung),
                  if ((song.conductor ?? '').isNotEmpty) song.conductor!,
                ].join(' · '),
        showChevron: data.history.isNotEmpty || canAddPlayed,
        // The whole history (loaded for the leads, like the old page); with
        // none yet the leads go straight to "Datum nachtragen".
        onTap:
            data.history.isNotEmpty
                ? () => _showHistory(context, ref, data, canAdd: canAddPlayed)
                : canAddPlayed
                ? () => _addPlayed(context, ref, data)
                : null,
      ),
      if (instrumentation != null) instrumentation,
      if ((song.difficulty ?? 0) >= 1 && (song.difficulty ?? 0) <= 3)
        RdListRow(
          title: l10n.redesignWorkDifficulty,
          value: switch (song.difficulty) {
            1 => l10n.redesignWorkEditEasy,
            2 => l10n.redesignWorkEditMedium,
            _ => l10n.redesignWorkEditHard,
          },
          showChevron: false,
        ),
      if (song.tempoBpm != null)
        RdListRow(
          key: const ValueKey('rd-work-tempo-row'),
          title: l10n.practiceTempo,
          value: metronomeTempoLabel(
            l10n,
            clampBpm(song.tempoBpm!),
            MetronomeMeter.tryParse(song.timeSignature),
            MetronomeBeat.tryParse(song.tempoBeat),
          ),
          showChevron: false,
        )
      else if (MetronomeMeter.tryParse(song.timeSignature) case final meter?)
        RdListRow(title: l10n.practiceTimeSignature, value: meter.label, showChevron: false),
      if (song.withChoir)
        RdListRow(
          title: data.isOrchestra ? l10n.redesignWorkWithChoir : l10n.redesignWorkWithOrchestra,
          showChevron: false,
        ),
      if (song.withSolo) RdListRow(title: l10n.redesignWorkWithSolo, showChevron: false),
      for (final field in data.additionalFields)
        if (isDisplayableSongFieldValue(song.additionalFields?[field.id]))
          RdListRow(
            title: field.name,
            value: field.isBoolean ? l10n.commonYes : song.additionalFields![field.id].toString(),
            showChevron: false,
          ),
      if ((song.link ?? '').isNotEmpty)
        RdListRow(
          title: l10n.redesignWorkLink,
          value: _linkLabel(song.link!),
          onTap: () => _openWorkLink(context, song.link!),
        ),
      if (beamer)
        RdListRow(
          title: l10n.songsBeamerFile,
          subtitle: song.beamerFile != null ? l10n.planningBeamerChangeInApp : l10n.planningBeamerLinkInApp,
          value: song.beamerFile?.name ?? l10n.planningBeamerNoFile,
          showChevron: false,
        ),
      if (!data.readOnly && song.copiedFrom != null)
        RdListRow(
          title: l10n.redesignWorkCopiedFrom,
          subtitle: SongUtils.formatDate(song.copiedFrom!.copiedAt),
          value: song.copiedFrom!.tenantName,
          showChevron: false,
        ),
    ];
  }

  Future<void> _pickFiles(BuildContext context, WidgetRef ref, SongDetailData data) async {
    final picked = await ref.read(songFileServiceProvider).pickMultipleFiles();
    if (picked == null || picked.isEmpty || !context.mounted) return;
    await rdAddWorkFiles(context, ref, data, picked);
  }

  /// "Verlauf": every Termin the Werk was played in, newest first.
  /// "Datum nachtragen": when the Werk was played, with this Werk ticked.
  Future<bool> _addPlayed(BuildContext context, WidgetRef ref, SongDetailData data) => rdAddPlayedWorks(
    context,
    ref,
    initialSongIds: {if (data.song.id != null) data.song.id!},
    title: context.l10n.redesignWorkHistoryAdd,
  );

  Future<void> _showHistory(BuildContext context, WidgetRef ref, SongDetailData data, {required bool canAdd}) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.rd.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheet) {
        final p = sheet.rd;
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.95,
          builder:
              (sheet, controller) => ListView(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 5,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(color: p.track, borderRadius: BorderRadius.circular(3)),
                    ),
                  ),
                  Text(sheet.l10n.redesignWorkHistory, style: RdType.section(p)),
                  Text(
                    '${data.song.name} · ${sheet.l10n.redesignWorkHistoryCount(data.history.length)}',
                    style: RdType.meta(p, size: 14),
                  ),
                  const SizedBox(height: 12),
                  RdGroupedList(
                    children: [
                      for (final entry in data.history)
                        RdListRow(
                          title: [
                            SongUtils.formatDate(entry.attendanceDate ?? entry.date),
                            if ((entry.typeTitle ?? '').isNotEmpty) entry.typeTitle!,
                          ].join(' · '),
                          subtitle: (entry.conductorName ?? '').isNotEmpty ? entry.conductorName : null,
                          showChevron: false,
                        ),
                    ],
                  ),
                  if (canAdd) ...[
                    const SizedBox(height: 16),
                    RdOutlineButton(
                      key: const ValueKey('rd-work-history-add'),
                      label: sheet.l10n.redesignWorkHistoryAdd,
                      icon: Icons.add,
                      onPressed: () {
                        Navigator.of(sheet).pop();
                        _addPlayed(context, ref, data);
                      },
                    ),
                  ],
                ],
              ),
        );
      },
    );
  }

  /// "Alle Stimmen": the parts of every group; a tap opens one, "•••" has
  /// the rest. The list follows renames and part changes; deleting closes
  /// the sheet, so "Rückgängig" on the page can be reached.
  Future<void> _showParts(BuildContext context, WidgetRef ref, Song song, List<Group> groups, int? groupId) {
    final params = (songId: songId, sharingId: null);
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.rd.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheet) {
        final p = sheet.rd;
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          maxChildSize: 0.95,
          builder:
              (sheet, controller) => Consumer(
                builder: (sheet, sheetRef, _) {
                  final data = sheetRef.watch(songDetailDataProvider(params)).valueOrNull;
                  final files =
                      data == null
                          ? const <SongFile>[]
                          : _visibleFiles(sheetRef, data, groups).where(rdIsGroupPart).toList();
                  final canEdit = data != null && _canEdit(sheetRef, data);
                  return ListView(
                    controller: controller,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      Center(
                        child: Container(
                          width: 36,
                          height: 5,
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(color: p.track, borderRadius: BorderRadius.circular(3)),
                        ),
                      ),
                      Text(sheet.l10n.redesignWorkAllParts, style: RdType.section(p)),
                      Text(song.name, style: RdType.meta(p, size: 14)),
                      const SizedBox(height: 12),
                      RdGroupedList(
                        children: [
                          for (final f in files)
                            _FileRow(
                              file: f,
                              label: SongUtils.fileLabel(f, groups),
                              detail: _fileDetail(sheet, f, files, groups, canEdit: canEdit, groupId: groupId),
                              onOpen: () {
                                Navigator.of(sheet).pop();
                                rdOpenWorkFile(context, ref, song, f, editable: canEdit ? data : null);
                              },
                              onMore:
                                  (button) => rdShowWorkFileActions(
                                    button,
                                    ref,
                                    data!,
                                    f,
                                    groups,
                                    beforeDelete: () => Navigator.of(sheet).pop(),
                                  ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
        );
      },
    );
  }
}

/// Opens the link of a Werk ("Link" in "Über das Werk") outside the app.
/// Only web links open (no `javascript:`, `file:` or app schemes).
Future<void> _openWorkLink(BuildContext context, String link) async {
  final uri = SongUtils.isValidHttpUrl(link) ? Uri.tryParse(link.trim()) : null;
  var ok = false;
  try {
    if (uri != null) ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    ok = false;
  }
  if (!ok && context.mounted) ToastHelper.showError(context, context.l10n.songsFlutterOpenFileFailed);
}

/// The host of a Werk link ("www.youtube.com"), the link itself when it has
/// none (no scheme).
String _linkLabel(String link) {
  final host = Uri.tryParse(link.trim())?.host ?? '';
  return host.isNotEmpty ? host : link.trim();
}

/// "Besetzung" in "Über das Werk": the groups with Noten ("aus den Noten:
/// …"); a Werk without such Noten shows the groups it was given
/// ([rdGivenGroups]), so nothing the old song page showed gets lost.
Widget? _instrumentationRow(
  AppLocalizations l10n,
  String kind, {
  required List<Group> fromFiles,
  required List<Group> given,
}) {
  final shown = fromFiles.isNotEmpty ? fromFiles : given;
  if (shown.isEmpty) return null;
  final names = shown.map((g) => g.name).join(', ');
  // The count leads the line below, so "Besetzung" keeps the full width
  // (small phones, large text).
  final count = l10n.rdWordsGroupCount(kind, shown.length);
  return RdListRow(
    key: const Key('rd-work-instrumentation'),
    title: l10n.redesignWorkInstrumentation,
    subtitle: '$count · ${fromFiles.isNotEmpty ? l10n.redesignWorkInstrumentationHint(names) : names}',
    showChevron: false,
  );
}
