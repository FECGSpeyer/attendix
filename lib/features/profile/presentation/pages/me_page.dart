import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/supabase_config.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers/account_switch_providers.dart';
import '../../../../core/providers/dashboard_providers.dart';
import '../../../../core/providers/debug_providers.dart';
import '../../../../core/providers/locale_provider.dart';
import '../../../../core/providers/parent_providers.dart' show ownParentProvider;
import '../../../../data/models/parent/parent_model.dart' show ParentModelExtension;
import '../../../../core/providers/player_absence_providers.dart';
import '../../../../core/providers/profile_providers.dart';
import '../../../../core/providers/appearance_providers.dart';
import '../../../../core/providers/role_permission_providers.dart';
import '../../../../core/providers/self_service_providers.dart';
import '../../../../core/providers/shorebird_providers.dart';
import '../../../../core/providers/tenant_providers.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/router/route_access.dart' show canOpenSongsTab;
import '../../../../core/services/app_update_service.dart';
import '../../../../core/theme/app_palette.dart' show RdPalette;
import '../../../../core/theme/design_theme.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/dialogs/native_app_ad.dart' show downloadWindowsApp, isWindowsBrowser;
import '../../../../shared/widgets/display/avatar.dart';
import '../../../../shared/widgets/sheets/feedback_sheet.dart';
import '../../../../shared/widgets/sheets/version_history_sheet.dart';
import '../widgets/account_dialogs.dart';
import '../widgets/master_data_sheet.dart';
import '../widgets/profile_helpers.dart';
import '../../../self_service/presentation/widgets/self_service_absences.dart';
import '../../../settings/presentation/widgets/calendar_subscription_dialog.dart';
import '../../../assistant/presentation/widgets/assistant_entry_card.dart';
import '../../../today/data/providers/today_providers.dart'
    show OwnGroupRate, isOwnRateGroup, rdOwnOtherGroupRatesProvider, rdOwnSeasonRateProvider, rdSignoutDataProvider;
import '../../../settings/data/manage_logic.dart';
import '../../../../core/logic/words.dart';
import '../../../../shared/widgets/components/actions.dart';
import '../../../settings/presentation/widgets/manage/manage_entries.dart';
import '../../../../shared/widgets/components/account_switch.dart';
import '../../../attendance/presentation/widgets/event/absence_sheet.dart';
import '../../../../shared/widgets/components/group_switch.dart';
import '../../../../shared/widgets/components/logo.dart';
import '../../../../shared/widgets/components/components.dart';
import '../../../songs/presentation/widgets/work/work_files.dart' show rdWorkFilesMinWidth, showRdWorkFilesShortcuts;
import '../../../practice/data/practice_settings.dart' show practiceSettingsProvider;
import '../../../practice/presentation/widgets/practice_section.dart';
import '../../../welcome/presentation/pages/welcome_tour_page.dart' show showWelcomeTour;
import 'appearance_page.dart' show rdModeName, rdWorldName;

part 'me_page_attendance.dart';

/// REDESIGN: tab "Mehr" (canvas E1): own profile, things for me, the app,
/// help and the account. Verwaltung leads to the old settings sorted into
/// six areas (rd_manage_page.dart).

/// Desktop and web (where the Werk file table and its keys are used).
bool get _hasKeyboard =>
    kIsWeb ||
    defaultTargetPlatform == TargetPlatform.macOS ||
    defaultTargetPlatform == TargetPlatform.windows ||
    defaultTargetPlatform == TargetPlatform.linux;

