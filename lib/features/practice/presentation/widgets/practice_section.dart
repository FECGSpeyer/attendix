import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/design_theme.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/components/components.dart';
import '../../data/practice_settings.dart';
import '../../data/practice_visibility.dart';
import '../../data/tuner_providers.dart';
import 'tuner_sheets.dart';

/// One practice tool shown in "Üben".
class PracticeTool {
  const PracticeTool({required this.icon, required this.title, required this.subtitle, required this.route});

  final IconData icon;
  final String title;
  final String subtitle;
  final String route;
}

/// The practice tools available in this version of the app.
List<PracticeTool> practiceTools(AppLocalizations l10n, PracticeSettings s, {required String tunerInstrument}) => [
  PracticeTool(
    icon: Icons.timer_outlined,
    title: l10n.practiceMetronome,
    subtitle: l10n.practiceMetronomeLast(s.bpm, s.meter.label),
    route: RedesignRoutes.metronome,
  ),
  PracticeTool(
    icon: Icons.graphic_eq_outlined,
    title: l10n.practiceTuner,
    subtitle: l10n.practiceTunerLast(tunerInstrument, s.a4),
    route: RedesignRoutes.tuner,
  ),
];

/// Ich › "Üben": a tile per tool, shown when [practiceToolsVisibleProvider]
/// says so.
class PracticeSection extends ConsumerWidget {
  const PracticeSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(practiceToolsVisibleProvider)) return const SizedBox.shrink();
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final tools = practiceTools(
      l10n,
      ref.watch(practiceSettingsProvider),
      tunerInstrument: tunerInstrumentLabel(l10n, ref.watch(tunerInstrumentProvider), lang),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RdGroupLabel(l10n.practiceSection),
          // Both tiles as high as the taller one (a subtitle may wrap).
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < tools.length; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(child: _ToolTile(tool: tools[i])),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({required this.tool});

  final PracticeTool tool;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return RdCard(
      padding: const EdgeInsets.all(16),
      onTap: () => context.push(tool.route),
      child: Semantics(
        button: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: p.primary, borderRadius: BorderRadius.circular(12)),
              child: Icon(tool.icon, color: p.onPrimary, size: 26),
            ),
            const SizedBox(height: 12),
            Text(tool.title, style: RdType.section(p)),
            const SizedBox(height: 2),
            Text(tool.subtitle, style: RdType.meta(p, size: 13)),
          ],
        ),
      ),
    );
  }
}

/// "Automatisch", "Anzeigen", "Ausblenden".
String practiceModeName(AppLocalizations l10n, PracticeToolsMode mode) => switch (mode) {
  PracticeToolsMode.auto => l10n.practiceModeAuto,
  PracticeToolsMode.show => l10n.practiceModeShow,
  PracticeToolsMode.hide => l10n.practiceModeHide,
};

/// Ich › App › "Metronom & Stimmgerät": when "Üben" is shown.
Future<void> showPracticeModeSheet(BuildContext context, WidgetRef ref) {
  final l10n = context.l10n;
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    backgroundColor: context.rd.bg,
    builder:
        (sheet) => Consumer(
          builder: (sheet, ref, _) {
            final settings = ref.watch(practiceSettingsProvider);
            final plays = ref.watch(playsAnInstrumentProvider);
            String hint(PracticeToolsMode mode) => switch (mode) {
              PracticeToolsMode.auto => plays ? l10n.practiceModeAutoHintPlays : l10n.practiceModeAutoHintNot,
              PracticeToolsMode.show => l10n.practiceModeShowHint,
              PracticeToolsMode.hide => l10n.practiceModeHideHint,
            };
            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    RdGroupLabel(l10n.practiceSetting),
                    RdGroupedList(
                      children: [
                        for (final mode in PracticeToolsMode.values)
                          RdListRow(
                            title: practiceModeName(l10n, mode),
                            subtitle: hint(mode),
                            selected: mode == settings.mode,
                            showChevron: false,
                            trailing: mode == settings.mode ? Icon(Icons.check, color: sheet.rd.primary) : null,
                            onTap: () {
                              ref.read(practiceSettingsProvider.notifier).update(settings.copyWith(mode: mode));
                              Navigator.of(sheet).pop();
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
  );
}
