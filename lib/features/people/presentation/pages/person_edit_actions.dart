part of 'person_edit_page.dart';

extension _RdPersonEditActions on _RdPersonEditPageState {
  // ---------------------------------------------------------------------
  // Actions (same calls as the person page of the normal app)
  // ---------------------------------------------------------------------

  Future<void> _changeRole(Person person) async {
    if (!ref.read(currentRoleProvider).isConductor) {
      ToastHelper.showError(context, context.l10n.personFlutterNoPermissionRoles);
      return;
    }
    // Bind the tenant repository before the first await (tenant switch).
    final repo = ref.read(userRegistrationRepositoryWithTenantProvider);
    // The role could not be read: no change on a guess (the checks for the
    // own and the last admin need the real one). Loaded again for next time.
    if (_roleUnknown) {
      ToastHelper.showError(context, context.l10n.redesignTodayLoadFailed);
      if (!_loadingRole) unawaited(_loadUserRole(person));
      return;
    }
    final current = _userRole ?? Role.player;
    // Mitglied, Verantwortlicher, Helfer; Stimmführer is the switch at the
    // person (a Zusatz): for them Mitglied and Helfer become the Stimmführer
    // roles. Admins may also make the person an Admin (like "+" in
    // Verwaltung › Admins, which only Admins have). Another current role
    // stays visible.
    final leader = person.isLeader && !_general;
    final roles = <Role>[
      Role.player,
      Role.responsible,
      Role.helper,
      if (ref.read(currentRoleProvider).isAdmin) Role.admin,
    ];
    final shown = rdBaseRole(current);
    if (!roles.contains(shown)) roles.add(shown);
    final picked = await showAppActionSheet<Role>(
      context,
      title: context.l10n.personRole,
      actions: [for (final r in roles) AppActionSheetAction(value: r, label: UserRegistrationRepository.roleText(r))],
    );
    if (picked == null || !mounted) return;
    final role = leader ? (rdLeaderRoleFor(picked) ?? picked) : picked;
    if (role == current) return;
    if (person.appId == null || !repo.hasTenantId) return;
    // Like the user management: the own admin role cannot be removed here
    // and the last admin cannot be downgraded.
    if (current == Role.admin && role != Role.admin) {
      if (person.appId == ref.read(currentAuthUserIdProvider)) {
        ToastHelper.showError(context, context.l10n.rdPeopleRoleOwnAdmin);
        return;
      }
      final List<TenantUser> users;
      try {
        // Read again: the cached list may be older than an admin change
        // made elsewhere.
        users = await ref.refresh(tenantUsersProvider.future);
      } catch (e) {
        if (mounted) ToastHelper.showError(context, context.l10n.peopleFlutterErrorWith(friendlyErrorMessage(e)));
        return;
      }
      if (!mounted) return;
      if (users.where((u) => u.roleEnum == Role.admin).length <= 1) {
        ToastHelper.showError(context, context.l10n.settingsFlutterUserMgmtLastAdmin);
        return;
      }
    }
    try {
      await repo.updateTenantUserRole(person.appId!, role);
      _container.invalidate(tenantUsersProvider);
      // Verwaltung › Admins lists the Admins by their own provider.
      if (role == Role.admin || current == Role.admin) _container.invalidate(adminsProvider);
      if (!mounted) return;
      _update(() => _userRole = role);
      ToastHelper.showSuccess(context, context.l10n.personRoleUpdated);
    } catch (e) {
      if (mounted) ToastHelper.showError(context, context.l10n.peopleFlutterErrorWith(friendlyErrorMessage(e)));
    }
  }

  Future<void> _unlinkAccount(Person person) async {
    final confirmed = await DialogHelper.showConfirmation(
      context,
      title: context.l10n.personRemoveAccount,
      message: context.l10n.personRemoveAccountMessage,
      // Beta: the button names what happens, never "Ja".
      confirmText: context.l10n.commonRemove,
      cancelText: context.l10n.commonCancel,
    );
    if (!confirmed || !mounted) return;
    if (!ref.read(currentRoleProvider).isConductor) {
      ToastHelper.showError(context, context.l10n.personFlutterNoPermissionUnlink);
      return;
    }
    if (DemoGuard.blocked()) return; // DEMO_GUARD
    try {
      await ref.read(playerNotifierProvider.notifier).unlinkAccount(person);
      _container.invalidate(personProvider(_personId));
      _container.invalidate(currentSelfServicePlayerProvider);
      if (mounted) ToastHelper.showSuccess(context, context.l10n.personUserRemoved);
    } catch (_) {
      if (mounted) ToastHelper.showError(context, context.l10n.personUserRemoveFailed);
    }
  }


