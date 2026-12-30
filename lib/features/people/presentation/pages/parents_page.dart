import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/enums.dart' show Role;
import '../../../../core/constants/super_developer.dart';
import '../../../../core/providers/admin_providers.dart' show TenantUser, tenantUsersProvider;
import '../../../../core/providers/parent_providers.dart';
import '../../../../core/providers/realtime_providers.dart' show realtimePendingPlayersProvider;
import '../../../../core/providers/user_registration_providers.dart';
import '../../../../core/providers/viewer_providers.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/design_theme.dart';
import '../../../../core/utils/parent_registration.dart';
import '../../../../core/utils/error_message.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../data/models/parent/parent_model.dart';
import '../../../../data/models/person/person.dart';
import '../../../../data/models/viewer/viewer.dart';
import '../../../../data/repositories/parent_repository.dart';
import '../../../../data/repositories/user_registration_repository.dart' show AccountFlowException;
import '../../../../data/repositories/viewer_repository.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/adaptive/adaptive.dart';
import '../../../settings/data/manage_logic.dart' show RdManageEntry;
import '../../../settings/presentation/widgets/manage/manage_entries.dart' show rdManageTitle;
import '../../../settings/presentation/widgets/manage/manage_list.dart';
import '../widgets/members/invite_sheet.dart' show showRdInviteSheet;
import '../../../../shared/widgets/components/components.dart';

/// REDESIGN: Verwaltung › Eltern in the template "Verwaltungsliste"
/// (replaces the old parents sheet while the Beta is on; leads only).
/// There is no switch: whether a group has Eltern shows in the list.
/// Children registered via the link ("Mein Kind") wait on top, a tap opens
/// "Anfrage prüfen". Then the Eltern (name and e-mail, a tap offers
/// "Elternteil entfernen"), then accounts with the role but no entry. "+"
/// offers the sign-up link and the invitation by e-mail (old dialog).
class RdParentsPage extends ConsumerWidget {
  const RdParentsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final async = ref.watch(parentsProvider);
    // TENANT: never the old group's list after a group or account switch.
    final parents = rdLoadedValue(async);
    final users = ref.watch(tenantUsersProvider);
    final pending = ref.watch(realtimePendingPlayersProvider);
    final accounts = parents == null
        ? const <TenantUser>[]
        : rdRoleAccountsWithoutEntry(users, Role.parent, {for (final p in parents) p.appId});
    final waiting = parents == null ? const <Person>[] : rdWaitingChildren(pending);
    // Without Eltern the page waits for the waiting children and the
    // accounts too: else the empty card flashes before they arrive.
    final settled = parents != null && (parents.isNotEmpty || (_settled(users) && _settled(pending)));
    return RdManageListPage(
      title: rdManageTitle(l10n, RdManageEntry.parents),
      // A row of Rollen und Rechte: back leads there, also on wide screens.
      backLabel: rdManageTitle(l10n, RdManageEntry.rolesPermissions),
      onBack: () => rdBack(context, RedesignRoutes.rolePermissions),
      backInSplit: true,
      intro: l10n.redesignParentsListIntro,
      sections: !settled
          ? null
          : [
              RdManageListSection(
                key: 'pending',
                title: l10n.redesignParentsListPending,
                items: [
                  for (final child in waiting)
                    RdManageListItem(
                      id: 'pending-${child.id}',
                      title: child.fullName,
                      subtitle: l10n.redesignParentsListPendingFrom(_parentName(parentRegistrationOf(child)!)),
                      onTap: () => context.push(RedesignRoutes.approvalReview(child.id!)),
                    ),
                ],
              ),
              RdManageListSection(
                key: 'parents',
                title: l10n.rolesParents,
                items: [
                  for (final p in parents)
                    RdManageListItem(
                      id: p.id ?? p.email,
                      title: p.fullName,
                      subtitle: p.email,
                      onTap: () => _onTap(context, ref, p),
                    ),
                ],
              ),
              _accountsSection(l10n.redesignParentsListAccounts, accounts),
            ],
      loadFailed: async.hasError && !async.isLoading,
      onRetry: () => ref.invalidate(parentsProvider),
      emptyText: l10n.redesignParentsListEmpty,
      emptyState: _ParentsEmptyCard(
        onShare: () => showRdInviteSheet(context),
        onInvite: () => _showAddParentDialog(context, ref),
      ),
      addLabel: l10n.redesignParentsListAdd,
      onAdd: !settled ? null : () => _add(context, ref),
      onRefresh: () async {
        ref.invalidate(parentsProvider);
        ref.invalidate(tenantUsersProvider);
        ref.invalidate(realtimePendingPlayersProvider);
        await ref.read(parentsProvider.future).catchError((_) => const <ParentModel>[]);
      },
    );
  }

  /// "+": the sign-up link (parents register their child, "Mein Kind") or
  /// the invitation by e-mail.
  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final choice = await showAppActionSheet<_AddParent>(
      context,
      title: l10n.redesignParentsListAdd,
      actions: [
        AppActionSheetAction(value: _AddParent.link, icon: Icons.ios_share, label: l10n.parentRegisterShareButton),
        AppActionSheetAction(value: _AddParent.email, icon: Icons.mail_outline, label: l10n.parentRegisterInviteByEmail),
      ],
    );
    if (!context.mounted) return;
    switch (choice) {
      case _AddParent.link:
        await showRdInviteSheet(context);
      case _AddParent.email:
        await _showAddParentDialog(context, ref);
      case null:
        break;
    }
  }

  /// Loaded, or failed (then it simply shows nothing).
  static bool _settled(AsyncValue<Object?> async) => rdHasLoadedValue(async) || (async.hasError && !async.isLoading);

  Future<void> _onTap(BuildContext context, WidgetRef ref, ParentModel parent) async {
    // TENANT: bound to the group of the shown list before the first await.
    final repo = ref.read(parentRepositoryWithTenantProvider);
    if (!await rdConfirmRemoveAction(context, parent.fullName, context.l10n.redesignParentsListRemove)) return;
    if (context.mounted) await _removeParentWithConfirmation(context, ref, parent, repo: repo);
  }
}

