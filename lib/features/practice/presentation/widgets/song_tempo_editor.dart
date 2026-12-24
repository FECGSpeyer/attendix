import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/design_theme.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/components/components.dart';
import '../../data/metronome_controller.dart';
import '../../data/metronome_engine.dart';
import '../../../attendance/presentation/widgets/event/form_widgets.dart' show rdInputDecoration;
import 'metronome_labels.dart';

/// The time signatures a Werk can have, in the order of the chips.
const songMeters = [
  MetronomeMeter.twoTwo,
  MetronomeMeter.twoFour,
  MetronomeMeter.threeFour,
  MetronomeMeter.fourFour,
  MetronomeMeter.fiveFour,
  MetronomeMeter.sixFour,
  MetronomeMeter.threeEight,
  MetronomeMeter.sixEight,
  MetronomeMeter.sevenEight,
  MetronomeMeter.nineEight,
  MetronomeMeter.twelveEight,
];

/// Werk bearbeiten › "Tempo & Taktart": BPM (field, −/+, "Tippen"), time
/// signature, the counted note where the time signature offers a choice,
/// and "Probehören". Reports every change; the page writes it.
class SongTempoEditor extends ConsumerStatefulWidget {
  const SongTempoEditor({
    super.key,
    required this.songId,
    required this.songName,
    this.bpm,
    this.meter,
    this.beat,
    required this.onChanged,
  });

  final int songId;
  final String songName;
  final int? bpm;
  final MetronomeMeter? meter;
  final MetronomeBeat? beat;
  final void Function(int? bpm, MetronomeMeter? meter, MetronomeBeat? beat) onChanged;

  @override
  ConsumerState<SongTempoEditor> createState() => _SongTempoEditorState();
}

class _SongTempoEditorState extends ConsumerState<SongTempoEditor> {
  late final TextEditingController _text = TextEditingController(text: widget.bpm?.toString() ?? '');
  late final MetronomeController _controller;
  final _focus = FocusNode();
  final _tap = TapTempo();
  late int? _bpm = widget.bpm;
  late MetronomeMeter? _meter = widget.meter;
  late MetronomeBeat? _beat = widget.beat;