  Future<void> _createAccount(Person person) async {
    if (_creatingAccount) return;
    if (!ref.read(currentRoleProvider).isConductor) {
      ToastHelper.showError(context, context.l10n.personFlutterNoPermissionCreateAccount);
      return;
    }
    final email = person.email;
    if (email == null || email.isEmpty) {
      ToastHelper.showError(context, context.l10n.personFlutterNoEmail);
      return;
    }
    final confirmed = await DialogHelper.showConfirmation(
      context,
      title: context.l10n.personFlutterCreateAccountQuestion,
      message: context.l10n.personFlutterCreateAccountMessage(person.fullName, email),
      confirmText: context.l10n.personFlutterCreateAccount,
      cancelText: context.l10n.commonCancel,
    );
    if (!confirmed || !mounted) return;
    _creatingAccount = true;
    try {
      // AUTH: attendix-user Edge Function; Verantwortlicher for the main
      // group, otherwise Spieler (Ionic).
      await ref.read(accountCreationNotifierProvider.notifier).createAccount(person);
      _container.invalidate(personProvider(_personId));
      if (mounted) ToastHelper.showSuccess(context, context.l10n.personFlutterAccountCreatedMail);
    } catch (e) {
      if (mounted) {
        ToastHelper.showError(
            context, context.l10n.personFlutterCreateAccountFailed('${person.firstName} ${person.lastName}', e));
      }
    } finally {
      _creatingAccount = false;
    }
  }

  Future<void> _searchOtherInstance(Person person) async {
    try {
      final linked = await searchPersonInOtherInstance(
        context,
        ref,
        person,
        firstName: person.firstName,
        lastName: person.lastName,
        onNoMatch: () {
          if (mounted) ToastHelper.showError(context, context.l10n.redesignPersonFormNoMatchOther);
        },
      );
      if (!linked) return;
      _refresh();
      if (mounted) ToastHelper.showSuccess(context, context.l10n.personEmailUpdated);
    } catch (e) {
      if (mounted) ToastHelper.showError(context, context.l10n.peopleFlutterErrorWith(friendlyErrorMessage(e)));
    }
  }

  /// "Account" row: role (not in the main group, where it follows the
  /// group), help and unlinking.
  Future<void> _openAccount(Person person, {required bool isMainGroup}) async {
    final l10n = context.l10n;
    final email = (person.email ?? '').trim();
    final action = await showAppActionSheet<String>(
      context,
      title: l10n.rdPersonAccount,
      message: email.isEmpty ? null : l10n.rdPersonAccountSheetHint(email),
      actions: [
        if (!isMainGroup && !_loadingRole)
          AppActionSheetAction(
            value: 'role',
            icon: Icons.badge_outlined,
            label: l10n.personRole,
            subtitle: rdRoleLabel(_userRole ?? Role.player, isLeader: person.isLeader),
          ),
        AppActionSheetAction(value: 'help', icon: Icons.help_outline, label: l10n.personHelp),
        AppActionSheetAction(
          value: 'unlink',
          icon: Icons.link_off,
          label: l10n.personFlutterUnlinkAccount,
          destructive: true,
        ),
      ],
    );
    if (!mounted) return;
    switch (action) {
      case 'role':
        await _changeRole(person);
      case 'help':
        _showAccountHelp(person);
      case 'unlink':
        await _unlinkAccount(person);
    }
  }

