import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/tenant_providers.dart';
import '../../../../core/theme/design_theme.dart';
import '../../../../data/models/person/person.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/components/components.dart';
import '../../../settings/data/handover_logic.dart';
import '../../../settings/presentation/widgets/manage/settings_sheets.dart';
import '../../../today/presentation/widgets/today_common.dart' show RdInfoCard;
import 'handover_page.dart' show RdHandoverBottomBar, RdHandoverStepHeader;

/// REDESIGN: Mitglieder weitergeben, step 3.
/// Per person the subgroup/instrument/voice in the target group; shows a clear
/// summary or archive warning right below the header, plus a bulk "Assign all"
/// shortcut above the list.
class RdHandoverDetailPage extends ConsumerStatefulWidget {
  const RdHandoverDetailPage({super.key, required this.data});

  final HandoverData? data;

  @override
  ConsumerState<RdHandoverDetailPage> createState() => _RdHandoverDetailPageState();
}

class _RdHandoverDetailPageState extends ConsumerState<RdHandoverDetailPage> with HandoverDetailLogic {
  @override
  HandoverData? get handoverData => widget.data;

  @override
  String get handoverDoneRoute => widget.data?.doneRoute ?? '/settings/org-settings';

  @override
  String handoverConfirmMessage(HandoverData data) => context.l10n.rdOrgHandoverConfirm(
        data.persons.length,
        data.tenant.longName,
        handoverNote(
          data,
          stay: context.l10n.rdOrgStayNote,
          archive: context.l10n.rdOrgArchiveNote,
        ),
      );

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/settings/handover');
    }
  }

  Future<void> _changeGroup(Person person) async {
    final picked = await showRdChoiceSheet<int>(
      context,
      title: context.l10n.rdWordsGroup(widget.data?.tenant.type ?? ''),
      selected: groupMapping[person.id],
      options: [
        for (final g in targetGroups)
          if (g.id != null) (g.id!, g.name),
      ],
    );
    if (picked != null && mounted) setState(() => groupMapping[person.id!] = picked);
  }

  Future<void> _assignAllGroups(List<Person> persons) async {
    final picked = await showRdChoiceSheet<int>(
      context,
      title: context.l10n.rdWordsGroup(widget.data?.tenant.type ?? ''),
      selected: null,
      options: [
        for (final g in targetGroups)
          if (g.id != null) (g.id!, g.name),
      ],
    );
    if (picked == null || !mounted) return;
    setState(() {
      for (final person in persons) {
        if (person.id != null) groupMapping[person.id!] = picked;
      }
    });
  }

  String _initials(Person p) =>
      '${p.firstName.isNotEmpty ? p.firstName[0] : ''}${p.lastName.isNotEmpty ? p.lastName[0] : ''}'.toUpperCase();

  String _sourceGroupName(HandoverData data) {
    final fromData = (data.sourceTenantName ?? '').trim();
    if (fromData.isNotEmpty) return fromData;
    final tenant = ref.watch(currentTenantProvider);
    final longName = (tenant?.longName ?? '').trim();
    if (longName.isNotEmpty) return longName;
    final shortName = (tenant?.shortName ?? '').trim();
    if (shortName.isNotEmpty) return shortName;
    return context.l10n.rdOrgKeepQuestionFallbackGroup;
  }

  String _summaryText(HandoverData data, AppLocalizations l10n) {
    final count = data.persons.length;
    final source = _sourceGroupName(data);
    final target = data.tenant.longName;
    if (data.stayInInstance) {
      return asRequest
          ? l10n.rdOrgStep3SummaryStayRequest(target, count, source)
          : l10n.rdOrgStep3SummaryStayDirect(count, source);
    }
    return asRequest
        ? l10n.rdOrgStep3SummaryMoveRequest(count, source, target)
        : l10n.rdOrgStep3SummaryMoveDirect(count, source);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    // The people were picked in one group: after a switch they are not shown
    // any more and the selection starts over (a running transfer stops by
    // itself, see [HandoverDetailLogic.proceed]).
    final tenantId = ref.watch(currentTenantIdProvider);
    // Request or direct handover follows the viewer's role in the target.
    ref.watch(userTenantsProvider);
    final source = widget.data?.sourceTenantId;
    final otherGroup = source != null && tenantId != source;
    if (otherGroup && !transferring) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/settings/handover');
      });
    }
    final data = otherGroup ? null : widget.data;
    final ready = data != null && !loading;
    return PopScope(
      // No leaving while people are being transferred.
      canPop: !transferring,
      child: RdPage(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        bottomNavigationBar: ready
            ? RdHandoverBottomBar(
                backgroundColor: p.bg,
                child: SizedBox(
                  width: double.infinity,
                  child: RdPrimaryButton(
                    icon: asRequest ? Icons.send_rounded : Icons.check_rounded,
                    label: asRequest
                        ? l10n.rdOrgRequest(data.persons.length)
                        : l10n.rdOrgTransfer(data.persons.length),
                    loading: transferring,
                    onPressed: transferring ? null : confirmProceed,
                  ),
                ),
              )
            : null,
        children: [
          RdHandoverStepHeader(
            backLabel: l10n.rdOrgHandoverBackMembers,
            onBack: () => transferring ? null : _back(),
            stepLabel: l10n.rdOrgStepOf(3, 3),
          ),
          const SizedBox(height: 6),
          Semantics(
            header: true,
            child: Text(
              l10n.rdOrgStep2Title(widget.data?.tenant.type ?? ''),
              style: RdType.largeTitle(p),
            ),
          ),
          if (!ready) ...[
            const SizedBox(height: 12),
            RdInfoCard(text: l10n.redesignTodayLoading, loading: true),
          ] else ...[
            const SizedBox(height: 8),
            Text(
              l10n.rdOrgStep2Sub(data.persons.length, data.tenant.longName),
              style: RdType.meta(p, size: 14.5),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: data.stayInInstance ? p.soft : p.lateSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(
                      data.stayInInstance ? Icons.info_outline : Icons.warning_amber_rounded,
                      size: 18,
                      color: data.stayInInstance ? p.softText : p.late,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _summaryText(data, l10n),
                      style: TextStyle(
                        fontSize: 13.5,
                        color: data.stayInInstance ? p.softText : p.text,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: RdGroupLabel(l10n.rdOrgPeopleCount(data.persons.length))),
                if (targetGroups.isNotEmpty && data.persons.length > 1)
                  TextButton(
                    onPressed: () => _assignAllGroups(data.persons),
                    child: Text(
                      l10n.rdOrgHandoverAssignAll,
                      style: TextStyle(color: p.primary, fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
            ),
            RdGroupedList(
              children: [
                for (final person in data.persons)
                  RdListRow(
                    leading: RdInitials(_initials(person), size: 36),
                    title: '${person.firstName} ${person.lastName}',
                    subtitle: l10n.rdOrgHere(person.groupName ?? '–'),
                    value: targetGroupName(groupMapping[person.id]),
                    onTap: targetGroups.isEmpty ? null : () => _changeGroup(person),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
