part of 'org_area_page.dart';

enum _GroupsView { groups, members }

/// Tab „Gruppen“: groups of the organisation with members and next Termin,
/// the member list of all groups and the organisation leads.
class _OrgAreaGroups extends ConsumerStatefulWidget {
  const _OrgAreaGroups({required this.org, required this.onShowGroupEvents});

  final OrgAreaOrg org;
  final ValueChanged<int> onShowGroupEvents;

  @override
  ConsumerState<_OrgAreaGroups> createState() => _OrgAreaGroupsState();
}

class _OrgAreaGroupsState extends ConsumerState<_OrgAreaGroups> {
  _GroupsView _view = _GroupsView.groups;
  final _search = TextEditingController();
  int? _memberGroup;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final orgId = widget.org.id;

    Future<void> refresh() async {
      ref.invalidate(orgAreaGroupsProvider(orgId));
      ref.invalidate(orgAreaMembersProvider(orgId));
      await ref.read(orgAreaGroupsProvider(orgId).future).catchError((_) => const <OrgAreaGroup>[]);
    }

    return RdPage(
      onRefresh: refresh,
      children: [
        _OrgAreaHeader(org: widget.org, title: l10n.orgAreaTabGroups),
        RdSegmented<_GroupsView>(
          key: const Key('org-area-groups-view'),
          values: _GroupsView.values,
          selected: _view,
          labelOf: (v) => v == _GroupsView.groups ? l10n.orgAreaTabGroups : l10n.orgAreaMembers,
          onChanged: (v) => setState(() => _view = v),
        ),
        const SizedBox(height: 14),
        if (_view == _GroupsView.groups) ..._groups(context, refresh) else ..._members(context, refresh),
      ],
    );
  }

  List<Widget> _groups(BuildContext context, Future<void> Function() refresh) {
    final p = context.rd;
    final l10n = context.l10n;
    final orgId = widget.org.id;
    final groupsAsync = ref.watch(orgAreaGroupsProvider(orgId));
    final today = _today();
    final next = ref
            .watch(orgAreaEventsProvider((orgId: orgId, from: today, to: today.add(const Duration(days: 90)))))
            .valueOrNull ??
        const <OrgAreaEvent>[];

    return groupsAsync.when(
      loading: () => [OrgAreaInfo(text: l10n.redesignTodayLoading, loading: true)],
      error: (_, __) => [OrgAreaInfo(text: l10n.redesignTodayLoadFailed, onRetry: refresh)],
      data: (groups) {
        final persons = ref.watch(orgAreaMembersProvider(orgId)).valueOrNull;
        return [
          Text(
            persons == null
                ? l10n.orgAreaGroupsCount(groups.length)
                : l10n.orgAreaGroupsSummary(groups.length, persons.length),
            style: RdType.meta(p),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(builder: (context, c) {
            final columns = c.maxWidth >= 560 ? 3 : 2;
            const gap = 12.0;
            final width = (c.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final g in groups)
                  SizedBox(
                    width: width,
                    child: _GroupTile(
                      group: g,
                      next: next.where((e) => e.tenantId == g.id).firstOrNull,
                      onTap: g.shares ? () => widget.onShowGroupEvents(g.id) : null,
                    ),
                  ),
              ],
            );
          }),
          const SizedBox(height: 24),
          RdGroupLabel(l10n.orgAreaLeads),
          RdGroupedList(children: [
            RdListRow(
              key: const Key('org-area-leads'),
              leading: const RdRowIcon(Icons.admin_panel_settings_outlined),
              title: l10n.orgAreaLeadsManage,
              subtitle: l10n.orgAreaLeadsHint,
              onTap: () => _showLeadsSheet(context, widget.org),
            ),
            if (groups.isNotEmpty)
              RdListRow(
                key: const Key('org-area-manage-groups'),
                leading: const RdRowIcon(Icons.groups_outlined),
                title: l10n.orgAreaGroupsManage,
                subtitle: l10n.orgAreaGroupsManageHint,
                onTap: () => _showGroupsSheet(context, widget.org),
              ),
          ]),
          const SizedBox(height: 32),
        ];
      },
    );
  }

  List<Widget> _members(BuildContext context, Future<void> Function() refresh) {
    final p = context.rd;
    final l10n = context.l10n;
    final orgId = widget.org.id;
    final groups = _groupsOf(ref, orgId);
    final personsAsync = ref.watch(orgAreaMembersProvider(orgId));
    final query = _search.text.trim().toLowerCase();

    return [
      TextField(
        key: const Key('org-area-member-search'),
        controller: _search,
        onChanged: (_) => setState(() {}),
        textInputAction: TextInputAction.search,
        style: TextStyle(fontSize: 16, color: p.text),
        decoration: InputDecoration(
          hintText: l10n.orgAreaMemberSearch,
          prefixIcon: Icon(Icons.search, color: p.text2),
          filled: true,
          fillColor: p.surface,
          isDense: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        ),
      ),
      const SizedBox(height: 12),
      if (groups.length > 1) ...[
        RdChipScroller(children: [
          RdChoiceChip(
            label: l10n.orgAreaAllGroups,
            selected: _memberGroup == null,
            onTap: () => setState(() => _memberGroup = null),
          ),
          for (final g in groups.where((g) => g.shares)) ...[
            const SizedBox(width: 8),
            RdChoiceChip(
              label: g.name,
              selected: _memberGroup == g.id,
              onTap: () => setState(() => _memberGroup = _memberGroup == g.id ? null : g.id),
            ),
          ],
        ]),
        const SizedBox(height: 12),
      ],
      ...personsAsync.when(
        loading: () => [OrgAreaInfo(text: l10n.redesignTodayLoading, loading: true)],
        error: (_, __) => [OrgAreaInfo(text: l10n.redesignTodayLoadFailed, onRetry: refresh)],
        data: (persons) {
          final shown = persons.where((person) {
            if (_memberGroup != null && !person.tenantIds.contains(_memberGroup)) return false;
            if (query.isEmpty) return true;
            return person.name.toLowerCase().contains(query);
          }).toList();
          return [
            RdGroupLabel(l10n.orgAreaPersonsCount(shown.length)),
            if (shown.isEmpty)
              OrgAreaInfo(text: l10n.orgAreaMembersNone)
            else
              RdGroupedList(children: [
                for (final person in shown.take(300))
                  _PersonRow(
                    person: person,
                    groups: groups,
                    onTap: () => _showPersonSheet(context, widget.org, person, groups),
                  ),
              ]),
            if (shown.length > 300) ...[
              const SizedBox(height: 8),
              Text(l10n.orgAreaMembersMore(shown.length - 300), style: RdType.meta(p, size: 13)),
            ],
            const SizedBox(height: 8),
            Text(l10n.orgAreaMembersPrivacy, style: RdType.meta(p, size: 13)),
            const SizedBox(height: 32),
          ];
        },
      ),
    ];
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({required this.group, required this.next, required this.onTap});

  final OrgAreaGroup group;
  final OrgAreaEvent? next;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final color = orgAreaGroupColor(group.colorIndex);
    final nextText = !group.shares
        ? l10n.orgAreaGroupNotShared
        : next == null
            ? l10n.orgAreaGroupNoNext
            : '${orgAreaShortDay(next!.date)} · ${next!.title}';
    return Opacity(
      opacity: group.shares ? 1 : 0.6,
      child: RdCard(
        padding: const EdgeInsets.all(14),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
              child: Text(
                group.abbreviation,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.black),
              ),
            ),
            const SizedBox(height: 10),
            Text(group.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: RdType.section(p)),
            if (group.memberCount != null) ...[
              const SizedBox(height: 2),
              Text(l10n.orgAreaMembersCount(group.memberCount!), style: RdType.meta(p, size: 13)),
            ],
            const SizedBox(height: 6),
            Text(nextText, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: p.text)),
          ],
        ),
      ),
    );
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({required this.person, required this.groups, this.onTap});

  final OrgAreaPerson person;
  final List<OrgAreaGroup> groups;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return RdListRow(
      leading: RdInitials(rdInitialsOf(person.name), size: 38),
      title: person.name,
      onTap: onTap,
      footer: Wrap(
        spacing: 12,
        runSpacing: 2,
        children: [
          for (final m in person.memberships)
            if (orgAreaGroupOf(groups, m.tenantId) case final g?)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OrgAreaDot(orgAreaGroupColor(g.colorIndex), size: 8),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      [
                        g.name,
                        if ((m.instrument ?? '').isNotEmpty) m.instrument!,
                        if (m.role != null && Role.fromValue(m.role!) != Role.player)
                          profileRoleName(Role.fromValue(m.role!)),
                      ].where((s) => s.isNotEmpty).join(' · '),
                      style: RdType.meta(p, size: 12),
                    ),
                  ),
                ],
              ),
        ],
      ),
    );
  }
}

