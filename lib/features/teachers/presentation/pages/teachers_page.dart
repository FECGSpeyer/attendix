import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/debug_providers.dart';
import '../../../../core/providers/teacher_providers.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/design_theme.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../data/repositories/teacher_repository.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/components/components.dart';
import '../../../settings/data/manage_logic.dart' show RdManageEntry;
import '../../../settings/presentation/widgets/manage/manage_entries.dart' show rdManageTitle;
import '../../../settings/presentation/widgets/manage/manage_list.dart';
import '../widgets/teacher_create_sheet.dart';

/// REDESIGN: Verwaltung › Lehrer in the template "Verwaltungsliste"
/// (replaces `/settings/teachers` while the Beta is on). Name, instruments
/// and "n Spieler" per teacher, like the old page. Admins and
/// Verantwortliche add ("+", the "Neuer Lehrer" sheet) and open a teacher; Beobachter
/// only see the list (old page: the route is open to them, tap and "+" not).
/// Teachers have no order (old page: by name from the database), so there is
/// no "Reihenfolge ändern".
class RdTeachersPage extends ConsumerWidget {
  const RdTeachersPage({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(teachersProvider);
    ref.invalidate(studentCountsProvider);
    ref.invalidate(enrichedTeachersProvider);
    await ref.read(enrichedTeachersProvider.future).catchError((_) => const <Teacher>[]);
  }

  /// One step: the "Neuer Lehrer" sheet creates the teacher and the list
  /// shows it right away (no second page); contact, notes and
  /// "Privatlehrer" are added by tapping the new row.
  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final created = await showRdAddTeacherSheet(context, ref);
    if (created != null && context.mounted) ToastHelper.showSuccess(context, l10n.rdTeacherNewDone(created.name));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final role = ref.watch(effectiveRoleProvider);
    // Old page: isAdmin = Admin or Verantwortliche.
    final isAdmin = role.isAdmin || role.isResponsible;
    final async = ref.watch(enrichedTeachersProvider);
    final teachers = rdLoadedValue(async);

    return RdManageListPage(
      title: rdManageTitle(l10n, RdManageEntry.teachers),
      intro: l10n.redesignTeachersListIntro,
      sections:
          teachers == null
              ? null
              : rdTeacherSections(
                l10n,
                teachers,
                onTap: isAdmin ? (id) => context.push(RedesignRoutes.teacherEdit(id)) : null,
              ),
      loadFailed: async.hasError && !async.isLoading,
      onRetry: () {
        ref.invalidate(teachersProvider);
        ref.invalidate(studentCountsProvider);
        ref.invalidate(enrichedTeachersProvider);
      },
      emptyText: l10n.redesignTeachersListEmpty,
      emptyIcon: Icons.school_outlined,
      emptyState: _TeachersEmptyCard(onAdd: isAdmin ? () => _add(context, ref) : null),
      addLabel: l10n.redesignTeachersListAdd,
      onAdd: isAdmin && teachers != null ? () => _add(context, ref) : null,
      onRefresh: () => _refresh(ref),
    );
  }
}

/// Welcoming empty state for the Lehrer page: explains automatic activation
/// once the first teacher exists and offers a direct primary button for leads.
class _TeachersEmptyCard extends StatelessWidget {
  const _TeachersEmptyCard({this.onAdd});

  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    return RdCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: p.soft, shape: BoxShape.circle),
              child: Icon(Icons.school_outlined, size: 26, color: p.primary),
            ),
          ),
          const SizedBox(height: 14),
          Text(l10n.redesignTeachersListEmpty, style: RdType.section(p), textAlign: TextAlign.center),
          if (onAdd != null) ...[
            const SizedBox(height: 6),
            Text(l10n.redesignTeachersListEmptyHint, style: RdType.meta(p, size: 14), textAlign: TextAlign.center),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: RdPrimaryButton(
                key: const Key('rd-manage-list-add'),
                label: l10n.redesignTeachersListAddFirst,
                icon: Icons.add,
                onPressed: onAdd,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The teachers as one list without heading, in the order of the old page.
/// The player count is plain grey, also at 0: a teacher without players is
/// normal (e.g. just created), not an error.
List<RdManageListSection> rdTeacherSections(
  AppLocalizations l10n,
  List<Teacher> teachers, {
  void Function(int id)? onTap,
}) => [
  RdManageListSection(
    items: [
      for (final t in teachers)
        RdManageListItem(
          id: t.id ?? t.name,
          title: t.name,
          subtitle: (t.insNames ?? '').isEmpty ? null : t.insNames,
          count: l10n.rdTextTeacherStudents(t.playerCount ?? 0),
          onTap: onTap == null || t.id == null ? null : () => onTap(t.id!),
        ),
    ],
  ),
];
