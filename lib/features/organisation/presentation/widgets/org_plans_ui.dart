import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/supabase_config.dart' show currentAuthUserIdProvider;
import '../../../../core/providers/organisation_providers.dart';
import '../../../../core/providers/plan_providers.dart';
import '../../../../core/providers/tenant_providers.dart';
import '../../../../core/theme/design_theme.dart';
import '../../../../core/utils/event_list_utils.dart';
import '../../../../core/utils/plan_utils.dart';
import '../../../../data/models/plan/plan.dart' show PlanField, SharedPlan, isPlanPublished;
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/components/components.dart';
import '../../../../shared/widgets/components/split_view.dart' show RdSplitScope;
import '../../../planning/presentation/widgets/plan_widgets.dart' show showRdPlanSheet;
import '../../../settings/presentation/widgets/manage/manage_list.dart' show rdLoadedValue;
import '../../../today/presentation/widgets/today_common.dart' show RdEventDateBox, RdInfoCard;
import '../pages/org_plans_page.dart'
    show openOrgPlanEntry, openSharedPlanEntry, orgPlanDate, orgPlanPoints, orgPlanViewerPage, sharedPlanViewerPage;
import 'org_info_sheet.dart' show showRdOrgInfoSheet;

/// One ORG-Plan dated today, annotated with whether it is running right now.
class RdTodayOrgPlan {
  const RdTodayOrgPlan({
    required this.entry,
    required this.isLive,
    this.timeRange = '',
    this.currentItem,
  });

  final OrgPlanEntry entry;
  final bool isLive;
  final String timeRange;
  final String? currentItem;
}

/// One free / external [SharedPlan] dated today, annotated with whether it is
/// running right now.
class RdTodayFreePlan {
  const RdTodayFreePlan({
    required this.plan,
    required this.isLive,
    this.timeRange = '',
    this.currentItem,
  });

  final SharedPlan plan;
  final bool isLive;
  final String timeRange;
  final String? currentItem;
}

String _formatPlanTimeRange(String rawTime, List<PlanField> fields) {
  final startMin = PlanUtils.parseTimeToMinutes(rawTime);
  final totalMin = PlanUtils.totalMinutes(fields);
  if (startMin != null && fields.isNotEmpty && totalMin > 0) {
    return '${PlanUtils.formatMinutes(startMin)}–${PlanUtils.formatMinutes(startMin + totalMin)}';
  }
  return PlanUtils.formatTime(rawTime);
}

/// Splits the signed-in user's free / external plans (`orgId == null`) into
/// upcoming (today, future, or undated) and past (before today, newest first).
/// Plans with an `orgId` are excluded so they never duplicate the ORG section.
({List<SharedPlan> upcoming, List<SharedPlan> past}) splitMyFreePlans(
  List<SharedPlan> plans, {
  DateTime? now,
}) {
  final current = now ?? DateTime.now();
  final today = DateTime(current.year, current.month, current.day);
  final upcoming = <SharedPlan>[];
  final past = <SharedPlan>[];

  for (final plan in plans) {
    if (plan.orgId != null) continue;
    final d = DateTime.tryParse(plan.date ?? '');
    if (d == null) {
      upcoming.add(plan);
      continue;
    }
    final day = DateTime(d.year, d.month, d.day);
    if (day.isBefore(today)) {
      past.add(plan);
    } else {
      upcoming.add(plan);
    }
  }

  upcoming.sort((a, b) {
    final da = DateTime.tryParse(a.date ?? '');
    final db = DateTime.tryParse(b.date ?? '');
    if (da == null && db == null) return (a.planTitle ?? '').compareTo(b.planTitle ?? '');
    if (da == null) return 1;
    if (db == null) return -1;
    return da.compareTo(db);
  });
  past.sort((a, b) {
    final da = DateTime.tryParse(a.date ?? '');
    final db = DateTime.tryParse(b.date ?? '');
    if (da == null && db == null) return 0;
    if (da == null) return 1;
    if (db == null) return -1;
    return db.compareTo(da);
  });
  return (upcoming: upcoming, past: past);
}