/// Sheet „Organisationsverantwortliche“: list, add by e-mail, remove.
Future<void> _showLeadsSheet(BuildContext context, OrgAreaOrg org) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.rd.bg,
    builder: (_) => RdSheetCap(child: _LeadsSheet(org: org)),
  );
}

class _LeadsSheet extends ConsumerStatefulWidget {
  const _LeadsSheet({required this.org});

  final OrgAreaOrg org;

  @override
  ConsumerState<_LeadsSheet> createState() => _LeadsSheetState();
}

class _LeadsSheetState extends ConsumerState<_LeadsSheet> {
  final _email = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final l10n = context.l10n;
    final email = _email.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      ToastHelper.showError(context, l10n.orgAreaLeadsInvalidEmail);
      return;
    }
    setState(() => _busy = true);
    final result = await ref.read(orgAdminsNotifierProvider.notifier).add(widget.org.id, email);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case OrgAdminAddResult.added:
        _email.clear();
        ToastHelper.showSuccess(context, l10n.orgAreaLeadsAdded);
      case OrgAdminAddResult.notFound:
        ToastHelper.showError(context, l10n.orgAreaLeadsNotFound);
      case OrgAdminAddResult.failed:
        ToastHelper.showError(context, l10n.orgAreaLeadsFailed);
    }
  }

  Future<void> _remove(OrgAreaAdmin admin) async {
    final l10n = context.l10n;
    setState(() => _busy = true);
    final ok = await ref.read(orgAdminsNotifierProvider.notifier).remove(widget.org.id, admin.userId);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) ToastHelper.showError(context, l10n.orgAreaLeadsRemoveFailed);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final adminsAsync = ref.watch(orgAreaAdminsProvider(widget.org.id));
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RdSheetTitle(l10n.orgAreaLeads),
              Text(l10n.orgAreaLeadsIntro, style: RdType.meta(p)),
              const SizedBox(height: 14),
              ...adminsAsync.when(
                loading: () => [OrgAreaInfo(text: l10n.redesignTodayLoading, loading: true)],
                error: (_, __) => [OrgAreaInfo(text: l10n.redesignTodayLoadFailed)],
                data: (admins) => [
                  RdGroupedList(children: [
                    for (final a in admins)
                      RdListRow(
                        leading: RdInitials(rdInitialsOf(a.label), size: 36),
                        title: a.label,
                        subtitle: a.name != null ? a.email : null,
                        showChevron: false,
                        trailing: admins.length > 1
                            ? IconButton(
                                tooltip: l10n.orgAreaLeadsRemove,
                                icon: Icon(Icons.remove_circle_outline, color: p.absent),
                                onPressed: _busy ? null : () => _remove(a),
                              )
                            : null,
                      ),
                  ]),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('org-area-lead-email'),
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                style: TextStyle(fontSize: 16, color: p.text),
                decoration: InputDecoration(
                  labelText: l10n.orgAreaLeadsEmail,
                  filled: true,
                  fillColor: p.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
                onSubmitted: (_) => _add(),
              ),
              const SizedBox(height: 12),
              RdPrimaryButton(label: l10n.orgAreaLeadsAdd, onPressed: _busy ? null : _add),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sheet „Gruppen der Organisation“: remove a group from the organisation.
Future<void> _showGroupsSheet(BuildContext context, OrgAreaOrg org) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.rd.bg,
    builder: (_) => RdSheetCap(child: _GroupsSheet(org: org)),
  );
}