class RdMePage extends ConsumerWidget {
  const RdMePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final role = ref.watch(effectiveRoleProvider);
    final tenant = ref.watch(currentTenantProvider);
    final tenants = ref.watch(userTenantsProvider).valueOrNull ?? const [];
    final player = ref.watch(currentSelfServicePlayerProvider).valueOrNull;
    final settings = ref.watch(redesignSettingsProvider);
    final isLead = role.isAdmin || role.isResponsible;
    final access = ref.watch(rdManageAccessProvider);
    final showManage = rdShowsManage(access);
    final kind = ref.watch(rdGroupKindProvider);
    final myGroupTitle = l10n.rdWordsMyGroup(kind);
    final tenantLogo = tenant == null
        ? ''
        : (tenant.shortName.isNotEmpty ? tenant.shortName : tenant.longName);
    // What other roles had in the Verwaltung sits here now (canvas
    // "Nachher · Ich"): Meine Stimme, Team and, without a Werke tab, Dateien.
    final showVoice = role.canSeeVoiceLeaderSettings && tenant?.type != 'general';
    final showFiles = rdMeShowsFiles(
      canAccessFiles: ref.watch(canAccessFilesProvider),
      hasWorksTab: canOpenSongsTab(role) && tenant?.type != 'general',
    );
    final hasGroupSection = showManage || showVoice || access.showTeam || showFiles;
    final canReportAbsence = player != null && ref.watch(canSelfReportAbsenceProvider);
    final canPause = player != null && ref.watch(canSelfPauseProvider);
    final language = ref.watch(localeProvider).languageCode;
    final accountCount = ref.watch(savedAccountsProvider).valueOrNull?.length ?? 0;
    final appearance = settings.world.alwaysDark
        ? rdWorldName(l10n, settings.world)
        : '${rdWorldName(l10n, settings.world)} · ${rdModeName(l10n, settings.mode)}';

