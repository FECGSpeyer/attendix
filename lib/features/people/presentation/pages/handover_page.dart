import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/logic/words.dart';
import '../../../../core/providers/tenant_providers.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/design_theme.dart';
import '../../../../core/utils/handover_request.dart';
import '../../../../data/models/person/person.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/adaptive/adaptive.dart';
import '../../../../shared/widgets/components/components.dart';
import '../../../settings/data/handover_logic.dart';
import '../../../settings/presentation/widgets/manage/settings_sheets.dart';

/// Wide step button at the bottom of a Beta step page.
class RdStepButton extends StatelessWidget {
  const RdStepButton({super.key, required this.label, required this.onPressed, this.loading = false});

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: RdPrimaryButton(label: label, onPressed: onPressed, loading: loading),
        ),
      );
}

/// Shared step page header with back link and a subtle step pill.
class RdHandoverStepHeader extends StatelessWidget {
  const RdHandoverStepHeader({
    super.key,
    required this.backLabel,
    required this.onBack,
    required this.stepLabel,
  });

  final String backLabel;
  final VoidCallback onBack;
  final String stepLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return Row(
      children: [
        Expanded(child: RdBackLink(label: backLabel, onTap: onBack)),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: p.soft,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            stepLabel,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: p.softText,
            ),
          ),
        ),
      ],
    );
  }
}

/// Shared docked footer bar below multi-step handover pages.
class RdHandoverBottomBar extends StatelessWidget {
  const RdHandoverBottomBar({
    super.key,
    required this.child,
    this.backgroundColor,
    this.maxWidth = 720,
  });