/// Pure selector for today's own free / external plans (`orgId == null`) on
/// "Heute". Live plans come first, then by start time.
List<RdTodayFreePlan> rdTodayFreePlans(
  List<SharedPlan> plans, {
  DateTime? now,
}) {
  final current = now ?? DateTime.now();
  final today = DateTime(current.year, current.month, current.day);
  final result = <({RdTodayFreePlan item, int sortMin})>[];

  for (final sp in plans) {
    if (sp.orgId != null) continue;
    if (!isPlanPublished(sp)) continue;
    final d = DateTime.tryParse(sp.date ?? '');
    if (d == null) continue;
    final day = DateTime(d.year, d.month, d.day);
    if (day != today) continue;

    final time = sp.time ?? '';
    final startMin = PlanUtils.parseTimeToMinutes(time);
    final timeRange = _formatPlanTimeRange(time, sp.fields);
    final isLive = _isPlanLiveAt(day, time, sp.fields, current);
    final currentItem = isLive ? _currentItemName(day, time, sp.fields, current) : null;

    result.add((
      item: RdTodayFreePlan(
        plan: sp,
        isLive: isLive,
        timeRange: timeRange,
        currentItem: currentItem,
      ),
      sortMin: startMin ?? 9999,
    ));
  }

  result.sort((a, b) {
    if (a.item.isLive != b.item.isLive) return a.item.isLive ? -1 : 1;
    return a.sortMin.compareTo(b.sortMin);
  });
  return [for (final r in result) r.item];
}

/// Pure selector for the ORG-Plan card on "Heute": published ORG-Pläne dated
/// today that are either ad-hoc ORG-Pläne or belong to another group of the
/// organisation (own-group Termine already appear as the main Termin card).
/// Live plans come first, then by start time.
List<RdTodayOrgPlan> rdTodayOrgPlans(
  List<OrgPlanEntry> entries, {
  int? currentTenantId,
  DateTime? now,
}) {
  final current = now ?? DateTime.now();
  final today = DateTime(current.year, current.month, current.day);
  final result = <({RdTodayOrgPlan item, int sortMin})>[];

  for (final e in entries) {
    final plan = e.plan;
    if (!isPlanPublished(e.isAdHoc ? e.sharedPlan : e.attendance?.plan)) continue;
    // Own-group Termine are already represented on Heute as the primary card.
    if (!e.isAdHoc && currentTenantId != null && e.attendance?.tenantId == currentTenantId) {
      continue;
    }
    final d = e.dateTime;
    if (d == null) continue;
    final day = DateTime(d.year, d.month, d.day);
    if (day != today) continue;

    final startMin = PlanUtils.parseTimeToMinutes(plan.time);
    final timeRange = _formatPlanTimeRange(plan.time, plan.fields);
    final isLive = _isPlanLiveAt(day, plan.time, plan.fields, current);
    final currentItem = isLive ? _currentItemName(day, plan.time, plan.fields, current) : null;

    result.add((
      item: RdTodayOrgPlan(
        entry: e,
        isLive: isLive,
        timeRange: timeRange,
        currentItem: currentItem,
      ),
      sortMin: startMin ?? 9999,
    ));
  }

  result.sort((a, b) {
    if (a.item.isLive != b.item.isLive) return a.item.isLive ? -1 : 1;
    return a.sortMin.compareTo(b.sortMin);
  });
  return [for (final r in result) r.item];
}

bool _isPlanLiveAt(DateTime day, String time, List<PlanField> fields, DateTime now) {
  final startMin = PlanUtils.parseTimeToMinutes(time);
  if (startMin == null || fields.isEmpty) return false;
  final total = PlanUtils.totalMinutes(fields);
  if (total <= 0) return false;
  final start = DateTime(day.year, day.month, day.day).add(Duration(minutes: startMin));
  final end = start.add(Duration(minutes: total));
  return !now.isBefore(start.subtract(const Duration(minutes: 15))) && now.isBefore(end);
}

String? _currentItemName(DateTime day, String time, List<PlanField> fields, DateTime now) {
  final startMin = PlanUtils.parseTimeToMinutes(time);
  if (startMin == null || fields.isEmpty) return null;
  var cursor = DateTime(day.year, day.month, day.day).add(Duration(minutes: startMin));
  for (final f in fields) {
    final mins = PlanUtils.fieldMinutes(f);
    final end = cursor.add(Duration(minutes: mins));
    if (!now.isBefore(cursor) && now.isBefore(end)) {
      final name = f.name.trim();
      if (name.isNotEmpty) return name;
    }
    cursor = end;
  }
  return null;
}

