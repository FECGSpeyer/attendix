import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/organisation_providers.dart';
import '../../../../core/providers/player_providers.dart';
import '../../../../core/providers/realtime_providers.dart';
import '../../../../core/providers/tenant_providers.dart';
import '../../../../core/theme/design_theme.dart';
import '../../../../core/utils/dialog_helper.dart';
import '../../../../core/utils/handover_request.dart';
import '../../../../core/utils/error_message.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../data/models/instrument/instrument.dart';
import '../../../../data/models/person/person.dart';
import '../../../../data/models/tenant/tenant.dart';
import '../../../../data/repositories/player_repository.dart' show HandoverResult;
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/adaptive/adaptive.dart' show showAppConfirm;
import '../../../settings/presentation/widgets/manage/settings_sheets.dart' show showRdChoiceSheet;
import '../../../../shared/widgets/components/components.dart';

/// What "In andere Gruppe übertragen" did.
enum PersonTransferResult {
  /// Closed, nothing handed over.
  none,

  /// In the other group too, still here (before: "Kopieren").
  stayed,

  /// In the other group, Austritt here.
  moved,
}

/// Opens "In andere Gruppe übertragen": target group, its Instrument and
/// "Und hier?" (stays here too, or the Austritt is recorded here).
Future<PersonTransferResult> showPersonTransferSheet(BuildContext context, Person person) async {
  final done = await showRdSheet<PersonTransferResult>(context, _PersonTransferSheet(person: person));
  return done ?? PersonTransferResult.none;
}

class _PersonTransferSheet extends ConsumerStatefulWidget {
  const _PersonTransferSheet({required this.person});

  final Person person;

  @override
  ConsumerState<_PersonTransferSheet> createState() => _PersonTransferSheetState();
}

class _PersonTransferSheetState extends ConsumerState<_PersonTransferSheet> {
  int? _tenantId;
  int? _groupId;
  List<Group> _groups = const [];
  bool _busy = false;
  int _groupLoad = 0;

  /// "Und hier?": true = stays here too (copy), false = Austritt here.
  bool _stay = true;

  /// TENANT (Beta): the group the sheet was opened in (source of the person).
  int? _sourceTenantId;

  @override
  void initState() {
    super.initState();
    _sourceTenantId = ref.read(currentTenantIdProvider);
  }

  Future<void> _loadGroups(int tenantId) async {
    final seq = ++_groupLoad;
    setState(() {
      _groups = const [];
      _groupId = null;
    });
    try {
      final groups = await ref
          .read(playerRepositoryWithTenantProvider)
          .getTargetTenantGroups(tenantId);
      if (mounted && seq == _groupLoad) setState(() => _groups = groups);
    } catch (_) {
      // Ionic: the group select stays hidden without groups.
    }
  }