enum _AddParent { link, email }

/// The name of the Elternteil, or the e-mail when the marker has no name.
String _parentName(ParentRegistration parent) => parent.fullName.isEmpty ? parent.email : parent.fullName;

/// The children that Eltern registered via the link ("Mein Kind") and that
/// wait for approval. Empty while the persons load or cannot be read.
List<Person> rdWaitingChildren(AsyncValue<List<Person>> pending) => [
  for (final p in rdLoadedValue(pending) ?? const <Person>[])
    if (p.pending && p.id != null && parentRegistrationOf(p) != null) p,
];

/// Empty Eltern page: how Eltern get in (the link, "Mein Kind", then the
/// approval) with the link as main action and the e-mail invitation as the
/// second one.
class _ParentsEmptyCard extends StatelessWidget {
  const _ParentsEmptyCard({required this.onShare, required this.onInvite});

  final VoidCallback onShare;
  final VoidCallback onInvite;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    return RdCard(
      key: const Key('rd-parents-empty'),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: p.soft, shape: BoxShape.circle),
              child: Icon(Icons.favorite_border, size: 26, color: p.primary),
            ),
          ),
          const SizedBox(height: 14),
          Text(l10n.redesignParentsListEmpty, style: RdType.section(p), textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(l10n.redesignParentsListEmptyHint, style: RdType.meta(p, size: 14), textAlign: TextAlign.center),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: RdPrimaryButton(
              key: const Key('rd-parents-share'),
              label: l10n.parentRegisterShareButton,
              icon: Icons.ios_share,
              onPressed: onShare,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: RdOutlineButton(
              key: const Key('rd-parents-invite'),
              label: l10n.parentRegisterInviteByEmail,
              icon: Icons.mail_outline,
              onPressed: onInvite,
            ),
          ),
        ],
      ),
    );
  }
}

