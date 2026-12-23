import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/logic/words.dart';
import '../../core/providers/organisation_providers.dart';
import '../../core/providers/tenant_providers.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/design_theme.dart';
import '../../l10n/l10n.dart';
import '../../features/settings/data/manage_logic.dart';
import '../../features/settings/presentation/widgets/manage/manage_entries.dart';
import '../../features/practice/data/practice_visibility.dart' show practiceToolsVisibleProvider;
import '../widgets/components/desktop.dart';
import '../widgets/components/group_switch.dart';
import '../widgets/components/components.dart';
import 'destinations.dart';
import 'app_shell.dart';

/// Entries of the desktop sidebar beside the tabs: the most used pages of
/// the Verwaltung for leads, Team and Hilfe from "Mehr".
enum RdSideExtra { stats, messages, orgPlans, manage, team, metronome, tuner, help }

const _helpRoute = '/settings/help';
/// Team pages: the team organisation and its tasks, topics and protocols.
const _teamRoots = [
  '/settings/team-organization',
  '/settings/tasks',
  '/settings/agenda-items',
  '/settings/protocol',
];

/// Pages opened from Mitteilungen (a sent Mitteilung, automatic ones).
const _messageRoots = ['/messages', '/settings/auto-messages'];

/// Pages opened from Ablaufpläne / Org-Pläne in the sidebar.
const _orgPlansRoots = ['/settings/org-plans', '/settings/planung', '/org-plans-tab'];

/// The extra entry [location] belongs to, null when a tab is selected.
/// [manage]/[team]: whether the sidebar shows those entries.
RdSideExtra? rdSideExtraFor(String location, {required bool manage, required bool team}) {
  bool under(String root) => location == root || location.startsWith('$root/');
  if (team && _teamRoots.any(under)) return RdSideExtra.team;
  if (manage && _messageRoots.any(under)) return RdSideExtra.messages;
  if (manage && _orgPlansRoots.any(under)) return RdSideExtra.orgPlans;
  if (manage && rdIsManageLocation(location)) {
    if (under(RedesignRoutes.stats)) return RdSideExtra.stats;
    if (under(RedesignRoutes.messages) || under(RedesignRoutes.compose)) {
      return RdSideExtra.messages;
    }
    return RdSideExtra.manage;
  }
  if (under(_helpRoute)) return RdSideExtra.help;
  if (under(RedesignRoutes.metronome)) return RdSideExtra.metronome;
  if (under(RedesignRoutes.tuner)) return RdSideExtra.tuner;
  return null;
}

