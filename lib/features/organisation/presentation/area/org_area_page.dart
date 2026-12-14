import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/enums.dart' show Role;
import '../../../../core/providers/org_area_providers.dart';
import '../../../../core/services/native/native_file_service.dart';
import '../../../../core/services/org_calendar_pdf.dart';
import '../../../../core/services/pdf_branding.dart';
import '../../../../core/theme/design_theme.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../data/models/org_area/org_area.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/adaptive/app_dialog.dart' show showAppConfirm;
import '../../../../shared/widgets/components/components.dart';
import '../../../../shared/widgets/components/group_switch.dart' show showRdGroupSwitchSheet;
import '../../../profile/presentation/widgets/profile_helpers.dart' show profileRoleName;
import 'org_area_common.dart';

part 'org_area_today.dart';
part 'org_area_events.dart';
part 'org_area_groups.dart';
part 'org_area_export.dart';

/// Tabs of the Bereich „Organisation“.
enum OrgAreaTab { today, events, groups, export }

/// Bereich „Organisation“ (`/organisation/:orgId`): read-only overview for
/// organisation leads over all groups of the organisation, chosen in
/// „Meine Gruppen“ next to the groups. It has no current group: everything
/// is loaded through the organisation RPCs (supabase/sql/org_area.sql).
class OrgAreaPage extends ConsumerStatefulWidget {
  const OrgAreaPage({super.key, required this.orgId, this.initialTab = OrgAreaTab.today});

  final int orgId;
  final OrgAreaTab initialTab;

  /// Route of the area, optionally on [tab].
  static String location(int orgId, [OrgAreaTab? tab]) =>
      tab == null || tab == OrgAreaTab.today ? '/organisation/$orgId' : '/organisation/$orgId?tab=${tab.name}';

  static OrgAreaTab tabFromQuery(String? value) =>
      OrgAreaTab.values.where((t) => t.name == value).firstOrNull ?? OrgAreaTab.today;

  @override
  ConsumerState<OrgAreaPage> createState() => _OrgAreaPageState();
}

class _OrgAreaPageState extends ConsumerState<OrgAreaPage> {
  late OrgAreaTab _tab = widget.initialTab;

  /// Group filter shared by the Termine tab (null = all groups).
  int? _groupFilter;

  void _select(OrgAreaTab tab) => setState(() => _tab = tab);

  void _showGroupEvents(int groupId) => setState(() {
        _groupFilter = groupId;
        _tab = OrgAreaTab.events;
      });

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final orgAsync = ref.watch(adminOrgByIdProvider(widget.orgId));
    final org = orgAsync.valueOrNull;

    if (org == null) {
      return RdPage(children: [
        const SizedBox(height: 12),
        if (orgAsync.isLoading)
          OrgAreaInfo(text: l10n.redesignTodayLoading, loading: true)
        else ...[
          Semantics(header: true, child: Text(l10n.orgAreaNoAccessTitle, style: RdType.title(p))),
          const SizedBox(height: 12),
          OrgAreaInfo(text: l10n.orgAreaNoAccess),
          const SizedBox(height: 16),
          RdPrimaryButton(label: l10n.orgAreaBackToGroups, onPressed: () => context.go('/tenants')),
        ],
      ]);
    }

    final pages = <OrgAreaTab, Widget>{
      OrgAreaTab.today: _OrgAreaToday(org: org, onOpenEvents: () => _select(OrgAreaTab.events)),
      OrgAreaTab.events: _OrgAreaEvents(
        org: org,
        groupFilter: _groupFilter,
        onGroupFilter: (id) => setState(() => _groupFilter = id),
      ),
      OrgAreaTab.groups: _OrgAreaGroups(org: org, onShowGroupEvents: _showGroupEvents),
      OrgAreaTab.export: _OrgAreaExport(org: org),
    };

    return Scaffold(
      backgroundColor: p.bg,
      body: IndexedStack(
        index: _tab.index,
        children: [for (final t in OrgAreaTab.values) pages[t]!],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(color: p.surface, border: Border(top: BorderSide(color: p.line))),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.15,
          child: NavigationBarTheme(
            data: NavigationBarThemeData(
              backgroundColor: p.surface,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              height: 62,
              indicatorColor: p.soft,
              indicatorShape: const StadiumBorder(),
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
                    size: 22,
                    color: states.contains(WidgetState.selected) ? p.softText : p.text2,
                  )),
              labelTextStyle: WidgetStateProperty.resolveWith((states) {
                final on = states.contains(WidgetState.selected);
                return TextStyle(fontSize: 11, fontWeight: on ? FontWeight.w700 : FontWeight.w500, color: on ? p.softText : p.text2);
              }),
            ),
            child: NavigationBar(
              key: const Key('org-area-tabs'),
              selectedIndex: _tab.index,
              onDestinationSelected: (i) => _select(OrgAreaTab.values[i]),
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.home_outlined),
                  selectedIcon: const Icon(Icons.home),
                  label: l10n.orgAreaTabToday,
                  tooltip: '',
                ),
                NavigationDestination(
                  icon: const Icon(Icons.calendar_today_outlined),
                  selectedIcon: const Icon(Icons.calendar_today),
                  label: l10n.orgAreaTabEvents,
                  tooltip: '',
                ),
                NavigationDestination(
                  icon: const Icon(Icons.groups_outlined),
                  selectedIcon: const Icon(Icons.groups),
                  label: l10n.orgAreaTabGroups,
                  tooltip: '',
                ),
                NavigationDestination(
                  icon: const Icon(Icons.file_download_outlined),
                  selectedIcon: const Icon(Icons.file_download),
                  label: l10n.orgAreaTabExport,
                  tooltip: '',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Organisation chip at the top of every tab: opens „Meine Gruppen“ to go
/// back to a group.
class _OrgAreaHeader extends StatelessWidget {
  const _OrgAreaHeader({required this.org, required this.title});

  final OrgAreaOrg org;
  final String title;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: true,
          label: l10n.orgAreaSwitchHint(org.name),
          excludeSemantics: true,
          child: Material(
            color: p.surface,
            shape: const StadiumBorder(),
            child: InkWell(
              key: const Key('org-area-switch'),
              customBorder: const StadiumBorder(),
              onTap: () => showRdGroupSwitchSheet(context),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 40),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(color: p.text, borderRadius: BorderRadius.circular(6)),
                        child: Icon(Icons.hub_outlined, size: 15, color: p.bg),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          org.name,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.text),
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(Icons.keyboard_arrow_down, size: 18, color: p.text),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Semantics(header: true, child: Text(title, style: RdType.largeTitle(p))),
        const SizedBox(height: 14),
      ],
    );
  }
}

/// Groups of the organisation, or an empty list while they load.
List<OrgAreaGroup> _groupsOf(WidgetRef ref, int orgId) =>
    ref.watch(orgAreaGroupsProvider(orgId)).valueOrNull ?? const <OrgAreaGroup>[];

DateTime _today() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}