  Future<void> _transfer(List<Tenant> tenants) async {
    final target = tenants.where((t) => t.id == _tenantId).firstOrNull;
    final source = ref.read(currentTenantProvider);
    if (target?.id == null || _groupId == null || source == null) return;
    final repo = ref.read(playerRepositoryWithTenantProvider);
    final person = widget.person;
    final copy = _stay;
    final l10n = context.l10n;
    if (source.id != _sourceTenantId || (person.tenantId != null && person.tenantId != source.id)) {
      ToastHelper.showError(context, l10n.rdPeopleGroupSwitched);
      return;
    }

    setState(() => _busy = true);
    try {
      bool exists = false;
      try {
        exists = await repo.playerExistsInTenant(person, target!.id!);
      } catch (_) {
        // The handover checks again and reports a duplicate.
      }
      if (!mounted) return;
      if (exists) {
        final email = (person.email ?? '').trim();
        await DialogHelper.showAlert(
          context,
          title: copy ? l10n.personCopyNotPossible : l10n.personTransferNotPossible,
          message: email.isNotEmpty
              ? l10n.personExistsWithEmail(target!.longName, email)
              : l10n.personExistsWithName(
                  target!.longName, '${person.firstName} ${person.lastName}'),
        );
        return;
      }

      // No lead of the target group: its leads decide (handover_request.dart).
      final request = handoverNeedsRequest(
        tenants: ref.read(userTenantsProvider).valueOrNull,
        targetTenantId: target!.id!,
      );
      final question = copy ? l10n.personCopyConfirm : l10n.personTransferConfirm;
      final requestNote = copy
          ? l10n.peopleFlutterHandoverRequestNoteStay(target.longName)
          : l10n.peopleFlutterHandoverRequestNoteMove(target.longName);
      final confirmText = request ? '$question\n\n$requestNote' : question;
      final confirmed = await showAppConfirm(
        context,
        title: copy ? l10n.personCopyPerson : l10n.personTransferPerson,
        message: confirmText,
        confirmText: l10n.commonYes,
      );
      if (confirmed != true || !mounted) return;
      if (ref.read(currentTenantIdProvider) != _sourceTenantId) {
        ToastHelper.showError(context, l10n.rdPeopleGroupSwitched);
        return;
      }

      final result = await repo.handoverPlayer(
        player: person,
        targetTenantId: target.id!,
        targetGroupId: _groupId,
        targetTenantName: target.longName,
        sourceTenantName: source.longName,
        stayInInstance: copy,
        // Ionic person.page handoverPerson: the new account is always a
        // Spieler (alert-97cf5262); only handover-detail grants Verantwortlich.
        responsibleForMainGroup: false,
        asRequest: request,
      );
      if (!mounted) return;
      if (result == HandoverResult.requested) {
        ref.invalidate(realtimePlayersProvider);
        ToastHelper.showSuccess(context, l10n.peopleFlutterHandoverRequestSent(1, target.longName));
        // A request: nothing changes here until the target group answers.
        Navigator.pop(context, PersonTransferResult.stayed);
        return;
      }
      if (result != HandoverResult.success) {
        ToastHelper.showError(
          context,
          result == HandoverResult.duplicate
              ? (copy ? l10n.personCopyNotPossible : l10n.personTransferNotPossible)
              : l10n.commonUnknownError,
        );
        return;
      }
      ref.invalidate(realtimePlayersProvider);
      ToastHelper.showSuccess(context, copy ? l10n.personCopied : l10n.personTransferred);
      Navigator.pop(context, copy ? PersonTransferResult.stayed : PersonTransferResult.moved);
    } catch (e) {
      if (mounted) ToastHelper.showError(context, friendlyErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tenants = ref.watch(linkedTenantsProvider).valueOrNull ?? const <Tenant>[];
    if (_tenantId == null && tenants.isNotEmpty && tenants.first.id != null) {
      _tenantId = tenants.first.id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _tenantId != null) _loadGroups(_tenantId!);
      });
    }
    final name = '${widget.person.firstName} ${widget.person.lastName}'.trim();
    final target = tenants.where((t) => t.id == _tenantId).firstOrNull;
    final kind = target?.type ?? '';
    final group = _groups.where((g) => g.id == _groupId).firstOrNull;
    final tenantOptions = [
      for (final t in tenants)
        if (t.id != null) (t.id!, t.longName),
    ];
    final groupOptions = [
      for (final g in _groups)
        if (g.id != null) (g.id!, g.name),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          RdSheetTitle(l10n.rdPeopleTransferTitle(name)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (tenantOptions.isEmpty)
                  RdHintBox(l10n.rdPeopleTransferNoTargets)
                else ...[
                  RdGroupedList(
                    children: [
                      RdListRow(
                        key: const Key('rd-transfer-target'),
                        title: l10n.rdPeopleTransferTarget,
                        value: target?.longName ?? l10n.rdPeopleTransferChoose,
                        onTap: _busy
                            ? null
                            : () async {
                                final id = await showRdChoiceSheet<int>(
                                  context,
                                  title: l10n.rdPeopleTransferTarget,
                                  options: tenantOptions,
                                  selected: _tenantId,
                                );
                                if (id == null || id == _tenantId || !mounted) return;
                                setState(() => _tenantId = id);
                                _loadGroups(id);
                              },
                      ),
                      RdListRow(
                        key: const Key('rd-transfer-register'),
                        title: l10n.rdWordsGroup(kind),
                        value: group?.name ??
                            (groupOptions.isEmpty ? l10n.rdPeopleTransferNoGroups(kind) : l10n.rdPeopleTransferChoose),
                        onTap: _busy || groupOptions.isEmpty
                            ? null
                            : () async {
                                final id = await showRdChoiceSheet<int>(
                                  context,
                                  title: l10n.rdWordsGroup(kind),
                                  options: groupOptions,
                                  selected: _groupId,
                                );
                                if (id != null && mounted) setState(() => _groupId = id);
                              },
                      ),
                    ],
                  ),
                  RdGroupLabel(l10n.rdPersonTransferHere),
                  RdGroupedList(
                    children: [
                      for (final stay in const [true, false])
                        RdListRow(
                          key: Key(stay ? 'rd-transfer-stay' : 'rd-transfer-move'),
                          title: stay ? l10n.rdPersonTransferStay(widget.person.firstName) : l10n.rdPersonTransferMove(widget.person.firstName),
                          subtitle: stay ? l10n.rdPersonTransferStayHint : l10n.rdPersonTransferMoveHint,
                          leading: Icon(
                            _stay == stay ? Icons.radio_button_checked : Icons.radio_button_off,
                            color: _stay == stay ? context.rd.primary : context.rd.softText,
                          ),
                          showChevron: false,
                          onTap: _busy ? null : () => setState(() => _stay = stay),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  RdPrimaryButton(
                    key: const Key('rd-transfer-submit'),
                    label: l10n.handoverTransfer,
                    loading: _busy,
                    onPressed: _tenantId == null || _groupId == null ? null : () => _transfer(tenants),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