  /// "Probehören" runs (the shared metronome plays this form's values).
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    _controller = ref.read(metronomeControllerProvider.notifier);
    _focus.addListener(() {
      if (!_focus.hasFocus) _commitText();
    });
  }

  @override
  void dispose() {
    // A tempo typed last still counts when the page closes.
    final typed = int.tryParse(_text.text.trim());
    final bpm = typed == null ? null : clampBpm(typed);
    if (bpm != _bpm) widget.onChanged(bpm, _meter, _beat);
    if (_listening) {
      final controller = _controller;
      final id = widget.songId;
      // The Werk below plays nothing it did not start itself.
      scheduleMicrotask(() => controller.closeSong(id));
    }
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// A typed tempo outside 30–240 is clamped when the field is left.
  void _commitText() {
    final typed = _text.text.trim();
    final value = int.tryParse(typed);
    final bpm = value == null ? null : clampBpm(value);
    if (value != null && '$bpm' != typed) _text.text = '$bpm';
    if (bpm != _bpm) _set(bpm: () => bpm);
  }

  void _set({int? Function()? bpm, MetronomeMeter? Function()? meter, MetronomeBeat? Function()? beat}) {
    setState(() {
      if (bpm != null) _bpm = bpm();
      if (meter != null) {
        _meter = meter();
        // A counted note only where the time signature offers a choice;
        // a new compound time suggests dotted quarters.
        final options = _meter?.beatOptions ?? const [];
        _beat = options.isEmpty ? null : (options.contains(_beat) ? _beat : options.first);
      }
      if (beat != null) _beat = beat();
    });
    widget.onChanged(_bpm, _meter, _beat);
    if (_listening) _listen(restart: true);
  }

  void _step(int delta) {
    final next = clampBpm((_bpm ?? metronomeDefaultBpm) + delta);
    _text.text = '$next';
    _set(bpm: () => next);
  }

  void _onTap() {
    try {
      HapticFeedback.selectionClick();
    } catch (_) {
      // No haptics on this platform.
    }
    final bpm = _tap.tap(DateTime.now());
    if (bpm == null) return;
    _text.text = '$bpm';
    _set(bpm: () => bpm);
  }

  MetronomeSongTempo get _tempo => MetronomeSongTempo(
    songId: widget.songId,
    songName: widget.songName,
    bpm: _bpm ?? metronomeDefaultBpm,
    meter: _meter ?? MetronomeMeter.fourFour,
    beat: _beat,
  );

  Future<void> _listen({bool restart = false}) async {
    final l10n = context.l10n;
    if (_listening && !restart) {
      _controller.stop();
      setState(() => _listening = false);
      return;
    }
    // Follows the edited values: a new tempo of the same Werk restarts.
    _controller.openSong(_tempo, follow: true);
    if (restart) return;
    setState(() => _listening = true);
    final ok = await _controller.start();
    if (!ok && mounted) {
      setState(() => _listening = false);
      ToastHelper.showError(context, l10n.practiceStartError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    // Stopped elsewhere (the Werk's row, another Werk).
    final running = ref.watch(metronomeControllerProvider.select((s) => s.running && s.song?.songId == widget.songId));
    if (_listening && !running) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _listening && !ref.read(metronomeControllerProvider).running) {
          setState(() => _listening = false);
        }
      });
    }
    final meter = _meter;
    final bpm = _bpm;

    return RdCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _Round(icon: Icons.remove, label: l10n.practiceSlower, onTap: () => _step(-1)),
              const SizedBox(width: 8),
              SizedBox(
                width: 84,
                child: TextField(
                  key: const Key('rd-work-edit-bpm'),
                  controller: _text,
                  focusNode: _focus,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
                  textAlign: TextAlign.center,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _commitText(),
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: p.text),
                  decoration: rdInputDecoration(p, l10n.practiceEditBpmHint).copyWith(
                    isDense: true,
                    hintStyle: TextStyle(fontSize: 15, color: p.text2),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _Round(icon: Icons.add, label: l10n.practiceFaster, onTap: () => _step(1)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  bpm == null
                      ? l10n.practiceBpm
                      : '${l10n.practiceBpm}\n${tempoMarking(bpm, _beat)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: RdType.meta(p, size: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(l10n.practiceTimeSignature, style: RdType.meta(p, size: 13)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in songMeters)
                RdChoiceChip(label: m.label, selected: m == meter, onTap: () => _set(meter: () => m)),
              RdChoiceChip(
                label: l10n.practiceMeterNone,
                selected: meter == null,
                onTap: () => _set(meter: () => null),
              ),
            ],
          ),
          if (meter != null && meter.beatOptions.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(l10n.practiceEditBeatReference, style: RdType.meta(p, size: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final b in meter.beatOptions)
                  RdChoiceChip(
                    label: metronomeBeatName(l10n, b),
                    selected: b == (_beat ?? meter.defaultBeat),
                    onTap: () => _set(beat: () => b),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: Tooltip(
                  message: l10n.practiceTapHint,
                  child: RdOutlineButton(
                    label: l10n.practiceTap,
                    icon: Icons.touch_app_outlined,
                    height: 48,
                    onPressed: _onTap,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: RdPrimaryButton(
                  key: const Key('rd-work-edit-listen'),
                  label: _listening ? l10n.practiceStop : l10n.practiceEditListen,
                  icon: _listening ? Icons.stop_rounded : Icons.play_arrow_rounded,
                  height: 48,
                  onPressed: bpm == null ? null : () => _listen(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Round extends StatelessWidget {
  const _Round({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return Tooltip(
      message: label,
      child: Material(
        color: p.soft,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: 44, height: 44, child: Icon(icon, color: p.softText, semanticLabel: label)),
        ),
      ),
    );
  }
}