/// Compact card(s) on "Heute" showing today's (or currently live) own free /
/// external plans AND today's ORG-Pläne of other groups / ad-hoc ORG-Pläne.
/// Renders nothing when there is no matching plan today.
class RdTodayOrgPlansCard extends ConsumerWidget {
  const RdTodayOrgPlansCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Use rdLoadedValue so a tenant or account switch never briefly displays
    // stale plans / edit actions from the previous tenant or account.
    final org = rdLoadedValue(ref.watch(currentOrganisationProvider));
    final orgEntries = org != null
        ? (rdLoadedValue(ref.watch(orgPlansProvider)) ?? const <OrgPlanEntry>[])
        : const <OrgPlanEntry>[];
    final tenantId = ref.watch(currentTenantIdProvider);
    final orgItems = org != null ? rdTodayOrgPlans(orgEntries, currentTenantId: tenantId) : const <RdTodayOrgPlan>[];

    final myPlans = rdLoadedValue(ref.watch(mySharedPlansProvider)) ?? const <SharedPlan>[];
    final freeItems = rdTodayFreePlans(myPlans);

    if (orgItems.isEmpty && freeItems.isEmpty) return const SizedBox.shrink();

    final p = context.rd;
    final l10n = context.l10n;
    final userId = ref.watch(currentAuthUserIdProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (freeItems.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: RdCard(
              key: const Key('rd-today-free-plans-card'),
              border: Border.all(color: p.primary.withValues(alpha: 0.35)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      RdEyebrow(
                        freeItems.any((i) => i.isLive)
                            ? l10n.rdOrgTodayFreeLiveEyebrow
                            : l10n.rdOrgTodayFreeEyebrow,
                      ),
                      RdPill(l10n.rdOrgPlansFreeBadge, icon: Icons.link),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < freeItems.length; i++) ...[
                    if (i > 0) Divider(height: 18, thickness: 1, color: p.line),
                    _TodayFreePlanTile(item: freeItems[i]),
                  ],
                ],
              ),
            ),
          ),
        if (org != null && orgItems.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: RdCard(
              key: const Key('rd-today-org-plans-card'),
              border: Border.all(color: p.primary.withValues(alpha: 0.35)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      RdEyebrow(
                        orgItems.any((i) => i.isLive)
                            ? l10n.rdOrgTodayLiveEyebrow
                            : l10n.rdOrgTodayEyebrow,
                      ),
                      RdOrgPill(
                        org.name,
                        compact: true,
                        showInfo: true,
                        tooltip: l10n.rdOrgInfoButtonTooltip,
                        onTap: () => showRdOrgInfoSheet(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < orgItems.length; i++) ...[
                    if (i > 0) Divider(height: 18, thickness: 1, color: p.line),
                    _TodayOrgPlanTile(
                      item: orgItems[i],
                      orgName: org.name,
                      canEditAdHoc: userId != null &&
                          orgItems[i].entry.sharedPlan?.creatorUserId == userId,
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Compact neutral origin tag used inside an ORG container (Heute ORG card or
/// Termine › Ablaufpläne), where the organisation itself is already named above.
Widget? _orgOriginPill(BuildContext context, OrgPlanEntry entry) {
  if (entry.isAdHoc) {
    final g = entry.groupName;
    return g != null && g.isNotEmpty ? RdPill(g, icon: Icons.groups_outlined) : null;
  }
  if (entry.tenantLabel.isNotEmpty) {
    return RdPill(entry.tenantLabel, icon: Icons.groups_outlined);
  }
  return null;
}

class _TodayFreePlanTile extends StatelessWidget {
  const _TodayFreePlanTile({required this.item});

  final RdTodayFreePlan item;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final sp = item.plan;
    final title = (sp.planTitle?.trim().isNotEmpty ?? false) ? sp.planTitle!.trim() : l10n.plansRunSheet;
    final meta = [
      if (item.timeRange.isNotEmpty) item.timeRange,
      if (item.currentItem != null) item.currentItem!,
      if (item.currentItem == null && sp.fields.isNotEmpty) orgPlanPoints(sp.fields.length),
    ].join(' · ');

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => openSharedPlanEntry(context, sp, backLabel: l10n.redesignTabToday),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (item.isLive) ...[
                        Semantics(
                          label: l10n.rdOrgTodayFreeLiveEyebrow,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(color: p.present, shape: BoxShape.circle),
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.text),
                        ),
                      ),
                    ],
                  ),
                  if (meta.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: RdType.meta(p, size: 13),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, size: 20, color: p.text2),
          ],
        ),
      ),
    );
  }
}

