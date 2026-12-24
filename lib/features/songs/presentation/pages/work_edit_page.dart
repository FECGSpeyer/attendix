import 'dart:async';

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/song_providers.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/services/offline_queue_service.dart';
import '../../../../core/theme/design_theme.dart';
import '../../../../core/utils/dialog_helper.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../data/models/song/song.dart';
import '../../../../data/models/song/song_additional_field.dart';
import '../../../../data/repositories/song_repository.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/adaptive/adaptive.dart';
import '../../../planning/presentation/widgets/plan_song_helper.dart';
import '../widgets/song_categories_sheet.dart';
import '../../data/providers/shared_library.dart';
import '../../../../core/logic/words.dart';
import '../../data/works_logic.dart';
import '../../../attendance/presentation/widgets/event/form_widgets.dart';
import '../../../../shared/widgets/components/components.dart';
import '../../../today/presentation/widgets/today_common.dart' show RdInfoCard;
import '../widgets/works/collections_ui.dart';
import '../../../practice/data/metronome_engine.dart' show MetronomeBeat, MetronomeMeter, clampBpm;
import '../../../practice/presentation/widgets/song_tempo_editor.dart';

part 'work_edit_form.dart';

/// REDESIGN: "Werk bearbeiten" (canvas "Werke neu gedacht", board
/// "Bearbeiten"): only the master data of a Werk, saved right away like
/// "Termin bearbeiten" (text fields when they lose focus or the page
/// closes). No Besetzung: the groups follow from the uploaded Noten, which
/// are managed on the Werk page. "Werk löschen" sits at the bottom.
class RdWorkEditPage extends ConsumerStatefulWidget {
  const RdWorkEditPage({super.key, required this.songId});

  final int songId;

  @override
  ConsumerState<RdWorkEditPage> createState() => _RdWorkEditPageState();
}

class _RdWorkEditPageState extends ConsumerState<RdWorkEditPage> {
  final _name = TextEditingController();
  final _prefix = TextEditingController();
  final _number = TextEditingController();
  final _link = TextEditingController();

  /// The Werk's own length in an Ablauf (empty: the usual 5 minutes).
  final _minutes = TextEditingController();
  final _minutesFocus = FocusNode();
  String _minutesTyped = '';
  final _nameFocus = FocusNode();
  final _prefixFocus = FocusNode();
  final _numberFocus = FocusNode();
  final _linkFocus = FocusNode();
  final Map<String, TextEditingController> _fieldControllers = {};
  final Map<String, FocusNode> _fieldFocus = {};

  /// Stored values the text fields started from (null until loaded).
  String? _storedName;
  String? _storedPrefix;
  int? _storedNumber;
  String? _storedLink;

  bool _withChoir = false;
  bool _withSolo = false;
  int? _difficulty;
  List<String> _categoryIds = [];

  /// "Tempo & Taktart" as last written (`tempo_bpm`, `time_signature`,
  /// `tempo_beat`) and as changed here but not written yet.
  ({int? bpm, String? meter, String? beat})? _storedTempo;
  ({int? bpm, String? meter, String? beat})? _pendingTempo;
  Timer? _tempoTimer;

  /// Zusatzfelder as typed or picked, and as last written.
  Map<String, dynamic> _additional = {};
  Map<String, dynamic> _storedAdditional = {};
  List<SongAdditionalField> _fields = const [];

  /// The Werk this form writes to, bound once (the router builds a new
  /// form per Werk; this keeps queued writes on the Werk they came from).
  late final int _songId = widget.songId;

  /// Set once the Werk is deleted: nothing is written any more.
  bool _deleted = false;

  /// Writes run one after another, so the last change always wins.
  Future<void> _queue = Future.value();

  /// Bound once the Werk is loaded (the song source of a synced library is
  /// known then), so text saved when the page closes still goes to it.
  SongRepository? _repo;
  late final ProviderContainer _container;

  /// The acting user's session; text saved when the page closes after a
  /// sign-out or account switch is dropped, not written.
  late final OfflineWriteSession _session;

  SongDetailParams get _params => (songId: _songId, sharingId: null);

  void _update(VoidCallback fn) => setState(fn);

