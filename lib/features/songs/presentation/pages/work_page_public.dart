part of 'work_page.dart';

/// The Werk behind its public link `/<song_sharing_id>/<songId>`: no sign-in,
/// outside the app's tabs, the same look as [RdWorkPage] for a member.
///
/// Everything comes from [songDetailDataProvider] with the sharing id (the
/// group is the one the id belongs to, `getTenantBySongSharingId`). The page
/// never reads providers of a signed-in group: a visitor signed in to another
/// group sees the shared group's Werk, not parts of their own. Nothing can be
/// changed here (no upload, editing, Sibelius or Word).
class RdPublicWorkPage extends ConsumerWidget {
  const RdPublicWorkPage({super.key, required this.sharingId, required this.songId});

  final String sharingId;
  final String songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final id = int.tryParse(songId);
    final validLink = SongUtils.isValidSharingId(sharingId);
    final params = (songId: id ?? 0, sharingId: sharingId);
    final async = validLink && id != null ? ref.watch(songDetailDataProvider(params)) : null;
    final data = async?.valueOrNull;

    // Back to the public Werkliste of the link (an invalid link has none).
    final back = RdBackLink(
      label: l10n.redesignTabWorks,
      onTap: () => context.canPop() ? context.pop() : context.go(validLink ? '/$sharingId' : '/login'),
    );

    if (data == null || !data.isPublic) {
      final Widget state;
      if (async != null && async.isLoading) {
        state = RdInfoCard(text: l10n.redesignTodayLoading, loading: true);
      } else if (async != null && async.hasError) {
        state = RdInfoCard(
          text: l10n.redesignTodayLoadFailed,
          icon: Icons.music_off_outlined,
          action: RdOutlineButton(
            label: l10n.redesignCommonRetry,
            onPressed: () => ref.invalidate(songDetailDataProvider(params)),
          ),
        );
      } else {
        // Wrong address, sharing switched off or the Werk is gone.
        state = RdInfoCard(
          key: const Key('rd-public-work-invalid'),
          text: l10n.songsInvalidShareLink,
          icon: Icons.link_off,
        );
      }
      return RdPage(
        bottomNavigationBar: const AudioPlayerWidget(largeClose: true),
        children: [Row(children: [Expanded(child: back)]), const SizedBox(height: 8), state],
      );
    }

    final p = context.rd;
    final groups = data.partGroups;
    final song = data.song.copyWith(files: SongUtils.sortedFiles(data.song.files ?? const [], groups));
    final all = song.files ?? const <SongFile>[];
    final recording = rdRecording(song);
    final files = [
      for (final f in all)
        if (f.url != recording?.url) f,
    ];
    final meta = [
      if (song.fullNumber.isNotEmpty) l10n.redesignWorkNumber(song.fullNumber),
      ...rdCategoryNames(song, data.categories),
    ].join(' · ');
    // Two files with the same label stay apart by their name.
    final labels = {for (final f in files) f.url: SongUtils.fileLabel(f, groups, isChoir: data.isChoir)};
    final twins = <String>{
      for (final f in files)
        if (files.where((o) => labels[o.url] == labels[f.url]).length > 1) f.url,
    };
    void more(BuildContext button, SongFile file) => rdShowWorkFileActions(button, ref, data, file, groups);

    final fileGroups = data.isOrchestra ? rdFileGroups([...all.where(rdIsNotes)], groups) : const <Group>[];
    final instrumentation = _instrumentationRow(
      l10n,
      data.tenantType,
      fromFiles: fileGroups,
      given: data.isOrchestra ? rdGivenGroups(song, groups) : const [],
    );
    // What the old public page showed: no difficulty, no extra fields of
    // the group (those stay inside the group).
    final about = <Widget>[
      if (instrumentation != null) instrumentation,
      if (song.withChoir)
        RdListRow(
          title: data.isOrchestra ? l10n.redesignWorkWithChoir : l10n.redesignWorkWithOrchestra,
          showChevron: false,
        ),
      if (song.withSolo) RdListRow(title: l10n.redesignWorkWithSolo, showChevron: false),
      if ((song.link ?? '').isNotEmpty)
        RdListRow(
          title: l10n.redesignWorkLink,
          value: Uri.tryParse(song.link!)?.host ?? song.link!,
          onTap: () => _openWorkLink(context, song.link!),
        ),
    ];

    final header = Row(
      children: [
        Expanded(child: back),
        if (rdCanShareWorkLink(data))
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
        if (rdWorkMenuHasActions(data, all, const [])) ...[
          const SizedBox(width: 4),
          Builder(
            builder:
                (button) => RdCircleButton(
                  icon: Icons.more_horiz,
                  label: l10n.redesignWorkMore,
                  onPressed:
                      () => rdShowWorkMenu(button, ref, data: data, files: all, groups: groups, copyTargets: const []),
                ),
          ),
        ],
      ],
    );

    return RdPage(
      bottomNavigationBar: const AudioPlayerWidget(largeClose: true),
      onRefresh: () async {
        ref.invalidate(songDetailDataProvider(params));
        try {
          await ref.read(songDetailDataProvider(params).future);
        } catch (_) {
          // The page shows the error with "Erneut versuchen".
        }
      },
      children: [
        header,
        const SizedBox(height: 4),
        if (meta.isNotEmpty) Text(meta, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.text2)),
        const SizedBox(height: 4),
        Semantics(header: true, child: Text(song.name, style: RdType.title(p).copyWith(fontSize: 28))),
        if ((song.composer ?? '').isNotEmpty)
          Padding(padding: const EdgeInsets.only(top: 2), child: Text(song.composer!, style: RdType.meta(p, size: 15))),
        const SizedBox(height: 14),
        if (recording != null) ...[
          _RecordingsCard(
            rows: [_RecordingRow(song: song, file: recording, onMore: (button) => more(button, recording))],
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 12),
        RdSectionHeader(
          files.isEmpty ? l10n.redesignWorkFiles : '${l10n.redesignWorkFiles} · ${files.length}',
          singleLine: true,
        ),
        if (files.isEmpty)
          RdInfoCard(text: l10n.redesignWorkNoFilesYet, icon: Icons.folder_open_outlined)
        else
          RdGroupedList(
            children: [
              for (final f in files)
                _FileRow(
                  file: f,
                  label: labels[f.url]!,
                  detail: twins.contains(f.url) ? f.fileName : rdFileKind(f),
                  onOpen: () => rdOpenWorkFile(context, ref, song, f),
                  onMore: (button) => more(button, f),
                ),
            ],
          ),
        if (about.isNotEmpty) ...[
          const SizedBox(height: 24),
          RdSectionHeader(l10n.redesignWorkAbout),
          RdGroupedList(children: about),
        ],
      ],
    );
  }
}