class _TodayOrgPlanTile extends StatelessWidget {
  const _TodayOrgPlanTile({
    required this.item,
    required this.orgName,
    required this.canEditAdHoc,
  });

  final RdTodayOrgPlan item;
  final String orgName;
  final bool canEditAdHoc;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final entry = item.entry;
    final origin = _orgOriginPill(context, entry);
    final meta = [
      if (item.timeRange.isNotEmpty) item.timeRange,
      if (item.currentItem != null) item.currentItem!,
      if (item.currentItem == null && entry.fieldCount > 0) orgPlanPoints(entry.fieldCount),
    ].join(' · ');

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => openOrgPlanEntry(
        context,
        entry,
        backLabel: l10n.redesignTabToday,
        orgName: orgName,
        canEditAdHoc: canEditAdHoc,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (item.isLive) ...[
                        Semantics(
                          label: l10n.rdOrgTodayLiveEyebrow,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(color: p.present, shape: BoxShape.circle),
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: Text(
                          entry.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.text),
                        ),
                      ),
                    ],
                  ),
                  if (origin != null) ...[
                    const SizedBox(height: 4),
                    origin,
                  ],
                  if (meta.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: RdType.meta(p, size: 13),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, size: 20, color: p.text2),
          ],
        ),
      ),
    );
  }
}

/// Content of the 3rd segment "Ablaufpläne" inside the Termine tab (for all
/// leads, with or without an organisation): unifies free / external ad-hoc
/// plans (`mySharedPlansProvider`) and organisation plans (`orgPlansProvider`).
class RdOrgPlansSegmentBody extends ConsumerWidget {
  const RdOrgPlansSegmentBody({super.key, required this.query});

  final String query;