  final Widget child;
  final Color? backgroundColor;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? p.surface,
        border: Border(top: BorderSide(color: p.line)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// REDESIGN: Organisation › Mitglieder weitergeben, steps 1 & 2.
/// Step 1 selects target group + whether members stay here too or leave;
/// Step 2 selects from all members of the current instance (including main group).
class RdHandoverPage extends ConsumerStatefulWidget {
  const RdHandoverPage({super.key, this.initialSelectedIds});

  /// Optional member IDs pre-selected when launched from multiselect.
  final List<int>? initialSelectedIds;

  @override
  ConsumerState<RdHandoverPage> createState() => _RdHandoverPageState();
}

class _RdHandoverPageState extends ConsumerState<RdHandoverPage> with HandoverSelectionLogic {
  /// Step 0: target & mode; Step 1: member selection.
  int _step = 0;

  /// Track tenant changes so switching group resets back to step 1 and clears search.
  int? _pageTenantId;

  /// "Ja, sie bleiben zusätzlich hier" (true) or "Nein, sie wechseln komplett" (false).
  /// Nothing is chosen at first: archiving people here is decided, never a default
  /// somebody overlooked.
  bool? _keep;

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final initialIds = widget.initialSelectedIds;
    if (initialIds != null && initialIds.isNotEmpty) {
      selected.addAll(initialIds);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _setKeep(bool value) => setState(() {
        _keep = value;
        stayInInstance = value;
      });

  bool _fromMembers(BuildContext context) {
    try {
      return GoRouterState.of(context).uri.queryParameters['from'] == 'mitglieder';
    } on GoError {
      return false;
    }
  }

  String _fallbackRoute(BuildContext context) =>
      _fromMembers(context) ? RedesignRoutes.members : '/settings/org-settings';

  void _back() {
    if (_step > 0) {
      setState(() => _step = 0);
    } else {
      rdBack(context, _fallbackRoute(context));
    }
  }

  Future<void> _pickTarget(HandoverView view) async {
    final picked = await showRdChoiceSheet<int>(
      context,
      title: context.l10n.rdOrgHandoverTarget,
      selected: targetTenantId,
      options: [
        for (final t in view.tenants)
          if (t.id != null) (t.id!, t.longName),
      ],
    );
    if (picked != null && mounted) setState(() => targetTenantId = picked);
  }

  Future<void> _pickGroup(HandoverView view) async {
    final picked = await showRdChoiceSheet<int>(
      context,
      title: context.l10n.rdWordsGroup(ref.read(rdGroupKindProvider)),
      selected: groupId,
      options: [
        for (final g in view.groups)
          if (g.id != null) (g.id!, g.name),
      ],
    );
    if (picked != null && mounted) setState(() => groupId = picked);
  }

  Future<void> _addFilter(HandoverView view) async {
    final l10n = context.l10n;
    final hasAge = filters.contains('younger') || filters.contains('older');
    final picked = await showAppActionSheet<String>(
      context,
      title: l10n.handoverAddFilter,
      actions: [
        if (!hasAge) ...[
          AppActionSheetAction(value: 'younger', label: l10n.handoverYoungerThanDots),
          AppActionSheetAction(value: 'older', label: l10n.handoverOlderThanDots),
        ],
        if (!filters.contains('group'))
          AppActionSheetAction(
            value: 'group',
            label: l10n.rdWordsGroupFilter(ref.read(rdGroupKindProvider)),
          ),
      ],
    );
    if (picked == null || !mounted) return;
    setState(() => filters.add(picked));
    if (picked == 'group') {
      await _pickGroup(view);
    } else {
      await pickDate();
    }
  }

  Future<void> _editFilter(String filter, HandoverView view) async {
    final l10n = context.l10n;
    final action = await showAppActionSheet<String>(
      context,
      actions: [
        AppActionSheetAction(value: 'edit', label: l10n.commonEdit, icon: Icons.edit_outlined),
        AppActionSheetAction(value: 'remove', label: l10n.commonDelete, icon: Icons.close, destructive: true),
      ],
    );
    if (!mounted) return;
    if (action == 'remove') {
      setState(() => filters.remove(filter));
    } else if (action == 'edit') {
      filter == 'group' ? await _pickGroup(view) : await pickDate();
    }
  }

  String _filterLabel(String filter, HandoverView view) {
    final l10n = context.l10n;
    return switch (filter) {
      'younger' => l10n.rdOrgFilterYounger(dateFormat.format(date)),
      'older' => l10n.rdOrgFilterOlder(dateFormat.format(date)),
      _ => l10n.rdOrgFilterGroup(view.groupNames[groupId] ?? ''),
    };
  }

  String _subtitle(Person p, HandoverView view) => [
        p.groupName ?? view.groupNames[p.instrument] ?? '',
        if (p.birthday != null && DateTime.tryParse(p.birthday!) != null)
          dateFormat.format(DateTime.parse(p.birthday!).toLocal()),
      ].where((s) => s.isNotEmpty).join(' · ');

  String _sourceGroupName(BuildContext context) {
    final tenant = ref.watch(currentTenantProvider);
    final longName = (tenant?.longName ?? '').trim();
    if (longName.isNotEmpty) return longName;
    final shortName = (tenant?.shortName ?? '').trim();
    if (shortName.isNotEmpty) return shortName;
    return context.l10n.rdOrgKeepQuestionFallbackGroup;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final tenantId = ref.watch(currentTenantIdProvider);
    if (tenantId != _pageTenantId) {
      _pageTenantId = tenantId;
      _step = 0;
      if (_searchController.text.isNotEmpty) {
        _searchController.clear();
      }
    }

    final view = handoverView();
    final target = view.tenants.where((t) => t.id == targetTenantId).firstOrNull;
    final sourceName = _sourceGroupName(context);
    final request = target?.id != null &&
        handoverNeedsRequest(
          tenants: ref.watch(userTenantsProvider).valueOrNull,
          targetTenantId: target!.id!,
        );

    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _step > 0) setState(() => _step = 0);
      },
      child: _step == 0
          ? _buildStep1(context, p, l10n, view, target?.longName, sourceName, request)
          : _buildStep2(context, p, l10n, view, target?.longName ?? '–'),
    );
  }

