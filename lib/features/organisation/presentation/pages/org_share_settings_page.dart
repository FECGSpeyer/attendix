import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/org_area_providers.dart';
import '../../../../core/providers/organisation_providers.dart';
import '../../../../core/providers/tenant_providers.dart';
import '../../../../core/theme/design_theme.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/components/components.dart';
import '../../../../shared/widgets/components/split_view.dart' show RdManageBackLink;
import '../../../settings/presentation/widgets/manage/settings_sheets.dart' show RdListNote;
import '../../../today/presentation/widgets/today_common.dart' show RdInfoCard;

/// Gruppe › Organisation › „Übersicht der Organisation“: what this group
/// shows to the organisation leads (Bereich „Organisation“). The group as a
/// whole and each Termin-Art can be hidden; single Termine are switched in
/// the Termin itself.
class OrgShareSettingsPage extends ConsumerWidget {
  const OrgShareSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final settingsAsync = ref.watch(orgShareSettingsProvider);
    final org = ref.watch(currentOrganisationProvider).valueOrNull;
    final tenant = ref.watch(currentTenantProvider);
    final notifier = ref.read(orgShareNotifierProvider.notifier);

    Future<void> save(Future<bool> Function() action) async {
      final ok = await action();
      if (!ok && context.mounted) ToastHelper.showError(context, l10n.orgAreaShareSaveFailed);
    }

    final header = <Widget>[
      RdManageBackLink(
        label: l10n.orgTitle,
        onTap: () => context.canPop() ? context.pop() : context.go('/settings/org-settings'),
      ),
      const SizedBox(height: 4),
      Semantics(header: true, child: Text(l10n.orgAreaShareTitle, style: RdType.largeTitle(p))),
      const SizedBox(height: 8),
      if (org != null)
        Text(l10n.orgAreaShareIntro(org.name, tenant?.longName ?? tenant?.shortName ?? ''), style: RdType.meta(p)),
      const SizedBox(height: 18),
    ];

    return RdPage(
      children: [
        ...header,
        ...settingsAsync.when(
          loading: () => [RdInfoCard(text: l10n.redesignTodayLoading, loading: true)],
          error: (_, __) => [
            RdInfoCard(
              text: l10n.redesignTodayLoadFailed,
              icon: Icons.cloud_off_outlined,
              action: RdOutlineButton(
                label: l10n.redesignCommonRetry,
                onPressed: () => ref.invalidate(orgShareSettingsProvider),
              ),
            ),
          ],
          data: (settings) {
            if (settings == null) return const <Widget>[];
            return [
              RdGroupedList(children: [
                RdSwitchRow(
                  key: const Key('org-share-group'),
                  title: l10n.orgAreaShareGroup,
                  subtitle: l10n.orgAreaShareGroupHint,
                  value: settings.shareWithOrg,
                  onChanged: (v) => save(() => notifier.setShareWithOrg(v)),
                ),
              ]),
              if (settings.shareWithOrg && settings.types.isNotEmpty) ...[
                const SizedBox(height: 24),
                RdGroupLabel(l10n.orgAreaShareTypes),
                RdGroupedList(children: [
                  for (final t in settings.types)
                    RdSwitchRow(
                      key: Key('org-share-type-${t.id}'),
                      title: t.name,
                      subtitle: t.hideInOrg ? l10n.orgAreaShareTypeHidden : null,
                      value: !t.hideInOrg,
                      onChanged: (v) => save(() => notifier.setTypeHidden(t.id, !v)),
                    ),
                ]),
                RdListNote(l10n.orgAreaShareTypesHint),
              ],
              const SizedBox(height: 32),
            ];
          },
        ),
      ],
    );
  }
}