  bool _matchesOrg(OrgPlanEntry e) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return e.title.toLowerCase().contains(q) || e.tenantLabel.toLowerCase().contains(q);
  }

  bool _matchesFree(SharedPlan p, AppLocalizations l10n) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final title = (p.planTitle?.trim().isNotEmpty ?? false) ? p.planTitle!.trim() : l10n.plansRunSheet;
    return title.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final orgAsync = ref.watch(currentOrganisationProvider);
    final org = rdLoadedValue(orgAsync);
    final orgLoading = orgAsync.isLoading && !orgAsync.isRefreshing;
    final userId = ref.watch(currentAuthUserIdProvider);

    final freeAsync = ref.watch(mySharedPlansProvider);
    final orgPlansAsync = org != null ? ref.watch(orgPlansProvider) : null;

    final freeLoaded = rdLoadedValue(freeAsync);
    final orgLoaded = orgPlansAsync == null ? null : rdLoadedValue(orgPlansAsync);

    final freeLoading = freeLoaded == null && !freeAsync.hasError;
    final orgPlansLoading = org != null && orgLoaded == null && !(orgPlansAsync?.hasError ?? false);
    if (orgLoading || freeLoading || orgPlansLoading) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: RdInfoCard(text: l10n.redesignTodayLoading, loading: true),
      );
    }

    final freeFailed = freeAsync.hasError && freeLoaded == null;
    final orgFailed = (orgAsync.hasError && org == null) ||
        (org != null && (orgPlansAsync?.hasError ?? false) && orgLoaded == null);
    if (freeFailed && (org == null || orgFailed)) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: RdInfoCard(
          text: l10n.redesignTodayLoadFailed,
          icon: Icons.error_outline,
          action: RdOutlineButton(
            label: l10n.redesignCommonRetry,
            onPressed: () {
              ref.invalidate(mySharedPlansProvider);
              if (orgAsync.hasError) ref.invalidate(currentOrganisationProvider);
              if (org != null) ref.invalidate(orgPlansProvider);
            },
          ),
        ),
      );
    }

    final freeSplit = splitMyFreePlans(freeLoaded ?? const <SharedPlan>[]);
    final freeUpcoming = freeSplit.upcoming.where((sp) => _matchesFree(sp, l10n)).toList();
    final freePast = freeSplit.past.where((sp) => _matchesFree(sp, l10n)).toList();

    final orgSplit = org != null && orgLoaded != null ? splitOrgPlanEntries(orgLoaded) : null;
    final orgUpcoming = orgSplit?.upcoming.where(_matchesOrg).toList() ?? const <OrgPlanEntry>[];
    final orgPast = orgSplit?.past.where(_matchesOrg).toList() ?? const <OrgPlanEntry>[];

    final pastCount = freePast.length + orgPast.length;
    final hasAnyUpcoming = freeUpcoming.isNotEmpty || orgUpcoming.isNotEmpty;
    final hasErrorBanner = freeFailed || orgFailed;

    // Wide screens: a tap shows the plan on the right instead of opening it.
    final split = RdSplitScope.of(context);
    final inSplit = split != null && !split.isDetail;
    final selectedKey = inSplit
        ? rdResolveSplitPlanKey(
            ref.watch(rdSplitPlanKeyProvider),
            free: freeSplit.upcoming,
            org: orgSplit?.upcoming ?? const <OrgPlanEntry>[],
          )
        : null;
    VoidCallback? choose(String key) =>
        inSplit ? () => ref.read(rdSplitPlanKeyProvider.notifier).state = key : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        if (freeFailed) ...[
          RdGroupLabel(l10n.rdOrgPlansFreeSection),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: RdInfoCard(
              key: const Key('rd-events-free-plans-error'),
              text: l10n.redesignTodayLoadFailed,
              icon: Icons.error_outline,
              action: RdOutlineButton(
                label: l10n.redesignCommonRetry,
                onPressed: () => ref.invalidate(mySharedPlansProvider),
              ),
            ),
          ),
        ] else if (freeUpcoming.isNotEmpty) ...[
          RdGroupLabel(l10n.rdOrgPlansFreeSection),
          for (final sp in freeUpcoming)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _FreePlanListCard(
                plan: sp,
                selected: selectedKey == rdFreePlanKey(sp),
                onChoose: choose(rdFreePlanKey(sp)),
              ),
            ),
        ],
        if (orgAsync.hasError && org == null) ...[
          if (freeUpcoming.isNotEmpty || freeFailed) const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: RdInfoCard(
              key: const Key('rd-events-org-error'),
              text: l10n.redesignTodayLoadFailed,
              icon: Icons.error_outline,
              action: RdOutlineButton(
                label: l10n.redesignCommonRetry,
                onPressed: () {
                  ref.invalidate(currentOrganisationProvider);
                  ref.invalidate(orgPlansProvider);
                },
              ),
            ),
          ),
        ] else if (org != null) ...[
          if (freeUpcoming.isNotEmpty || freeFailed) const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  button: true,
                  label: '${l10n.rdOrgPlansOrgSection(org.name)} – ${l10n.rdOrgInfoButtonTooltip}',
                  onTap: () => showRdOrgInfoSheet(context),
                  excludeSemantics: true,
                  child: InkWell(
                    key: const Key('rd-events-org-info'),
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => showRdOrgInfoSheet(context),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
                          child: Text.rich(
                            TextSpan(
                              text: '${l10n.rdOrgPlansOrgSection(org.name).toUpperCase()} ',
                              children: [
                                WidgetSpan(
                                  alignment: PlaceholderAlignment.middle,
                                  child: Icon(Icons.info_outline, size: 15, color: p.text2),
                                ),
                              ],
                            ),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                              color: p.text2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              RdTextLink(
                key: const Key('rd-events-org-plans-manage'),
                label: l10n.plansManage,
                onTap: () => context.push('/settings/org-plans'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (orgFailed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: RdInfoCard(
                key: const Key('rd-events-org-plans-error'),
                text: l10n.redesignTodayLoadFailed,
                icon: Icons.error_outline,
                action: RdOutlineButton(
                  label: l10n.redesignCommonRetry,
                  onPressed: () => ref.invalidate(orgPlansProvider),
                ),
              ),
            )
          else if (orgUpcoming.isEmpty && freeUpcoming.isNotEmpty && query.trim().isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: RdCard(
                child: Text(l10n.plansNoUpcomingOrgPlans, style: RdType.meta(p, size: 13.5)),
              ),
            )
          else
            for (final entry in orgUpcoming)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _OrgPlanListCard(
                  entry: entry,
                  orgName: org.name,
                  borderColor: p.primary.withValues(alpha: 0.28),
                  canEditAdHoc: userId != null && entry.sharedPlan?.creatorUserId == userId,
                  selected: selectedKey == rdOrgPlanKey(entry),
                  onChoose: choose(rdOrgPlanKey(entry)),
                ),
              ),
        ],
        if (!hasAnyUpcoming && !hasErrorBanner)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: RdInfoCard(
              text: query.trim().isNotEmpty
                  ? l10n.redesignEventsNoMatch
                  : (org != null ? l10n.plansNoUpcomingOrgPlans : l10n.rdOrgPlansEmptyAll),
              icon: Icons.event_note_outlined,
              action: query.trim().isEmpty
                  ? RdOutlineButton(
                      label: l10n.rdOrgPlansCreateAction,
                      onPressed: () => context.push('/settings/planung?new=1'),
                    )
                  : null,
            ),
          ),
        if (pastCount > 0) ...[
          const SizedBox(height: 6),
          RdGroupedList(
            children: [
              RdListRow(
                key: const Key('rd-events-plans-past'),
                leading: const RdRowIcon(Icons.history),
                title: l10n.rdOrgPlansPastRow,
                value: '$pastCount',
                onTap: () => _showPastPlansSheet(context, query: query),
              ),
            ],
          ),
        ],
      ],
    );
  }

  void _showPastPlansSheet(BuildContext context, {required String query}) {
    final l10n = context.l10n;
    showRdPlanSheet<void>(
      context,
      title: l10n.rdOrgPlansPastRow,
      builder: (ctx, pop) => [
        Consumer(
          builder: (context, ref, _) {
            final org = rdLoadedValue(ref.watch(currentOrganisationProvider));
            final userId = ref.watch(currentAuthUserIdProvider);
            final myPlans = rdLoadedValue(ref.watch(mySharedPlansProvider)) ?? const <SharedPlan>[];
            final orgEntries = org != null
                ? (rdLoadedValue(ref.watch(orgPlansProvider)) ?? const <OrgPlanEntry>[])
                : const <OrgPlanEntry>[];
            final freePast = splitMyFreePlans(myPlans).past.where((sp) => _matchesFree(sp, l10n)).toList();
            final orgPast = splitOrgPlanEntries(orgEntries).past.where(_matchesOrg).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (freePast.isNotEmpty) ...[
                  RdGroupLabel(l10n.rdOrgPlansFreeSection),
                  RdGroupedList(
                    children: [
                      for (final sp in freePast)
                        RdListRow(
                          leading: const RdRowIcon(Icons.history),
                          title: (sp.planTitle?.trim().isNotEmpty ?? false)
                              ? sp.planTitle!.trim()
                              : l10n.plansRunSheet,
                          subtitle: [
                            if ((sp.date ?? '').isNotEmpty) orgPlanDate(sp.date!),
                            if (sp.fields.isNotEmpty) orgPlanPoints(sp.fields.length),
                          ].join(' · '),
                          onTap: () => openSharedPlanEntry(
                            ctx,
                            sp,
                            backLabel: l10n.rdOrgPlanBackPlans,
                            onBeforeEdit: () => pop(null),
                          ),
                        ),
                    ],
                  ),
                ],
                if (orgPast.isNotEmpty) ...[
                  if (freePast.isNotEmpty) const SizedBox(height: 16),
                  if (org != null) RdGroupLabel(l10n.rdOrgPlansOrgSection(org.name)),
                  RdGroupedList(
                    children: [
                      for (final e in orgPast)
                        RdListRow(
                          leading: const RdRowIcon(Icons.history),
                          title: e.title,
                          subtitle: [
                            orgPlanDate(e.date),
                            if (e.tenantLabel.isNotEmpty) e.tenantLabel,
                          ].join(' · '),
                          onTap: () => openOrgPlanEntry(
                            ctx,
                            e,
                            backLabel: l10n.rdOrgPlanBackPlans,
                            orgName: org?.name,
                            canEditAdHoc: userId != null && e.sharedPlan?.creatorUserId == userId,
                            onBeforeEdit: () => pop(null),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _FreePlanListCard extends StatelessWidget {
  const _FreePlanListCard({required this.plan, this.selected = false, this.onChoose});

  final SharedPlan plan;

  /// Shown on the right of the split (wide screens).
  final bool selected;

  /// Wide screens: shows the plan on the right instead of opening it.
  final VoidCallback? onChoose;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final dateStr = plan.date ?? '';
    final today = dateStr.isNotEmpty && EventListUtils.isRunning(dateStr, null);
    final title = (plan.planTitle?.trim().isNotEmpty ?? false) ? plan.planTitle!.trim() : l10n.plansRunSheet;
    final timeRange = _formatPlanTimeRange(plan.time ?? '', plan.fields);
    final meta = [
      if (dateStr.isEmpty) l10n.rdOrgPlansNoDate,
      if (timeRange.isNotEmpty) timeRange,
      if (plan.fields.isNotEmpty) orgPlanPoints(plan.fields.length),
    ].join(' · ');

    return RdCard(
      key: ValueKey('rd-free-plan-${plan.id}'),
      padding: const EdgeInsets.all(14),
      border: selected ? Border.all(color: p.primary, width: 2) : null,
      onTap: onChoose ?? () => openSharedPlanEntry(context, plan, backLabel: l10n.rdOrgPlanBackPlans),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (dateStr.isEmpty)
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: p.soft, borderRadius: BorderRadius.circular(10)),
              alignment: Alignment.center,
              child: Icon(Icons.edit_note, color: p.softText),
            )
          else
            RdEventDateBox(date: dateStr, highlight: today),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.text),
                ),
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(meta, style: RdType.meta(p, size: 13)),
                ],
                const SizedBox(height: 5),
                RdPill(l10n.rdOrgPlansShareableBadge, icon: Icons.link),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.chevron_right, size: 20, color: p.text2),
        ],
      ),
    );
  }
}

class _OrgPlanListCard extends StatelessWidget {
  const _OrgPlanListCard({
    required this.entry,
    required this.orgName,
    required this.borderColor,
    required this.canEditAdHoc,
    this.selected = false,
    this.onChoose,
  });

  final OrgPlanEntry entry;
  final String? orgName;
  final Color borderColor;
  final bool canEditAdHoc;

  /// Shown on the right of the split (wide screens).
  final bool selected;

  /// Wide screens: shows the plan on the right instead of opening it.
  final VoidCallback? onChoose;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final today = EventListUtils.isRunning(entry.date, entry.attendance?.durationDays);
    final timeRange = _formatPlanTimeRange(entry.plan.time, entry.plan.fields);
    final origin = _orgOriginPill(context, entry);
    final meta = [
      if (timeRange.isNotEmpty) timeRange,
      if (entry.fieldCount > 0) orgPlanPoints(entry.fieldCount),
    ].join(' · ');

    return RdCard(
      padding: const EdgeInsets.all(14),
      border: selected ? Border.all(color: p.primary, width: 2) : Border.all(color: borderColor),
      onTap: onChoose ??
          () => openOrgPlanEntry(
                context,
                entry,
                backLabel: l10n.rdOrgPlanBackPlans,
                orgName: orgName,
                canEditAdHoc: canEditAdHoc,
              ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (entry.isAdHoc && entry.date.isEmpty)
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: p.soft, borderRadius: BorderRadius.circular(10)),
              alignment: Alignment.center,
              child: Icon(Icons.edit_note, color: p.softText),
            )
          else
            RdEventDateBox(
              date: entry.date,
              durationDays: entry.attendance?.durationDays,
              highlight: today,
            ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.text),
                ),
                if (origin != null) ...[
                  const SizedBox(height: 5),
                  origin,
                ],
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(meta, style: RdType.meta(p, size: 13)),
                ],
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.chevron_right, size: 20, color: p.text2),
        ],
      ),
    );
  }
}