    return RdPage(
      head: const RdTabGroupHead(orElse: SizedBox(height: 8)),
      children: [
        Semantics(
          header: true,
          child: Text(l10n.redesignTabMe, style: RdType.largeTitle(p)),
        ),
        const SizedBox(height: 18),
        const _ProfileCard(),
        // Chat-Assistent: coloured card right under the profile.
        const AssistantEntryCard(margin: EdgeInsets.only(top: 16)),
        // Metronom (and later Stimmgerät) for people who play an instrument.
        const PracticeSection(),
        if (hasGroupSection) ...[
          const SizedBox(height: 20),
          RdGroupLabel(myGroupTitle),
          RdGroupedList(
            children: [
              if (showManage)
                RdListRow(
                  leading: tenantLogo.isNotEmpty
                      ? RdInitials(rdInitialsOf(tenantLogo), size: 32, square: true)
                      : const RdRowIcon(Icons.tune),
                  title: myGroupTitle,
                  subtitle: l10n.redesignMeAdminHint(kind),
                  // `go`, like the sidebar: the same page on wide screens
                  // ("Übersicht" on top, no duplicate entries). Verwaltung is
                  // a child of /ich, so back still leads here.
                  onTap: () => context.go(RedesignRoutes.manage),
                ),
              if (showVoice)
                RdListRow(
                  leading: const RdRowIcon(Icons.people_outline),
                  title: l10n.settingsMyVoice,
                  onTap: () => context.push('/settings/voice-leader?from=ich'),
                ),
              if (access.showTeam)
                RdListRow(
                  leading: const RdRowIcon(Icons.supervised_user_circle_outlined),
                  title: l10n.rdAdminTeam,
                  subtitle: l10n.rdAdminTeamHint,
                  onTap: () => context.push(rdTeamRoute),
                ),
              if (showFiles)
                RdListRow(
                  leading: const RdRowIcon(Icons.folder_outlined),
                  title: l10n.rdAdminFiles,
                  onTap: () => context.push('/settings/files'),
                ),
            ],
          ),
        ],
        const SizedBox(height: 20),
        RdGroupLabel(l10n.redesignMeForMe),
        RdGroupedList(
          children: [
            if (canReportAbsence)
              RdListRow(
                leading: const RdRowIcon(Icons.event_busy_outlined),
                title: l10n.redesignMeAbsence,
                onTap: () => showRdAbsenceSheet(
                  context,
                  ref,
                  player,
                  canSelfPause: ref.read(canSelfPauseProvider),
                ),
              ),
            if (canPause)
              RdListRow(
                leading: RdRowIcon(player.paused ? Icons.play_circle_outline : Icons.pause_circle_outline),
                title: player.paused ? l10n.signoutEndPause : l10n.signoutPause,
                onTap: () => player.paused
                    ? selfServiceUnpause(context, ref, player)
                    : selfServicePause(context, ref, player),
              ),
            // Everyone who had the old settings page (incl. parents and
            // viewers) keeps the notification settings.
            if (!role.isApplicant)
              RdListRow(
                leading: const RdRowIcon(Icons.notifications_outlined),
                title: l10n.redesignMeNotifications,
                onTap: () => context.push(RedesignRoutes.notifications),
              ),
            if (!role.isApplicant)
              RdListRow(
                leading: const RdRowIcon(Icons.calendar_month_outlined),
                title: l10n.redesignMeCalendar,
                onTap: () => showCalendarSubscriptionDialog(context, ref),
              ),
            RdListRow(
              leading: const RdRowIcon(Icons.apps),
              title: l10n.redesignMeGroups,
              value: tenants.length > 1
                  ? l10n.redesignMeGroupsCount(tenants.length)
                  : (tenant?.shortName ?? ''),
              onTap: () => showRdGroupSwitchSheet(context),
            ),
          ],
        ),
        const SizedBox(height: 20),
        RdGroupLabel(l10n.redesignMeApp),
        RdGroupedList(
          children: [
            RdListRow(
              leading: const RdRowIcon(Icons.palette_outlined),
              title: l10n.redesignAppearanceTitle,
              value: appearance,
              onTap: () => context.push(RedesignRoutes.appearance),
            ),
            RdListRow(
              leading: const RdRowIcon(Icons.timer_outlined),
              title: l10n.practiceSetting,
              value: practiceModeName(l10n, ref.watch(practiceSettingsProvider.select((s) => s.mode))),
              onTap: () => showPracticeModeSheet(context, ref),
            ),
            if (enabledLanguages.length > 1)
              RdListRow(
                leading: const RdRowIcon(Icons.translate),
                title: l10n.settingsLanguageTitle,
                value: languageNames[language] ?? language,
                onTap: () => _pickLanguage(context, ref, language),
              ),
          ],
        ),
        const SizedBox(height: 20),
        RdGroupLabel(l10n.redesignMeHelp),
        RdGroupedList(
          children: [
            RdListRow(
              leading: const RdRowIcon(Icons.help_outline),
              title: l10n.settingsHelp,
              onTap: () => context.push('/settings/help'),
            ),
            // WELCOME_TOUR: the tour from the first start, again on demand.
            if (!role.isApplicant)
              RdListRow(
                key: const Key('me-welcome-tour'),
                leading: const RdRowIcon(Icons.explore_outlined),
                title: l10n.welcomeTourReopen,
                subtitle: l10n.welcomeTourReopenHint,
                onTap: () => showWelcomeTour(context),
              ),
            // Keys of the Werk file table: editors on devices with a
            // keyboard (desktop, web); the table shows once the Werk column
            // is wide enough. Kept here, off the main UI.
            // Not in a phone's browser: the table never shows there.
            if (isLead && _hasKeyboard && MediaQuery.sizeOf(context).width >= rdWorkFilesMinWidth)
              RdListRow(
                leading: const RdRowIcon(Icons.keyboard_outlined),
                title: l10n.redesignFilesShortcuts,
                onTap: () => showRdWorkFilesShortcuts(context),
              ),
            RdListRow(
              leading: const RdRowIcon(Icons.chat_bubble_outline),
              title: l10n.redesignMeFeedback,
              onTap: () => showFeedbackSheet(context),
            ),
            RdListRow(
              leading: const RdRowIcon(Icons.new_releases_outlined),
              title: l10n.redesignMeWhatsNew,
              // SHOREBIRD: "5.0.0 (Patch 2)" while a code push patch runs
              value: ref.watch(appVersionLabelProvider),
              onTap: () => showVersionHistorySheet(context),
            ),
            // WINDOWS_APP: in a browser on a Windows PC, the Windows app.
            if (isWindowsBrowser)
              RdListRow(
                leading: const RdRowIcon(Icons.desktop_windows_outlined),
                title: l10n.windowsAppMeDownload,
                showChevron: false,
                onTap: downloadWindowsApp,
              ),
            // Like the old settings: "Update installieren" while a new web
            // version is waiting, "Administration" for developers.
            if (ref.watch(appUpdateAvailableProvider))
              RdListRow(
                leading: RdRowIcon(Icons.cloud_download_outlined, color: p.present, background: p.presentSoft),
                title: l10n.settingsInstallUpdate,
                titleColor: p.present,
                showChevron: false,
                onTap: () => ref.read(appUpdateServiceProvider).applyUpdate(),
              ),
            if (ref.watch(isSuperDeveloperProvider))
              RdListRow(
                leading: const RdRowIcon(Icons.construction_outlined),
                title: l10n.adminTitle,
                onTap: () => context.push('/settings/administration'),
              ),
          ],
        ),
        const SizedBox(height: 20),
        RdGroupLabel(l10n.redesignMeAccount),
        RdGroupedList(
          children: [
            // ACCOUNT_SWITCH: saved accounts of this device (developer
            // mode only, see developerModeStorageKey).
            if (ref.watch(developerModeProvider))
              RdListRow(
                leading: const RdRowIcon(Icons.switch_account_outlined),
                title: l10n.redesignAccountsTitle,
                value: accountCount > 1 ? l10n.redesignAccountsCount(accountCount) : null,
                onTap: () => showRdAccountSwitchSheet(context),
              ),
            RdListRow(
              leading: const RdRowIcon(Icons.key_outlined),
              title: l10n.settingsChangePassword,
              onTap: () => showChangePasswordDialog(context),
            ),
            RdListRow(
              leading: RdRowIcon(Icons.logout, color: p.absent, background: p.absentSoft),
              title: l10n.redesignMeLogout,
              titleColor: p.absent,
              showChevron: false,
              onTap: () => rdLogout(context, ref),
            ),
          ],
        ),
        // Like the old settings (and required by the App Store): the
        // account can be deleted from the app.
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: () => context.push('/settings/delete-account'),
            style: TextButton.styleFrom(foregroundColor: p.text2),
            child: Text(
              l10n.settingsDeleteAccount,
              style: const TextStyle(fontSize: 13, decoration: TextDecoration.underline),
            ),
          ),
        ),
        const SizedBox(height: 20),
        const _VersionFooter(),
      ],
    );
  }

  Future<void> _pickLanguage(BuildContext context, WidgetRef ref, String current) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      backgroundColor: context.rd.bg,
      builder: (sheet) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: RdGroupedList(
            children: [
              for (final lang in enabledLanguages)
                RdListRow(
                  title: languageNames[lang] ?? lang,
                  selected: lang == current,
                  showChevron: false,
                  trailing: lang == current
                      ? Icon(Icons.check_circle, color: sheet.rd.primary)
                      : null,
                  onTap: () {
                    Navigator.of(sheet).pop();
                    if (lang != current) {
                      ref.read(localeProvider.notifier).setLanguage(lang);
                    }
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Logo and version at the bottom. Tapping it 7× turns developer mode on
/// or off on this device (hidden on purpose, like Android's build number).
class _VersionFooter extends ConsumerStatefulWidget {
  const _VersionFooter();

  @override
  ConsumerState<_VersionFooter> createState() => _VersionFooterState();
}

class _VersionFooterState extends ConsumerState<_VersionFooter> {
  static const _tapsNeeded = 7;
  int _taps = 0;
  DateTime? _lastTap;

  void _onTap() {
    final now = DateTime.now();
    final last = _lastTap;
    _taps = last != null && now.difference(last) < const Duration(seconds: 2) ? _taps + 1 : 1;
    _lastTap = now;
    if (_taps < _tapsNeeded) return;
    _taps = 0;
    final enabled = !ref.read(developerModeProvider);
    unawaited(ref.read(developerModeProvider.notifier).setEnabled(enabled));
    ToastHelper.showInfo(
      context,
      enabled ? context.l10n.redesignDeveloperModeOn : context.l10n.redesignDeveloperModeOff,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _onTap,
      child: Column(
        children: [
          const Center(child: RdLogo(size: 44)),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Attendix ${AppConstants.displayVersion}',
              style: RdType.meta(p, size: 13),
            ),
          ),
        ],
      ),
    );
  }
}

/// Avatar, name, role and group; opens the own master data.
class _ProfileCard extends ConsumerWidget {
  const _ProfileCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final role = ref.watch(effectiveRoleProvider);
    final tenant = ref.watch(currentTenantProvider);
    final person = ref.watch(ownProfileProvider).valueOrNull?.person;
    final roleName = profileRoleName(role);
    final group = tenant?.shortName ?? '';
    final name = person == null ? '' : '${person.firstName} ${person.lastName}'.trim();
    // Own attendance (UX S1): until now only in the label of "Vergangen".
    final signout = role.canSeeSelfServiceTab ? ref.watch(rdSignoutDataProvider).valueOrNull : null;
    // The season's rate as the leads see it (person page, list), not the
    // separate count of "Meine Termine".
    final rate = role.canSeeSelfServiceTab ? ref.watch(rdOwnSeasonRateProvider).valueOrNull : null;
    final showAttendance = person != null && rate != null;
    // Member in other groups: their rates, folded by default; also when the
    // current group shows no rate (Leitung here, member elsewhere).
    final hasOtherGroups = (ref.watch(userTenantsProvider).valueOrNull ?? const [])
        .any((t) => isOwnRateGroup(t, tenant?.id));
    // ACCOUNT_SWITCH: name, role and group for the account switcher (no-op
    // when unchanged or when the account is not saved).
    // Only a loaded profile of THIS account (the old account's profile can
    // still be shown for a moment after a switch).
    final userId = ref.watch(currentAuthUserIdProvider);
    final profile = ref.watch(ownProfileProvider);
    String? accountName;
    if (userId != null &&
        name.isNotEmpty &&
        !profile.isLoading &&
        !profile.hasError &&
        person?.appId == userId &&
        tenant != null &&
        person?.tenantId == tenant.id) {
      accountName = name;
    } else if (userId != null && tenant != null && person == null && role.isParent) {
      // Parents have no person of their own: their parent entry's name
      // (read only, same checks: loaded, this account, this group).
      final parentValue = ref.watch(ownParentProvider);
      final parent = parentValue.valueOrNull;
      if (!parentValue.isLoading &&
          !parentValue.hasError &&
          parent != null &&
          parent.appId == userId &&
          parent.tenantId == tenant.id &&
          parent.fullName.trim().isNotEmpty) {
        accountName = parent.fullName.trim();
      }
    }
    if (userId != null && accountName != null) {
      final label = [roleName, group].where((s) => s.isNotEmpty).join(' · ');
      final service = ref.read(accountSwitchServiceProvider);
      final n = accountName;
      scheduleMicrotask(() => service.updateProfile(userId, name: n, label: label).catchError((_) {}));
    }

    final header = Row(
      children: [
        Avatar(
          imageUrl: person != null && hasCustomProfileImage(person.img) ? person.img : null,
          firstName: person?.firstName ?? '',
          lastName: person?.lastName ?? '',
          size: 56,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name.isEmpty ? context.l10n.redesignEventsYou : name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: RdType.cardTitle(p),
              ),
              const SizedBox(height: 2),
              Text([roleName, group].where((s) => s.isNotEmpty).join(' · '), style: RdType.meta(p)),
            ],
          ),
        ),
        if (person != null) Icon(Icons.chevron_right, color: p.text2),
      ],
    );

    return RdCard(
      onTap: person == null ? null : () => showMasterDataSheet(context),
      child: !showAttendance && !hasOtherGroups
          ? header
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                if (showAttendance) ...[
                  const SizedBox(height: 16),
                  _OwnAttendance(percent: rate, lateCount: signout?.lateCount ?? 0),
                ] else
                  const SizedBox(height: 8),
                if (hasOtherGroups) _OtherGroupsAttendance(alone: !showAttendance),
              ],
            ),
    );
  }
}

/// "87 % · Deine Anwesenheit" with a bar, below the profile.
class _OwnAttendance extends StatelessWidget {
  const _OwnAttendance({required this.percent, required this.lateCount});

  final int percent;
  final int lateCount;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final color = _rateColor(p, percent);
    final hint = [l10n.rdTextMeAttendanceSeason, if (lateCount > 0) l10n.redesignMeAttendanceLate(lateCount)].join(' · ');
    return Semantics(
      label: '$hint: $percent %',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('$percent %', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: color)),
              const SizedBox(width: 8),
              Expanded(child: Text(hint, style: RdType.meta(p))),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: percent.clamp(0, 100) / 100,
              minHeight: 8,
              color: color,
              backgroundColor: p.track,
            ),
          ),
        ],
      ),
    );
  }
}