/// Sidebar of the desktop layout (like the old Ionic menu): the group as a
/// card on top, below it the entries in sections (Übersicht, Leitung,
/// Persönlich).
class RdSidebar extends ConsumerWidget {
  const RdSidebar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    required this.onOpen,
    this.badges = const {},
  });

  final List<RdDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  /// Opens a route of an extra entry (leave guards first).
  final ValueChanged<String> onOpen;
  final Map<RdTab, int> badges;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final access = ref.watch(rdManageAccessProvider);
    // "Verwaltung" for Dirigent and Verantwortliche (`rdShowsManage`).
    final showManage = rdShowsManage(access);
    final showTeam = access.showTeam;
    final location = rdShownLocation(context);
    final tabQuery = GoRouter.maybeOf(context) != null
        ? GoRouterState.of(context).uri.queryParameters['tab']
        : null;
    final extra = showManage && location == RedesignRoutes.events && (tabQuery == 'plans' || tabQuery == 'org')
        ? RdSideExtra.orgPlans
        : rdSideExtraFor(location, manage: showManage, team: showTeam);

    Widget tab(int i) {
      final d = destinations[i];
      final selected = extra == null && i == selectedIndex;
      return _SidebarItem(
        icon: selected ? d.selectedIcon : d.icon,
        label: RdShell.labelOf(l10n, d.tab),
        selected: selected,
        badge: badges[d.tab] ?? 0,
        onTap: () => onSelected(i),
      );
    }

    Widget item(RdSideExtra e, IconData icon, IconData selectedIcon, String label, String route) {
      final selected = extra == e;
      return _SidebarItem(
        icon: selected ? selectedIcon : icon,
        label: label,
        selected: selected,
        onTap: () => onOpen(route),
      );
    }

    final meIndex = destinations.indexWhere((d) => d.tab == RdTab.me);
    final tabs = [
      for (var i = 0; i < destinations.length; i++)
        if (i != meIndex) tab(i),
    ];

    return Container(
      width: rdSidebarWidth,
      decoration: BoxDecoration(color: p.surface, border: Border(right: BorderSide(color: p.line))),
      child: SafeArea(
        right: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(padding: EdgeInsets.fromLTRB(12, 16, 12, 4), child: _GroupCard()),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                children: [
                  _SectionLabel(l10n.rdSidebarOverview),
                  ...tabs,
                  if (showManage) ...[
                    _SectionLabel(l10n.rdSidebarLead),
                    item(
                      RdSideExtra.stats,
                      Icons.insert_chart_outlined,
                      Icons.insert_chart,
                      l10n.redesignStatsTitle,
                      RedesignRoutes.stats,
                    ),
                    item(
                      RdSideExtra.messages,
                      Icons.campaign_outlined,
                      Icons.campaign,
                      l10n.settingsAnnouncements,
                      RedesignRoutes.messages,
                    ),
                    item(
                      RdSideExtra.orgPlans,
                      Icons.event_note_outlined,
                      Icons.event_note,
                      l10n.rdOrgEventsTabPlans,
                      '${RedesignRoutes.events}?tab=plans',
                    ),
                    item(
                      RdSideExtra.manage,
                      Icons.tune,
                      Icons.tune,
                      l10n.rdWordsMyGroup(ref.watch(rdGroupKindProvider)),
                      RedesignRoutes.manage,
                    ),
                  ],
                  _SectionLabel(l10n.rdSidebarPersonal),
                  if (meIndex >= 0) tab(meIndex),
                  if (showTeam)
                    item(
                      RdSideExtra.team,
                      Icons.supervised_user_circle_outlined,
                      Icons.supervised_user_circle,
                      l10n.rdAdminTeam,
                      rdTeamRoute,
                    ),
                  // Üben: only for people who play an instrument (or chose it).
                  if (ref.watch(practiceToolsVisibleProvider)) ...[
                    item(
                      RdSideExtra.metronome,
                      Icons.timer_outlined,
                      Icons.timer,
                      l10n.practiceMetronome,
                      RedesignRoutes.metronome,
                    ),
                    item(
                      RdSideExtra.tuner,
                      Icons.graphic_eq_outlined,
                      Icons.graphic_eq,
                      l10n.practiceTuner,
                      RedesignRoutes.tuner,
                    ),
                  ],
                  item(RdSideExtra.help, Icons.help_outline, Icons.help, l10n.settingsHelp, _helpRoute),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The current group as a card: initials, name, number of groups; a tap
/// opens the group switch.
class _GroupCard extends ConsumerWidget {
  const _GroupCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final tenant = ref.watch(currentTenantProvider);
    final org = ref.watch(currentOrganisationProvider).valueOrNull;
    final name = tenant?.longName.isNotEmpty == true ? tenant!.longName : (tenant?.shortName ?? '');
    final count = ref.watch(userTenantsProvider).valueOrNull?.length ?? 0;
    final sub = org != null && org.name.isNotEmpty
        ? l10n.rdOrgInOrgSubtitle(org.name)
        : (count > 1 ? l10n.rdSidebarGroupsCount(count) : '');

    return Semantics(
      button: true,
      label: count > 1
          ? '${l10n.redesignGroupsSwitchHint(name)}. ${l10n.rdSidebarGroupsCount(count)}'
          : l10n.redesignGroupsSwitchHint(name),
      excludeSemantics: true,
      child: Material(
        color: p.bg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: p.line)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => showRdGroupSwitchSheet(context),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                RdInitials(
                  rdInitialsOf(tenant?.shortName.isNotEmpty == true ? tenant!.shortName : name),
                  size: 40,
                  square: true,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 15, height: 1.2, fontWeight: FontWeight.w700, color: p.text),
                      ),
                      if (sub.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12.5, color: p.text2),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.expand_more, size: 20, color: p.text2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Small uppercase heading of a sidebar section.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 20, 12, 6),
        child: Text(
          text.toUpperCase(),
          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 0.8, color: p.text2),
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? p.soft : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onTap,
            child: SizedBox(
              height: 42,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Icon(icon, size: 20, color: selected ? p.softText : p.text2),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? p.softText : p.text,
                        ),
                      ),
                    ),
                    if (badge > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                        decoration: BoxDecoration(color: p.absent, borderRadius: BorderRadius.circular(999)),
                        child: Text(
                          '$badge',
                          semanticsLabel: context.l10n.rdAdminPendingBadge(badge),
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.onStatus),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