/// Wide screens: the Ablaufplan chosen in the list on the left (see
/// [rdFreePlanKey], [rdOrgPlanKey]); null until one is tapped, then the
/// first upcoming plan is shown ([rdResolveSplitPlanKey]).
final rdSplitPlanKeyProvider = StateProvider.autoDispose<String?>((ref) => null);

/// Key of a free / external plan in [rdSplitPlanKeyProvider].
String rdFreePlanKey(SharedPlan plan) => 'free:${plan.id}';

/// Key of an org plan in [rdSplitPlanKeyProvider].
String rdOrgPlanKey(OrgPlanEntry entry) => entry.sharedPlan != null
    ? 'shared:${entry.sharedPlan!.id}'
    : 'attendance:${entry.attendance?.id}:${entry.date}';

/// The plan shown on the right: [chosen] while it is still upcoming,
/// otherwise the first upcoming plan in the order of the list (free plans,
/// then org plans). Null without upcoming plans.
String? rdResolveSplitPlanKey(
  String? chosen, {
  required List<SharedPlan> free,
  required List<OrgPlanEntry> org,
}) {
  final keys = [for (final sp in free) rdFreePlanKey(sp), for (final e in org) rdOrgPlanKey(e)];
  if (chosen != null && keys.contains(chosen)) return chosen;
  return keys.firstOrNull;
}