  @override
  void initState() {
    super.initState();
    _container = ProviderScope.containerOf(context, listen: false);
    _session = ref.read(offlineQueueNotifierProvider.notifier).captureWriteSession();
    for (final (focus, save) in [
      (_nameFocus, _saveName),
      (_prefixFocus, _saveNumber),
      (_numberFocus, _saveNumber),
      (_linkFocus, _saveLink),
      (_minutesFocus, _saveFieldTexts),
    ]) {
      focus.addListener(() {
        if (!focus.hasFocus) save();
      });
    }
  }

  @override
  void dispose() {
    // Text typed last is saved when the page closes (no focus change).
    _saveName();
    _saveNumber();
    _saveLink();
    _saveFieldTexts();
    _saveTempo();
    for (final c in [_name, _prefix, _number, _link, _minutes, ..._fieldControllers.values]) {
      c.dispose();
    }
    for (final f in [_nameFocus, _prefixFocus, _numberFocus, _linkFocus, _minutesFocus, ..._fieldFocus.values]) {
      f.dispose();
    }
    super.dispose();
  }

  void _fill(SongDetailData data) {
    if (_storedName != null) return;
    final song = data.song;
    _repo = ref.read(songRepositoryWithTenantProvider);
    _storedName = song.name;
    _storedPrefix = song.prefix ?? '';
    _storedNumber = song.number;
    _storedLink = song.link ?? '';
    _name.text = _storedName!;
    _prefix.text = _storedPrefix!;
    _number.text = song.number?.toString() ?? '';
    _link.text = _storedLink!;
    _withChoir = song.withChoir;
    _withSolo = song.withSolo;
    _difficulty = song.difficulty;
    _categoryIds = [...?song.categoryIds];
    _storedTempo = (bpm: song.tempoBpm, meter: song.timeSignature, beat: song.tempoBeat);
    _storedControls = (_difficulty, _withChoir, _withSolo, _categoryIds);
    // Like the old page: empty fields start with their default.
    _additional = {...?song.additionalFields};
    _minutesTyped = PlanSongHelper.ownMinutes(song)?.toString() ?? '';
    _minutes.text = _minutesTyped;
    _fields = data.additionalFields;
    for (final field in _fields) {
      _additional[field.id] ??= field.effectiveDefault;
      if (!field.isBoolean && !field.isSelect) {
        _fieldControllers[field.id] = TextEditingController(text: _additional[field.id]?.toString() ?? '');
        final focus = FocusNode();
        focus.addListener(() {
          if (!focus.hasFocus) _saveFieldTexts();
        });
        _fieldFocus[field.id] = focus;
      }
    }
    _storedAdditional = {..._additional};
  }

  void _refresh() {
    _container
      ..invalidate(songDetailDataProvider(_params))
      ..invalidate(songByIdProvider(_songId))
      ..invalidate(songsProvider);
  }

  void _enqueue(Future<void> Function() task) {
    _queue = _queue.then((_) => task());
  }

  /// Writes [updates]; reports a failure while the page is open.
  Future<bool> _store(Map<String, dynamic> updates) async {
    final repo = _repo;
    if (_deleted || repo == null || !repo.hasTenantId || !_session.isCurrent()) return false;
    try {
      await repo.updateSong(_songId, updates);
      _refresh();
      return true;
    } catch (_) {
      if (mounted) ToastHelper.showError(context, context.l10n.extraFieldsSaveFailed);
      return false;
    }
  }

  // Text saves compare with what is stored when they run, so the last typed
  // value always wins; a value is marked as stored only once written, so a
  // failed save is tried again.

  void _saveName() {
    final value = _name.text.trim(); // read now: the page may be gone when it runs
    _enqueue(() async {
      if (_storedName == null || value == _storedName || value.isEmpty) return;
      if (await _store({'name': value})) _storedName = value;
    });
  }

