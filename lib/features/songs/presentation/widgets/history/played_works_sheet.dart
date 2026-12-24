import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../core/providers/attendance_providers.dart';
import '../../../../../core/providers/conductor_providers.dart';
import '../../../../../core/providers/history_providers.dart';
import '../../../../../core/providers/song_providers.dart';
import '../../../../../core/providers/tenant_providers.dart';
import '../../../../../core/theme/design_theme.dart';
import '../../../../../core/utils/demo_guard.dart';
import '../../../../../core/utils/error_message.dart';
import '../../../../../core/utils/toast_helper.dart';
import '../../../../../data/models/person/person.dart';
import '../../../../../data/models/song/song.dart';
import '../../../../../l10n/l10n.dart';
import '../../../../../shared/widgets/adaptive/adaptive.dart';
import '../../../../../shared/widgets/components/components.dart';
import '../../../../settings/presentation/widgets/manage/settings_sheets.dart';
import '../../../data/history_utils.dart' show defaultHistoryConductorId;

/// "Werk(e) hinzufügen" (Gespielte Werke) and "Datum nachtragen" (Werk page):
/// asks for works, conductor and date and writes one history row per work.
/// [initialSongIds] preselects works (the Werk page passes its own); without
/// it the first work is preselected like on the old page. Returns whether
/// rows were written; "Zuletzt gespielt" and the Werk's Verlauf follow.
Future<bool> rdAddPlayedWorks(BuildContext context, WidgetRef ref, {Set<int>? initialSongIds, String? title}) async {
  final l10n = context.l10n;
  final tenantId = ref.read(currentTenantIdProvider);
  final container = ProviderScope.containerOf(context, listen: false);
  final repo = ref.read(attendanceRepositoryWithTenantProvider);
  bool stillIn() => context.mounted && tenantId != null && container.read(currentTenantIdProvider) == tenantId;
  // Old page: wait for works and conductors so the sheet starts filled.
  List<Song> songs;
  List<Person> conductors;
  try {
    songs = await container.read(planSongsProviderHistory.future);
  } catch (_) {
    songs = const [];
  }
  try {
    conductors = await container.read(conductorsProvider.future);
  } catch (_) {
    conductors = const [];
  }
  if (!context.mounted || !stillIn()) return false;
  if (songs.isEmpty) {
    ToastHelper.showWarning(context, l10n.historyNoneFound);
    return false;
  }
  final result = await showRdSettingsSheet<HistoryInput>(
    context,
    (_) => AddHistorySheet(
      songs: songs,
      conductors: conductors.where((c) => c.left == null).toList(),
      initialSongIds: initialSongIds,
      title: title,
    ),
  );
  if (result == null || !context.mounted || !stillIn() || DemoGuard.blocked()) return false;
  try {
    final dateStr = result.date.toIso8601String().substring(0, 10);
    await repo.addHistoryEntries([
      for (final songId in result.songIds)
        {
          'songId': songId,
          'person_id': result.conductorId,
          'otherConductor': result.otherConductor,
          'date': dateStr,
          'visible': true,
        },
    ]);
    container.invalidate(performanceHistoryProvider);
    // "Zuletzt gespielt" comes from the enriched list, the Werk's Verlauf
    // from its own history.
    container.invalidate(songsProvider);
    container.invalidate(songHistoryProvider);
    if (context.mounted) ToastHelper.showSuccess(context, l10n.historyFlutterSongsAdded(result.songIds.length));
    return true;
  } catch (e) {
    if (context.mounted) ToastHelper.showError(context, l10n.attendanceFlutterErrorWith(friendlyErrorMessage(e)));
    return false;
  }
}

/// What the add sheet returns.
class HistoryInput {
  const HistoryInput({required this.songIds, this.conductorId, this.otherConductor, required this.date});

  final Set<int> songIds;
  final int? conductorId;
  final String? otherConductor;
  final DateTime date;
}

/// "Werke hinzufügen": works, conductor and date in one sheet (old page:
/// first work preselected, first active conductor as default, "Anderer
/// Dirigent" asks for a name, at least one work).
class AddHistorySheet extends StatefulWidget {
  const AddHistorySheet({super.key, required this.songs, required this.conductors, this.initialSongIds, this.title});

  final List<Song> songs;
  final List<Person> conductors;

  /// Works ticked at the start; null = the first work.
  final Set<int>? initialSongIds;

  /// Sheet title; null = "Werk(e) hinzufügen".
  final String? title;

  @override
  State<AddHistorySheet> createState() => _AddHistorySheetState();
}

class _AddHistorySheetState extends State<AddHistorySheet> {
  static const _other = -1;

  late final Set<int> _songIds = {
    ...?widget.initialSongIds,
    if (widget.initialSongIds == null && widget.songs.first.id != null) widget.songs.first.id!,
  };