/// REDESIGN: Verwaltung › Beobachter in the template "Verwaltungsliste"
/// (leads only). Like [RdParentsPage].
class RdViewersPage extends ConsumerWidget {
  const RdViewersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final async = ref.watch(viewersProvider);
    // TENANT: never the old group's list after a group or account switch.
    final viewers = rdLoadedValue(async);
    final accounts = viewers == null
        ? const <TenantUser>[]
        : rdRoleAccountsWithoutEntry(ref.watch(tenantUsersProvider), Role.viewer, {for (final v in viewers) v.appId});
    return RdManageListPage(
      title: rdManageTitle(l10n, RdManageEntry.viewers),
      // A row of Rollen und Rechte: back leads there, also on wide screens.
      backLabel: rdManageTitle(l10n, RdManageEntry.rolesPermissions),
      onBack: () => rdBack(context, RedesignRoutes.rolePermissions),
      backInSplit: true,
      intro: l10n.redesignViewersListIntro,
      sections: viewers == null
          ? null
          : [
              RdManageListSection(
                items: [
                  for (final v in viewers)
                    RdManageListItem(
                      id: v.id ?? v.email,
                      title: v.fullName,
                      subtitle: v.email,
                      onTap: () => _onTap(context, ref, v),
                    ),
                ],
              ),
              _accountsSection(l10n.redesignViewersListAccounts, accounts),
            ],
      loadFailed: async.hasError && !async.isLoading,
      onRetry: () => ref.invalidate(viewersProvider),
      emptyText: l10n.redesignViewersListEmpty,
      emptyIcon: Icons.visibility_outlined,
      addLabel: l10n.redesignViewersListAdd,
      onAdd: viewers == null ? null : () => _showAddViewerDialog(context, ref),
      onRefresh: () async {
        ref.invalidate(viewersProvider);
        ref.invalidate(tenantUsersProvider);
        await ref.read(viewersProvider.future).catchError((_) => const <Viewer>[]);
      },
    );
  }

  Future<void> _onTap(BuildContext context, WidgetRef ref, Viewer viewer) async {
    // TENANT: bound to the group of the shown list before the first await.
    final repo = ref.read(viewerRepositoryWithTenantProvider);
    if (!await rdConfirmRemoveAction(context, viewer.fullName, context.l10n.redesignViewersListRemove)) return;
    if (context.mounted) await _removeViewerWithConfirmation(context, ref, viewer, repo: repo);
  }
}

/// The accounts of the group with [role] that no entry of the list stands
/// for ([entryAppIds]: the accounts of the invited Eltern / Beobachter). A
/// role given another way (e.g. changed in the user list) wrote no entry,
/// so the list looked empty although somebody has that access. Empty while
/// the accounts load or cannot be read.
List<TenantUser> rdRoleAccountsWithoutEntry(AsyncValue<List<TenantUser>> users, Role role, Set<String> entryAppIds) => [
  for (final u in rdLoadedValue(users) ?? const <TenantUser>[])
    if (u.roleEnum == role && u.userId != superDeveloperUserId && !entryAppIds.contains(u.userId)) u,
];

/// The accounts without an entry as an own section (name unknown: only the
/// e-mail; nothing to remove here, the entry is missing).
RdManageListSection _accountsSection(String title, List<TenantUser> accounts) => RdManageListSection(
  key: 'accounts',
  title: title,
  items: [
    for (final u in accounts)
      RdManageListItem(id: 'account-${u.userId}', title: u.email ?? '–', icon: Icons.person_outline),
  ],
);

/// Action sheet of a row with the one action "… entfernen"; true when it
/// was chosen (the old confirmation follows).
Future<bool> rdConfirmRemoveAction(BuildContext context, String title, String label) async {
  final remove = await showAppActionSheet<bool>(
    context,
    title: title,
    actions: [
      AppActionSheetAction(value: true, icon: Icons.person_remove_outlined, label: label, destructive: true),
    ],
  );
  return remove == true;
}

Future<({String email, String firstName, String lastName})?> _showInviteDialog(
  BuildContext context, {
  required String title,
}) async {
  final emailController = TextEditingController();
  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  final confirmed = await showAppDialog<bool>(
    context: context,
    builder: (ctx) => AppAlertDialog(
      title: Text(title),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: emailController,
              decoration: InputDecoration(
                labelText: context.l10n.settingsEmailAddress,
                prefixIcon: const Icon(Icons.email),
              ),
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return context.l10n.settingsFlutterEmailRequired;
                }
                if (!value.contains('@')) {
                  return context.l10n.registerModalInvalidEmail;
                }
                return null;
              },
            ),
            const SizedBox(height: AppDimensions.paddingM),
            TextFormField(
              controller: firstNameController,
              decoration: InputDecoration(
                labelText: context.l10n.peopleFirstName,
                prefixIcon: const Icon(Icons.person),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return context.l10n.settingsFlutterFirstNameRequired;
                }
                return null;
              },
            ),
            const SizedBox(height: AppDimensions.paddingM),
            TextFormField(
              controller: lastNameController,
              decoration: InputDecoration(
                labelText: context.l10n.peopleLastName,
                prefixIcon: const Icon(Icons.person_outline),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return context.l10n.settingsFlutterLastNameRequired;
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(context.l10n.commonCancel),
        ),
        ElevatedButton(
          onPressed: () {
            if (formKey.currentState?.validate() ?? false) {
              Navigator.of(ctx).pop(true);
            }
          },
          child: Text(context.l10n.settingsInvite),
        ),
      ],
    ),
  );

  if (confirmed != true) return null;
  return (
    email: emailController.text,
    firstName: firstNameController.text,
    lastName: lastNameController.text,
  );
}