  void _saveNumber() {
    final prefix = _prefix.text.trim();
    final number = int.tryParse(_number.text.trim());
    _enqueue(() async {
      if (_storedPrefix == null || (prefix == _storedPrefix && number == _storedNumber)) return;
      // Only checked against the loaded Werke (the fields stay locked until
      // then); a number another Werk has is not saved (the form says so).
      final songs = _container.read(songsProvider).valueOrNull;
      if (songs == null || rdNumberTakenBy(songs, _songId, prefix, number) != null) return;
      if (await _store({'prefix': prefix, 'number': number})) {
        _storedPrefix = prefix;
        _storedNumber = number;
      }
    });
  }

  /// "Sammlung": moves the Werk (typed numbers saved first) and takes the
  /// prefix and number it got there.
  Future<void> _moveToCollection(Song song) async {
    _saveNumber();
    await _queue;
    if (!mounted) return;
    final moved = await rdMoveWorkToCollection(context, ref, song);
    if (!moved || !mounted) return;
    final songs = await ref.read(songsProvider.future).catchError((_) => const <Song>[]);
    final fresh = songs.where((s) => s.id == _songId).firstOrNull;
    if (fresh == null || !mounted) return;
    setState(() {
      _storedPrefix = fresh.prefix ?? '';
      _storedNumber = fresh.number;
      _prefix.text = _storedPrefix!;
      _number.text = fresh.number?.toString() ?? '';
    });
  }

  void _saveLink() {
    final value = _link.text.trim();
    _enqueue(() async {
      if (_storedLink == null || value == _storedLink) return;
      if (await _store({'link': value.isEmpty ? null : value})) _storedLink = value;
    });
  }

  /// Text and number Zusatzfelder; also retries a failed write of switch
  /// and choice fields (on close, too).
  void _saveFieldTexts() {
    if (_storedName == null) return;
    for (final field in _fields) {
      final c = _fieldControllers[field.id];
      if (c == null) continue;
      _additional[field.id] = field.isNumber ? num.tryParse(c.text.trim()) ?? 0 : c.text;
    }
    // The own length lives with the Zusatzfelder (no column of its own);
    // what is stored stays as it is until the field is changed.
    final typed = _minutes.text.trim();
    if (typed != _minutesTyped) {
      _minutesTyped = typed;
      final minutes = int.tryParse(typed);
      if (minutes != null && minutes > 0) {
        _additional[PlanSongHelper.minutesKey] = minutes;
      } else {
        _additional.remove(PlanSongHelper.minutesKey);
      }
    }
    _writeFields();
  }

  /// Writes the whole Zusatzfelder map (like Ionic) when it differs from
  /// the last written one; marked as written only once it is, so a failed
  /// save is tried again on the next change, focus change or close.
  void _writeFields() {
    final next = {..._additional};
    _enqueue(() async {
      if (mapEquals(next, _storedAdditional)) return;
      if (await _store({'additional_fields': next})) _storedAdditional = next;
    });
  }

  /// Tempo changes are written shortly after the last one (a row of −/+
  /// taps writes once), and when the page closes.
  void _tempoChanged(int? bpm, MetronomeMeter? meter, MetronomeBeat? beat) {
    _pendingTempo = (bpm: bpm, meter: meter?.label, beat: beat?.key);
    _tempoTimer?.cancel();
    _tempoTimer = Timer(const Duration(milliseconds: 700), _saveTempo);
  }

  void _saveTempo() {
    _tempoTimer?.cancel();
    final next = _pendingTempo;
    if (next == null) return;
    _enqueue(() async {
      if (_storedTempo == null || next == _storedTempo) return;
      final written = await _store({'tempo_bpm': next.bpm, 'time_signature': next.meter, 'tempo_beat': next.beat});
      if (written) _storedTempo = next;
    });
  }

  Song? _numberTakenBy(String prefix, int? number) =>
      rdNumberTakenBy(_container.read(songsProvider).valueOrNull ?? const [], _songId, prefix, number);

  /// What is stored for the switches and chips (difficulty, choir, solo,
  /// categories), and how often each was changed here.
  (int?, bool, bool, List<String>) _storedControls = (null, false, false, const []);
  final _controlChanges = [0, 0, 0, 0];