class _GroupsSheet extends ConsumerStatefulWidget {
  const _GroupsSheet({required this.org});

  final OrgAreaOrg org;

  @override
  ConsumerState<_GroupsSheet> createState() => _GroupsSheetState();
}

class _GroupsSheetState extends ConsumerState<_GroupsSheet> {
  bool _busy = false;

  Future<void> _remove(OrgAreaGroup group) async {
    final l10n = context.l10n;
    final ok = await showAppConfirm(
      context,
      title: l10n.orgAreaGroupRemoveTitle(group.name),
      message: l10n.orgAreaGroupRemoveMessage,
      confirmText: l10n.orgAreaGroupRemove,
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    final removed = await ref.read(orgGroupsNotifierProvider.notifier).remove(widget.org.id, group.id);
    if (!mounted) return;
    setState(() => _busy = false);
    if (removed) {
      ToastHelper.showSuccess(context, l10n.orgAreaGroupRemoved);
    } else {
      ToastHelper.showError(context, l10n.orgAreaGroupRemoveFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final groupsAsync = ref.watch(orgAreaGroupsProvider(widget.org.id));
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RdSheetTitle(l10n.orgAreaGroupsManage),
              Text(l10n.orgAreaGroupsManageIntro, style: RdType.meta(p)),
              const SizedBox(height: 14),
              ...groupsAsync.when(
                loading: () => [OrgAreaInfo(text: l10n.redesignTodayLoading, loading: true)],
                error: (_, __) => [OrgAreaInfo(text: l10n.redesignTodayLoadFailed)],
                data: (groups) => [
                  RdGroupedList(children: [
                    for (final g in groups)
                      RdListRow(
                        key: Key('org-area-group-${g.id}'),
                        leading: OrgAreaDot(orgAreaGroupColor(g.colorIndex), size: 14),
                        title: g.name,
                        showChevron: false,
                        trailing: IconButton(
                          tooltip: l10n.orgAreaGroupRemove,
                          icon: Icon(Icons.remove_circle_outline, color: p.absent),
                          onPressed: _busy ? null : () => _remove(g),
                        ),
                      ),
                  ]),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sheet with the details of one person: per group voice/instrument, role
/// and the attendance of the last 12 months.
Future<void> _showPersonSheet(
  BuildContext context,
  OrgAreaOrg org,
  OrgAreaPerson person,
  List<OrgAreaGroup> groups,
) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.rd.bg,
    builder: (_) => RdSheetCap(child: _PersonSheet(org: org, person: person, groups: groups)),
  );
}

class _PersonSheet extends ConsumerWidget {
  const _PersonSheet({required this.org, required this.person, required this.groups});

  final OrgAreaOrg org;
  final OrgAreaPerson person;
  final List<OrgAreaGroup> groups;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final ids = [for (final m in person.memberships) m.id]..sort();
    final detailAsync = ref.watch(orgAreaMemberDetailProvider((orgId: org.id, playerIds: ids.join(','))));
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                RdInitials(rdInitialsOf(person.name), size: 44),
                const SizedBox(width: 12),
                Expanded(child: RdSheetTitle(person.name)),
              ]),
              Text(l10n.orgAreaMemberDetailPeriod, style: RdType.meta(p)),
              const SizedBox(height: 12),
              ...detailAsync.when(
                loading: () => [OrgAreaInfo(text: l10n.redesignTodayLoading, loading: true)],
                error: (_, __) => [OrgAreaInfo(text: l10n.redesignTodayLoadFailed)],
                data: (details) => [
                  for (final d in details)
                    if (orgAreaGroupOf(groups, d.tenantId) case final g?) ...[
                      _MembershipCard(group: g, detail: d),
                      const SizedBox(height: 10),
                    ],
                ],
              ),
              const SizedBox(height: 4),
              Text(l10n.orgAreaMemberDetailHint, style: RdType.meta(p, size: 13)),
            ],
          ),
        ),
      ),
    );
  }
}