Future<void> _showAddParentDialog(BuildContext context, WidgetRef ref) async {
  // TENANT: both repositories bound before dialog.
  final repo = ref.read(parentRepositoryWithTenantProvider);
  final registration = ref.read(userRegistrationRepositoryWithTenantProvider);
  final values = await _showInviteDialog(context, title: context.l10n.settingsAddParent);
  if (values == null || !context.mounted) return;
  try {
    await ref.read(parentNotifierProvider.notifier).invite(
          email: values.email,
          firstName: values.firstName,
          lastName: values.lastName,
          repo: repo,
          registration: registration,
        );
    if (context.mounted) {
      ToastHelper.showSuccess(context, context.l10n.settingsUserCreated);
    }
  } on AccountFlowException catch (e) {
    if (context.mounted) ToastHelper.showError(context, e.message);
  } catch (e) {
    if (context.mounted) {
      ToastHelper.showError(context, context.l10n.settingsFlutterErrorDetail(friendlyErrorMessage(e)));
    }
  }
}

Future<void> _removeParentWithConfirmation(
  BuildContext context,
  WidgetRef ref,
  ParentModel parent, {
  required ParentRepository repo,
}) async {
  final confirmed = await showAppDialog<bool>(
    context: context,
    builder: (ctx) => AppAlertDialog(
      title: Text(context.l10n.settingsRemoveParent),
      content: Text(context.l10n.settingsRemoveMessage(parent.firstName)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(context.l10n.commonCancel),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(context.l10n.commonYes),
        ),
      ],
    ),
  );
  if (confirmed == true && context.mounted) {
    try {
      await ref.read(parentNotifierProvider.notifier).deleteParent(parent.id!, appId: parent.appId, repo: repo);
      if (context.mounted) {
        ToastHelper.showSuccess(context, context.l10n.settingsFlutterParentRemoved);
      }
    } catch (e) {
      if (context.mounted) {
        ToastHelper.showError(context, context.l10n.settingsFlutterErrorDetail(friendlyErrorMessage(e)));
      }
    }
  }
}

Future<void> _showAddViewerDialog(BuildContext context, WidgetRef ref) async {
  final repo = ref.read(viewerRepositoryWithTenantProvider);
  final registration = ref.read(userRegistrationRepositoryWithTenantProvider);
  final values = await _showInviteDialog(context, title: context.l10n.settingsAddViewer);
  if (values == null || !context.mounted) return;
  try {
    await ref.read(viewerNotifierProvider.notifier).invite(
          email: values.email,
          firstName: values.firstName,
          lastName: values.lastName,
          repo: repo,
          registration: registration,
        );
    if (context.mounted) {
      ToastHelper.showSuccess(context, context.l10n.settingsUserCreated);
    }
  } on AccountFlowException catch (e) {
    if (context.mounted) ToastHelper.showError(context, e.message);
  } catch (e) {
    if (context.mounted) {
      ToastHelper.showError(context, context.l10n.settingsFlutterErrorDetail(friendlyErrorMessage(e)));
    }
  }
}

Future<void> _removeViewerWithConfirmation(
  BuildContext context,
  WidgetRef ref,
  Viewer viewer, {
  required ViewerRepository repo,
}) async {
  final confirmed = await showAppDialog<bool>(
    context: context,
    builder: (ctx) => AppAlertDialog(
      title: Text(context.l10n.settingsRemoveViewer),
      content: Text(context.l10n.settingsRemoveMessage(viewer.firstName)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(context.l10n.commonCancel),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(context.l10n.commonYes),
        ),
      ],
    ),
  );
  if (confirmed == true && context.mounted) {
    try {
      await ref.read(viewerNotifierProvider.notifier).deleteViewer(viewer.id!, appId: viewer.appId, repo: repo);
      if (context.mounted) {
        ToastHelper.showSuccess(context, context.l10n.settingsFlutterViewerRemoved);
      }
    } catch (e) {
      if (context.mounted) {
        ToastHelper.showError(context, context.l10n.settingsFlutterErrorDetail(friendlyErrorMessage(e)));
      }
    }
  }
}