/// Wide screens: right column of "Termine" › "Ablaufpläne". Shows the chosen
/// (or first upcoming) plan in the read/live view, like a Termin next to
/// "Kommend"; without upcoming plans a hint.
class RdSplitPlanDetail extends ConsumerWidget {
  const RdSplitPlanDetail({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final orgAsync = ref.watch(currentOrganisationProvider);
    final org = rdLoadedValue(orgAsync);
    final freeAsync = ref.watch(mySharedPlansProvider);
    final orgPlansAsync = org != null ? ref.watch(orgPlansProvider) : null;
    final freeLoaded = rdLoadedValue(freeAsync);
    final orgLoaded = orgPlansAsync == null ? null : rdLoadedValue(orgPlansAsync);
    final loading = (orgAsync.isLoading && !orgAsync.isRefreshing) ||
        (freeLoaded == null && !freeAsync.hasError) ||
        (org != null && orgLoaded == null && !(orgPlansAsync?.hasError ?? false));
    if (loading) {
      return RdPage(children: [RdInfoCard(text: l10n.redesignTodayLoading, loading: true)]);
    }
    final free = splitMyFreePlans(freeLoaded ?? const <SharedPlan>[]).upcoming;
    final orgEntries = org != null && orgLoaded != null
        ? splitOrgPlanEntries(orgLoaded).upcoming
        : const <OrgPlanEntry>[];
    final key = rdResolveSplitPlanKey(ref.watch(rdSplitPlanKeyProvider), free: free, org: orgEntries);
    final sharedPlan = free.where((sp) => rdFreePlanKey(sp) == key).firstOrNull;
    if (sharedPlan != null) {
      return sharedPlanViewerPage(context, sharedPlan, key: ValueKey('rd-split-plan-$key'));
    }
    final entry = orgEntries.where((e) => rdOrgPlanKey(e) == key).firstOrNull;
    if (entry != null) {
      final userId = ref.watch(currentAuthUserIdProvider);
      return orgPlanViewerPage(
        context,
        entry,
        key: ValueKey('rd-split-plan-$key'),
        orgName: org?.name,
        canEditAdHoc: userId != null && entry.sharedPlan?.creatorUserId == userId,
      );
    }
    return RdPage(
      children: [RdInfoCard(text: l10n.redesignSplitPlansEmpty, icon: Icons.event_note_outlined)],
    );
  }
}

/// "+" of Termine while the segment "Ablaufpläne" is open: opens a fresh
/// ad-hoc Ablaufplan (free/external by default, optionally shareable to the
/// organisation inside the editor).
class RdOrgPlanAddButton extends StatelessWidget {
  const RdOrgPlanAddButton({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    void open() => context.push('/settings/planung?new=1');
    return compact
        ? SizedBox.square(
            dimension: 44,
            child: IconButton.filled(
              key: const Key('rd-org-plans-add'),
              tooltip: l10n.rdOrgPlansCreateAction,
              onPressed: open,
              style: IconButton.styleFrom(backgroundColor: p.primary, foregroundColor: p.onPrimary),
              icon: const Icon(Icons.add),
            ),
          )
        : FloatingActionButton(
            key: const Key('rd-org-plans-add'),
            heroTag: null,
            backgroundColor: p.primary,
            foregroundColor: p.onPrimary,
            elevation: 2,
            tooltip: l10n.rdOrgPlansCreateAction,
            onPressed: open,
            child: const Icon(Icons.add),
          );
  }
}