class _MembershipCard extends StatelessWidget {
  const _MembershipCard({required this.group, required this.detail});

  final OrgAreaGroup group;
  final OrgAreaMemberDetail detail;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final date = DateFormat.yMd(currentIntlLocale());
    final rate = detail.rate;
    final meta = [
      if ((detail.instrument ?? '').isNotEmpty) detail.instrument!,
      if (detail.role != null && Role.fromValue(detail.role!) != Role.player) profileRoleName(Role.fromValue(detail.role!)),
      if (detail.paused) l10n.orgAreaMemberDetailPaused,
    ].join(' · ');
    return RdCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            OrgAreaDot(orgAreaGroupColor(group.colorIndex), size: 10),
            const SizedBox(width: 8),
            Expanded(child: Text(group.name, style: RdType.section(p))),
            if (rate != null)
              Text('$rate %', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: p.text)),
          ]),
          if (meta.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(meta, style: RdType.meta(p, size: 13)),
          ],
          const SizedBox(height: 8),
          if (detail.total == 0)
            Text(l10n.orgAreaMemberDetailNoEvents, style: TextStyle(fontSize: 14, color: p.text))
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: detail.attended / detail.total,
                minHeight: 6,
                backgroundColor: p.track,
                color: p.present,
              ),
            ),
            const SizedBox(height: 8),
            Text(l10n.orgAreaMemberDetailRateOf(detail.attended, detail.total), style: TextStyle(fontSize: 14, color: p.text)),
            Text(l10n.orgAreaMemberDetailCounts(detail.excused, detail.absent), style: RdType.meta(p, size: 13)),
          ],
          if (detail.lastAttended != null)
            Text(l10n.orgAreaMemberDetailLast(date.format(detail.lastAttended!)), style: RdType.meta(p, size: 13)),
          if (detail.joined != null)
            Text(l10n.orgAreaMemberDetailJoined(date.format(detail.joined!)), style: RdType.meta(p, size: 13)),
        ],
      ),
    );
  }
}