  Widget _buildStep1(
    BuildContext context,
    RdPalette p,
    AppLocalizations l10n,
    HandoverView view,
    String? targetName,
    String sourceName,
    bool request,
  ) {
    Widget keepOption({
      required bool value,
      required String title,
      required String hint,
    }) {
      final isSelected = _keep == value;
      return Semantics(
        button: true,
        inMutuallyExclusiveGroup: true,
        selected: isSelected,
        child: Material(
          color: isSelected ? p.soft.withValues(alpha: 0.65) : Colors.transparent,
          child: InkWell(
            key: Key(value ? 'rd-handover-stay' : 'rd-handover-move'),
            onTap: () => _setKeep(value),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? p.primary : p.text2.withValues(alpha: 0.55),
                          width: 2,
                        ),
                      ),
                      child: isSelected
                          ? Center(
                              child: Container(
                                width: 11,
                                height: 11,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: p.primary,
                                ),
                              ),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: p.text,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          hint,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: p.text2,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return RdPage(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      bottomNavigationBar: RdHandoverBottomBar(
        backgroundColor: p.bg,
        child: SizedBox(
          width: double.infinity,
          child: RdPrimaryButton(
            icon: Icons.arrow_forward_rounded,
            label: l10n.rdOrgHandoverSelectMembers,
            onPressed: targetName == null || _keep == null
                ? null
                : () => setState(() => _step = 1),
          ),
        ),
      ),
      children: [
        RdHandoverStepHeader(
          backLabel: rdBackLabel(context, fallback: l10n.rdOrgBack),
          onBack: _back,
          stepLabel: l10n.rdOrgStepOf(1, 3),
        ),
        const SizedBox(height: 6),
        Semantics(header: true, child: Text(l10n.rdOrgHandover, style: RdType.largeTitle(p))),
        const SizedBox(height: 8),
        Text(l10n.rdOrgHandoverIntro, style: RdType.meta(p, size: 14.5)),
        const SizedBox(height: 22),
        RdGroupLabel(l10n.rdOrgHandoverTarget),
        RdGroupedList(
          children: [
            RdListRow(
              title: l10n.rdOrgHandoverToGroup,
              value: targetName ?? '–',
              onTap: view.tenants.isEmpty ? null : () => _pickTarget(view),
            ),
          ],
        ),
        if (view.tenants.isEmpty && !view.loading) ...[
          const SizedBox(height: 10),
          RdHintBox(l10n.rdOrgNoOtherGroups),
        ],
        if (request && targetName != null) ...[
          const SizedBox(height: 10),
          RdHintBox(l10n.rdOrgRequestNote(targetName), liveRegion: true),
        ],
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
          child: Semantics(
            header: true,
            child: Text(
              l10n.rdOrgKeepQuestion(sourceName),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: p.text,
                height: 1.3,
              ),
            ),
          ),
        ),
        RdGroupedList(
          children: [
            keepOption(
              value: true,
              title: l10n.rdOrgKeepStay,
              hint: l10n.rdOrgKeepStayHint,
            ),
            keepOption(
              value: false,
              title: l10n.rdOrgKeepMove,
              hint: request
                  ? l10n.rdOrgKeepMoveHintRequest(targetName ?? l10n.rdOrgHandoverTarget)
                  : l10n.rdOrgKeepMoveHint,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStep2(
    BuildContext context,
    RdPalette p,
    AppLocalizations l10n,
    HandoverView view,
    String targetName,
  ) {
    final visibleIds = view.filtered.where((person) => person.id != null).map((person) => person.id!).toList();
    final allVisibleSelected =
        visibleIds.isNotEmpty && visibleIds.every(selected.contains);
    final count = view.selectedPersons.length;
    final modeShort = stayInInstance ? l10n.rdOrgHandoverModeStayShort : l10n.rdOrgHandoverModeMoveShort;

    return RdPage(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      bottomNavigationBar: RdHandoverBottomBar(
        backgroundColor: p.surface,
        child: Row(
          children: [
            Text(
              l10n.rdOrgHandoverSelectedCount(count),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: p.text,
              ),
            ),
            const Spacer(),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 140),
              child: RdPrimaryButton(
                icon: Icons.arrow_forward_rounded,
                label: l10n.rdOrgHandoverContinue,
                onPressed: view.tenants.isEmpty || count == 0
                    ? null
                    : () => openHandoverDetail(
                          view,
                          '/settings/handover/detail',
                          doneRoute: _fallbackRoute(context),
                        ),
              ),
            ),
          ],
        ),
      ),
      children: [
        RdHandoverStepHeader(
          backLabel: l10n.rdOrgHandoverBackStep1,
          onBack: _back,
          stepLabel: l10n.rdOrgStepOf(2, 3),
        ),
        const SizedBox(height: 6),
        Semantics(
          header: true,
          child: Text(l10n.rdOrgHandoverSelectMembers, style: RdType.largeTitle(p)),
        ),
        const SizedBox(height: 12),
        Material(
          color: p.soft,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: _back,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Icon(Icons.swap_horiz_rounded, size: 18, color: p.softText),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: TextStyle(fontSize: 13.5, color: p.softText, height: 1.3),
                        children: [
                          TextSpan(
                            text: targetName,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          TextSpan(text: ' · $modeShort'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l10n.rdOrgHandoverChange,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: p.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          key: const Key('rd-handover-search'),
          controller: _searchController,
          onChanged: (value) => setState(() => searchQuery = value),
          decoration: InputDecoration(
            hintText: l10n.rdOrgHandoverSearchHint,
            hintStyle: TextStyle(fontSize: 14.5, color: p.text2),
            prefixIcon: Icon(Icons.search, size: 18, color: p.text2),
            suffixIcon: searchQuery.isNotEmpty
                ? IconButton(
                    icon: Icon(Icons.close, size: 18, color: p.text2),
                    tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                    onPressed: () {
                      _searchController.clear();
                      setState(() => searchQuery = '');
                    },
                  )
                : null,
            filled: true,
            fillColor: p.surface,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: p.line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: p.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: p.primary, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final f in filters)
              RdChoiceChip(
                label: '${_filterLabel(f, view)}  ✕',
                selected: true,
                onTap: () => _editFilter(f, view),
              ),
            if (filters.length < 2)
              RdChoiceChip(
                label: '+ ${l10n.rdOrgFilter}',
                selected: false,
                onTap: () => _addFilter(view),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (view.loading)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: CircularProgressIndicator(color: p.primary),
            ),
          )
        else if (view.filtered.isEmpty)
          RdListNote(l10n.handoverNoneSelected)
        else ...[
          Row(
            children: [
              Expanded(child: RdGroupLabel(l10n.rdOrgPeopleCount(view.filtered.length))),
              TextButton(
                onPressed: () => setState(() {
                  if (allVisibleSelected) {
                    selected.removeAll(visibleIds);
                  } else {
                    selected.addAll(visibleIds);
                  }
                }),
                child: Text(
                  allVisibleSelected ? l10n.rdOrgHandoverDeselectAll : l10n.handoverSelectAll,
                  style: TextStyle(color: p.primary, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          RdGroupedList(
            children: [
              for (final person in view.filtered)
                RdListRow(
                  leading: Icon(
                    selected.contains(person.id) ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: selected.contains(person.id) ? p.primary : p.text2.withValues(alpha: 0.6),
                    size: 22,
                  ),
                  title: '${person.firstName} ${person.lastName}',
                  subtitle: _subtitle(person, view),
                  showChevron: false,
                  selected: selected.contains(person.id),
                  onTap: person.id == null
                      ? null
                      : () => setState(() {
                            if (!selected.remove(person.id)) selected.add(person.id!);
                          }),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