  /// Applies a switch/chip change at once and writes it; a failed save puts
  /// the control back to what is stored, so it never shows another value.
  void _set(void Function() change, Map<String, dynamic> Function() updates) {
    final before = (_difficulty, _withChoir, _withSolo, _categoryIds);
    setState(change);
    final after = (_difficulty, _withChoir, _withSolo, _categoryIds);
    final touched = [
      before.$1 != after.$1,
      before.$2 != after.$2,
      before.$3 != after.$3,
      !identical(before.$4, after.$4),
    ];
    for (var i = 0; i < 4; i++) {
      if (touched[i]) _controlChanges[i]++;
    }
    final changes = [..._controlChanges];
    final values = updates();
    _enqueue(() async {
      if (await _store(values)) {
        _storedControls = (
          touched[0] ? after.$1 : _storedControls.$1,
          touched[1] ? after.$2 : _storedControls.$2,
          touched[2] ? after.$3 : _storedControls.$3,
          touched[3] ? after.$4 : _storedControls.$4,
        );
        return;
      }
      if (!mounted) return;
      // Back to the stored value, but only for the controls this change
      // touched and that were not changed again (that write comes next).
      bool last(int i) => touched[i] && _controlChanges[i] == changes[i];
      setState(() {
        if (last(0)) _difficulty = _storedControls.$1;
        if (last(1)) _withChoir = _storedControls.$2;
        if (last(2)) _withSolo = _storedControls.$3;
        if (last(3)) _categoryIds = _storedControls.$4;
      });
    });
  }

  void _done() {
    FocusScope.of(context).unfocus();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(RedesignRoutes.work(_songId));
    }
  }

  Future<void> _pickOption(SongAdditionalField field) async {
    final choice = await showAppActionSheet<String>(
      context,
      title: field.name,
      actions: [for (final o in field.options) AppActionSheetAction(value: o, label: o)],
    );
    if (choice == null || !mounted) return;
    setState(() => _additional[field.id] = choice);
    _writeFields();
  }

  /// The stored name (not what is typed just now) for the delete question.
  String get _deleteName => (_storedName ?? _name.text).trim();

  Future<void> _delete() async {
    final l10n = context.l10n;
    List<String> names;
    try {
      names = await ref.read(songSyncedTenantNamesProvider.future);
    } catch (_) {
      names = const [];
    }
    if (!mounted) return;
    final confirmed = await DialogHelper.showConfirmation(
      context,
      title: l10n.rdTextWorkDeleteTitle(_deleteName),
      message: names.isNotEmpty ? l10n.rdTextWorkDeleteSyncedMessage(names.join(', ')) : l10n.rdTextWorkDeleteMessage,
      confirmText: l10n.commonDelete,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    final ok = await ref.read(songNotifierProvider.notifier).deleteSong(_songId);
    if (!mounted) return;
    if (ok) {
      _deleted = true; // nothing left to save
      context.go(RedesignRoutes.works);
    } else {
      ToastHelper.showError(context, l10n.songsFlutterDeleteFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final async = ref.watch(songDetailDataProvider(_params));
    final data = async.valueOrNull;
    // Loads the Werke for the number check (opened from a link).
    ref.watch(songsProvider);

    final Widget body;
    if (data == null) {
      body = RdFormBody(
        children: [
          async.isLoading
              ? RdInfoCard(text: l10n.redesignTodayLoading, loading: true)
              : RdInfoCard(
                text: async.hasError ? l10n.redesignTodayLoadFailed : l10n.redesignWorkNotFound,
                icon: Icons.error_outline,
                // Retry only helps after an error, not when it is gone.
                action: async.hasError
                    ? RdOutlineButton(
                      label: l10n.redesignCommonRetry,
                      onPressed: () => ref.invalidate(songDetailDataProvider(_params)),
                    )
                    : null,
              ),
        ],
      );
    } else if (data.readOnly || data.isPublic || !ref.watch(rdLibraryEditableProvider)) {
      body = RdFormBody(children: [RdInfoCard(text: l10n.redesignWorkEditNotAllowed, icon: Icons.lock_outline)]);
    } else {
      _fill(data);
      body = _form(context, data);
    }

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            RdEditTopBar(title: l10n.redesignWorkEditTitle, doneKey: const Key('rd-work-edit-done'), onDone: _done),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}