  /// "1 Werk ausgewählt: Ode an die Freude" or "3 Werke ausgewählt".
  String _selectedLabel(AppLocalizations l10n) {
    if (_songIds.length != 1) return l10n.rdTextWorksSelected(_songIds.length);
    final name = widget.songs.where((s) => s.id == _songIds.first).firstOrNull?.name;
    return name == null ? l10n.rdTextWorksSelected(1) : l10n.rdTextWorksSelectedOne(name);
  }

  late int? _conductorId = defaultHistoryConductorId(widget.conductors);
  String? _otherConductor;
  DateTime _date = DateTime.now();

  String _conductorLabel(AppLocalizations l10n) {
    if (_otherConductor != null) return _otherConductor!;
    final c = widget.conductors.where((c) => c.id == _conductorId).firstOrNull;
    return c == null ? l10n.historyNoneSelected : '${c.firstName} ${c.lastName}';
  }

  Future<void> _pickSongs() async {
    final picked = await showRdSettingsSheet<Set<int>>(
      context,
      (_) => _SongPickSheet(songs: widget.songs, initial: _songIds),
    );
    if (picked != null && mounted) {
      setState(
        () =>
            _songIds
              ..clear()
              ..addAll(picked),
      );
    }
  }

  Future<void> _pickConductor() async {
    final l10n = context.l10n;
    final picked = await showRdChoiceSheet<int>(
      context,
      title: l10n.attListConductor,
      selected: _otherConductor != null ? _other : (_conductorId ?? _other),
      options: [
        for (final c in widget.conductors)
          if (c.id != null) (c.id!, '${c.firstName} ${c.lastName}'),
        (_other, l10n.attListOtherConductor),
      ],
    );
    if (picked == null || !mounted) return;
    if (picked == _other) {
      final name = await showRdTextSheet(
        context,
        title: l10n.attListEnterConductor,
        initial: _otherConductor ?? '',
        hint: l10n.attListConductor,
        capitalization: TextCapitalization.words,
      );
      if (name == null || name.trim().isEmpty || !mounted) return;
      setState(() {
        _conductorId = null;
        _otherConductor = name.trim();
      });
    } else {
      setState(() {
        _conductorId = picked;
        _otherConductor = null;
      });
    }
  }

  Future<void> _pickDate() async {
    final picked = await showAppDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  void _done() {
    if (_songIds.isEmpty) {
      ToastHelper.showWarning(context, context.l10n.historySelectAtLeastOne);
      return;
    }
    Navigator.of(context).pop(
      HistoryInput(songIds: {..._songIds}, conductorId: _conductorId, otherConductor: _otherConductor, date: _date),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        RdSheetHead(title: widget.title ?? l10n.historyAddSongs),
        RdGroupedList(
          children: [
            RdListRow(
              title: l10n.historySongs,
              value: _songIds.isEmpty ? l10n.historyNoneSelected : _selectedLabel(l10n),
              onTap: _pickSongs,
            ),
            RdListRow(title: l10n.attListConductor, value: _conductorLabel(l10n), onTap: _pickConductor),
            RdListRow(title: l10n.attendanceDate, value: DateFormat(dateFmt()).format(_date), onTap: _pickDate),
          ],
        ),
        const SizedBox(height: 16),
        RdPrimaryButton(label: l10n.attendanceAdd, onPressed: _done),
      ],
    );
  }
}

/// "Werke auswählen": search and ticks, "Fertig" returns the choice.
class _SongPickSheet extends StatefulWidget {
  const _SongPickSheet({required this.songs, required this.initial});

  final List<Song> songs;
  final Set<int> initial;

  @override
  State<_SongPickSheet> createState() => _SongPickSheetState();
}

class _SongPickSheetState extends State<_SongPickSheet> {
  late final Set<int> _selected = {...widget.initial};
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final q = _query.toLowerCase();
    final shown =
        widget.songs
            .where(
              (s) =>
                  s.id != null &&
                  (q.isEmpty ||
                      s.name.toLowerCase().contains(q) ||
                      (s.number != null && s.fullNumber.toLowerCase().contains(q))),
            )
            .toList();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RdSheetHead(title: l10n.historySongs, onDone: () => Navigator.of(context).pop(_selected)),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: TextField(
            onChanged: (v) => setState(() => _query = v.trim()),
            decoration: InputDecoration(
              hintText: l10n.historySearchSong,
              prefixIcon: Icon(Icons.search, color: p.text2),
              filled: true,
              fillColor: p.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(p.buttonRadius),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              RdGroupedList(
                children: [
                  for (final s in shown)
                    RdListRow(
                      leading: Icon(
                        _selected.contains(s.id) ? Icons.check_circle : Icons.radio_button_unchecked,
                        color: _selected.contains(s.id) ? p.primary : p.text2,
                      ),
                      title: [if (s.number != null) s.fullNumber, s.name].join(' '),
                      showChevron: false,
                      onTap:
                          () => setState(() {
                            if (!_selected.remove(s.id)) _selected.add(s.id!);
                          }),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