  /// "Person löschen" deletes everything; the dialog says so and offers
  /// "Stattdessen Austritt eintragen" (keeps Verlauf and attendance).
  Future<void> _delete(Person person) async {
    final l10n = context.l10n;
    final choice = await showAppDialog<String>(
      context: context,
      builder: (ctx) => AppAlertDialog(
        title: Text(l10n.rdPersonDeleteTitle(person.firstName)),
        content: Text(l10n.rdPersonDeleteMessage),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.commonCancel)),
          // An applicant is not a member yet: no Austritt.
          if (!person.pending)
            TextButton(
              key: const Key('rd-person-delete-leave'),
              onPressed: () => Navigator.pop(ctx, 'leave'),
              child: Text(l10n.rdPersonDeleteInsteadLeave),
            ),
          TextButton(
            key: const Key('rd-person-delete-confirm'),
            onPressed: () => Navigator.pop(ctx, 'delete'),
            style: TextButton.styleFrom(foregroundColor: ctx.rd.absent),
            child: Text(l10n.rdPersonDeleteConfirm),
          ),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    final container = ProviderScope.containerOf(context, listen: false);
    if (choice == 'leave') {
      _saveTyped();
      await _settle();
      if (!mounted) return;
      final left = await rdLeavePerson(context, ref, _person ?? person);
      if (!left || !mounted) return;
      _deleted = true; // the person left this group's list
      context.go(RedesignRoutes.members);
      return;
    }
    try {
      await ref.read(playerNotifierProvider.notifier).deletePlayer(_personId, appId: person.appId);
      _deleted = true;
      rdRefreshPerson(container, person);
      if (!mounted) return;
      ToastHelper.showSuccess(context, l10n.rdPersonDeleted);
      context.go(RedesignRoutes.members);
    } catch (e) {
      if (mounted) ToastHelper.showError(context, l10n.peopleFlutterErrorWith(friendlyErrorMessage(e)));
    }
  }

  /// Ionic activate(): "Person reaktivieren" for archived persons.
  Future<void> _reactivate(Person person) async {
    final confirmed = await DialogHelper.showConfirmation(
      context,
      title: context.l10n.rdTextRestoreTitle(person.fullName),
      message: context.l10n.rdTextRestoreMessage,
      confirmText: context.l10n.redesignArchiveListRestore,
      cancelText: context.l10n.commonCancel,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref.read(playerNotifierProvider.notifier).reactivatePlayer(person);
      _container.invalidate(realtimePlayersProvider);
      _container.invalidate(personProvider(_personId));
      if (!mounted) return;
      ToastHelper.showSuccess(context, context.l10n.rdTextRestoreDone(person.fullName));
      _done();
    } catch (e) {
      if (mounted) ToastHelper.showError(context, context.l10n.peopleFlutterErrorWith(friendlyErrorMessage(e)));
    }
  }

  Future<void> _onAvatarTap(Person person) async {
    final hasImage = person.img != null && person.img!.isNotEmpty && !person.img!.contains('.svg');
    if (!hasImage) return replacePersonPhoto(context, ref, person);
    final action = await showAppActionSheet<String>(
      context,
      actions: [
        AppActionSheetAction(value: 'replace', icon: Icons.photo_camera_outlined, label: context.l10n.personReplace),
        AppActionSheetAction(value: 'remove', icon: Icons.delete_outline, label: context.l10n.commonRemove, destructive: true),
      ],
    );
    if (!mounted) return;
    switch (action) {
      case 'replace':
        await replacePersonPhoto(context, ref, person);
      case 'remove':
        await removePersonPhoto(context, ref, person);
    }
  }

  void _showAccountHelp(Person person) {
    showAppDialog<void>(
      context: context,
      builder: (ctx) => AppAlertDialog(
        title: Text(ctx.l10n.personHelp),
        content: Text([if (person.appId == null) ctx.l10n.personAccountHelp, ctx.l10n.redesignPersonFormExistingUserHint].join('\n\n')),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.l10n.commonClose))],
      ),
    );
  }

  /// Waits until every queued write finished (also the ones queued meanwhile).
  Future<void> _settle() async {
    while (true) {
      final queue = _queue;
      await queue;
      if (identical(queue, _queue)) return;
    }
  }

  /// "Fertig" and back: saves the typed text, waits for the e-mail (account
  /// question) and every queued write, then the page closes. Failures are
  /// shown as toasts while it is still open.
  Future<void> _done() async {
    if (_leaving) return;
    _leaving = true;
    final wasInvalid = _emailInvalid;
    FocusScope.of(context).unfocus();
    _saveTyped();
    await _saveEmail();
    await _settle();
    if (!mounted) return;
    // An invalid e-mail is shown once; "Fertig" again leaves without it.
    if (_emailInvalid && !wasInvalid) {
      _leaving = false;
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(RedesignRoutes.person(_personId));
    }
  }
}
