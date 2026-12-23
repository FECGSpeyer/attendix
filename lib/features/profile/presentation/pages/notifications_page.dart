import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/supabase_config.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/providers/live_activity_providers.dart';
import '../../../../core/providers/notification_settings_providers.dart';
import '../../../../core/providers/organisation_providers.dart';
import '../../../../core/providers/push_providers.dart';
import '../../../../core/providers/tenant_providers.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/services/error_reporter.dart';
import '../../../../core/services/live_activity_service.dart';
import '../../../../core/services/telegram_service.dart';
import '../../../../core/services/tracking/tracking_event.dart';
import '../../../../core/services/tracking/tracking_service.dart';
import '../../../../core/theme/design_theme.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../core/utils/dialog_helper.dart';
import '../../../../data/models/tenant/tenant.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/adaptive/adaptive.dart';
import '../../../../shared/widgets/adaptive/ion_loading.dart' show showIonLoading;
import '../../../../shared/widgets/components/components.dart';
import '../../../../shared/widgets/gemeinde_app_connect.dart';

/// REDESIGN: Ich › Benachrichtigungen (canvas "Benachrichtigungen"): the
/// settings of the old notifications page in three blocks (Wie, Für mich,
/// Als Leitung) plus the per-group switches. Same `notifications` row and
/// services as the old page; nothing new is stored.
class RdNotificationsPage extends ConsumerStatefulWidget {
  const RdNotificationsPage({super.key});

  @override
  ConsumerState<RdNotificationsPage> createState() => _RdNotificationsPageState();
}

class _RdNotificationsPageState extends ConsumerState<RdNotificationsPage> with WidgetsBindingObserver {
  NotificationConfig? _config;
  bool _loading = true;
  RealtimeChannel? _channel;

  /// The system (iOS/Android settings) blocks Attendix' notifications.
  bool _blocked = false;

  /// "Weitere" in "Für mich" is open.
  bool _showMore = false;

  /// The group whose switches are shown (several groups); null = the
  /// current group.
  int? _groupId;

  /// A link for Telegram is being created (no second request meanwhile).
  bool _creatingTelegramLink = false;

  /// Saves still running, and a counter of changes to [_config] by saves
  /// and realtime: a reload only applies when neither moved meanwhile, so it
  /// never undoes a change that is still being saved.
  int _pendingWrites = 0;
  int _configGeneration = 0;
  late final SupabaseClient _supabase;

  @override
  void initState() {
    super.initState();
    _supabase = ref.read(supabaseClientProvider);
    _load();
    _checkBlocked();
    WidgetsBinding.instance.addObserver(this);
  }

  /// Back from the system settings: the permission may have changed. Back
  /// from Telegram: the bot may have linked the chat while the realtime
  /// channel was paused in the background, so the settings are read again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    _checkBlocked();
    _reloadConfig();
  }

  /// Reads the settings again without the loading state; a failure keeps
  /// the shown settings (the realtime channel still updates them).
  Future<void> _reloadConfig() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null || _loading || _pendingWrites > 0) return;
    final generation = _configGeneration;
    try {
      final config = await ref.read(telegramServiceProvider).getNotificationConfig(userId);
      if (!mounted || _supabase.auth.currentUser?.id != userId) return;
      if (_pendingWrites > 0 || generation != _configGeneration) return;
      setState(() => _config = config);
      // The first load may have failed before the channel was opened.
      _subscribe(userId);
    } catch (_) {}
  }

  /// Runs a save of the settings (see [_pendingWrites]).
  Future<T> _writing<T>(Future<T> Function() write) async {
    _configGeneration++;
    _pendingWrites++;
    try {
      return await write();
    } finally {
      _pendingWrites--;
      _configGeneration++;
    }
  }

  Future<void> _checkBlocked() async {
    final blocked = await ref.read(pushServiceProvider).isBlockedBySystem();
    if (mounted && blocked != _blocked) setState(() => _blocked = blocked);
  }

  /// iOS: Attendix in the Settings app; macOS: the notification settings
  /// (legacy pane id: macOS 12, and still mapped by System Settings 13+)
  /// (try-catch: PWA/other platforms).
  Future<void> _openSystemSettings() async {
    try {
      await launchUrl(Uri.parse(defaultTargetPlatform == TargetPlatform.macOS
          ? 'x-apple.systempreferences:com.apple.preference.notifications'
          : 'app-settings:'));
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final channel = _channel;
    if (channel != null) _supabase.removeChannel(channel);
    super.dispose();
  }

  Future<void> _load() async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      setState(() => _loading = false);
      return;
    }
    try {
      final config = await ref.read(telegramServiceProvider).getNotificationConfig(user.id);
      if (!mounted) return;
      setState(() => _config = config);
      _subscribe(user.id);
    } catch (_) {
      if (mounted) ToastHelper.showError(context, context.l10n.notifFlutterUpdateFailed);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Live update when the Telegram bot links the chat (like the old page).
  void _subscribe(String userId) {
    _channel ??= _supabase
        .channel('rd-noti-$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: userId,
          ),
          callback: (payload) {
            final row = payload.newRecord;
            if (row.isNotEmpty && row['id'] == userId && mounted) {
              _configGeneration++;
              setState(() => _config = NotificationConfig.fromJson(row));
            }
          },
        )
        .subscribe();
  }

  Future<void> _update(NotificationConfig next) async {
    final previous = _config;
    setState(() => _config = next);
    // Read before the await: the page may be left while saving.
    final tracking = ref.read(trackingServiceProvider);
    try {
      await _writing(() => ref.read(telegramServiceProvider).updateNotificationConfig(next));
      tracking.track(
        TrackingEvent.notificationSettingsChanged,
        properties: {'enabled': next.enabled, 'pushEnabled': next.pushEnabled},
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _config = previous);
      ToastHelper.showError(context, context.l10n.notifFlutterUpdateFailed);
    }
  }

  Future<void> _togglePush(NotificationConfig config, bool enabled) async {
    setState(() => _config = config.copyWith(pushEnabled: enabled));
    try {
      await _writing(() => ref.read(pushServiceProvider).togglePush(enabled, rethrowErrors: true));
      // Turning push on may have just shown (and been refused at) the
      // system prompt.
      if (mounted) await _checkBlocked();
    } catch (_) {
      if (!mounted) return;
      setState(() => _config = config);
      ToastHelper.showError(context, context.l10n.notifFlutterUpdateFailed);
    }
  }

  Future<void> _toggleLiveActivity(NotificationConfig config, bool enabled) async {
    await _update(config.copyWith(liveActivity: enabled));
    // Only follow when the setting was stored (_update rolls back on error).
    if (_config?.liveActivity != enabled) return;
    try {
      await ref.read(liveActivityServiceProvider).setEnabled(enabled);
    } catch (_) {
      // The stored setting wins; the next app start syncs the activities.
    }
  }

  /// Asks the bot for a one-time link of this account, then opens it from
  /// the dialog's button, so browsers keep the user gesture a new window
  /// needs (same as the Telegram card of a Termin).
  Future<void> _connectTelegram() async {
    final userId = _supabase.auth.currentUser?.id;
    if (_creatingTelegramLink || userId == null) return;
    _creatingTelegramLink = true;
    Uri? target;
    var rateLimited = false;
    final loading = showIonLoading(context);
    try {
      target = await ref.read(telegramServiceProvider).createLinkUrl();
      if (target == null) {
        ErrorReporter.report(StateError('unexpected link_token answer'), StackTrace.current,
            where: 'notifications_page.connectTelegram');
      }
    } on TimeoutException {
      // No answer in time (offline, slow network): same hint, nothing to report.
    } on FunctionException catch (e) {
      rateLimited = e.status == 429;
      if (!rateLimited) ErrorReporter.report(e, StackTrace.current, where: 'notifications_page.connectTelegram');
    } catch (e, st) {
      ErrorReporter.report(e, st, where: 'notifications_page.connectTelegram');
    } finally {
      loading.dismiss();
      _creatingTelegramLink = false;
    }
    // The link belongs to the account that asked for it.
    bool isCurrent() => mounted && _supabase.auth.currentUser?.id == userId;
    if (!mounted || !isCurrent()) return;
    if (target == null) {
      ToastHelper.showError(
        context,
        rateLimited ? context.l10n.notifFlutterTelegramLinkRateLimited : context.l10n.notifFlutterTelegramLinkFailed,
      );
      return;
    }
    final link = target;
    await showAppDialog<void>(
      context: context,
      builder: (ctx) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: AppAlertDialog(
            title: Text(ctx.l10n.notifFlutterTelegramLinkTitle),
            content: Text(ctx.l10n.notifFlutterTelegramLinkHint),
            scrollable: true,
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(ctx.l10n.commonCancel),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  if (!isCurrent()) return;
                  var opened = false;
                  try {
                    opened = await launchUrl(link, mode: LaunchMode.externalApplication);
                  } catch (_) {}
                  if (!opened && mounted) ToastHelper.showError(context, context.l10n.notifFlutterTelegramOpenFailed);
                },
                child: Text(ctx.l10n.notifFlutterTelegramLinkOpen),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _connectGemeindeApp() async {
    final tenantId = ref.read(currentTenantIdProvider);
    if (tenantId != null) await showGemeindeAppConnectSheet(context, tenantId);
  }

  Future<void> _disconnectTelegram(NotificationConfig config) async {
    final l10n = context.l10n;
    final confirmed = await DialogHelper.showConfirmation(
      context,
      title: l10n.notifDisconnectConfirm,
      message: l10n.notifDisconnectHint,
      confirmText: l10n.redesignNotifTelegramDisconnect,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    final previous = _config;
    setState(() => _config = config.copyWith(telegramChatId: ''));
    try {
      await _writing(() => ref.read(telegramServiceProvider).disconnectTelegram(config.id));
    } catch (e, st) {
      ErrorReporter.report(e, st, where: 'notifications_page.disconnectTelegram');
      if (!mounted) return;
      setState(() => _config = previous);
      ToastHelper.showError(context, l10n.notifFlutterUpdateFailed);
    }
  }

  Widget _switch(String title, bool value, ValueChanged<bool> onChanged, {String? subtitle}) {
    return RdSwitchRow(title: title, subtitle: subtitle, value: value, onChanged: onChanged);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final config = _config;
    final header = <Widget>[
      RdBackLink(
        label: l10n.redesignTabMe,
        onTap: () => context.canPop() ? context.pop() : context.go(RedesignRoutes.me),
      ),
      const SizedBox(height: 4),
      Semantics(header: true, child: Text(l10n.notifTitle, style: RdType.largeTitle(p))),
      const SizedBox(height: 18),
    ];
    // The groups decide the layout (switches per group), so they load first.
    final tenantsAsync = ref.watch(userTenantsProvider);
    final waiting = _loading || (tenantsAsync.isLoading && !tenantsAsync.hasValue);
    if (waiting || config == null) {
      return RdPage(children: [
        ...header,
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 48),
          child: Center(
            child: waiting
                ? CircularProgressIndicator(color: p.primary)
                : Text(l10n.notifFlutterConfigNotFound, style: RdType.body(p)),
          ),
        ),
      ]);
    }

    final tenants = tenantsAsync.valueOrNull ?? const <Tenant>[];
    final hasDutyTypes = ref.watch(tenantHasDutyTypesProvider).valueOrNull ?? false;
    final liveActivity = ref.read(liveActivityServiceProvider).hasNativePlugin;
    final hasOrg = ref.watch(currentOrganisationProvider).valueOrNull != null ||
        (ref.watch(userOrganisationsProvider).valueOrNull?.isNotEmpty ?? false);
    final liveActivityOrgPlans = ref.watch(liveActivityOrgPlansEnabledProvider);
    final connected = config.isConnected;
    final gemeindeApp = ref.watch(gemeindeAppConnectionProvider).valueOrNull;
    // Sign-in/out, registrations and problem cases only reach admins and
    // responsible persons (edge functions: role 1 or 5) – of any group.
    final isLead = tenants.any((t) => t.role == Role.admin.value || t.role == Role.responsible.value);
    final ios = defaultTargetPlatform == TargetPlatform.iOS;
    final macos = defaultTargetPlatform == TargetPlatform.macOS;
    NotificationConfig Function(bool) set(NotificationConfig Function(bool) f) => f;
    Widget row(String title, String? hint, bool value, NotificationConfig Function(bool) update) =>
        _switch(title, value, (v) => _update(update(v)), subtitle: hint);

    final groupTenants = [for (final t in tenants) if (t.id != null) t];
    final currentTenantId = ref.watch(currentTenantIdProvider);
    // Own switches per group once the database has the column and the
    // account is in more than one group.
    final perGroup = config.supportsTenantSettings && groupTenants.length > 1;
    final Tenant? selected = groupTenants.isEmpty
        ? null
        : groupTenants.firstWhere((t) => t.id == _groupId,
            orElse: () => groupTenants.firstWhere((t) => t.id == currentTenantId, orElse: () => groupTenants.first));
    String groupName(Tenant t) => t.longName.isNotEmpty ? t.longName : t.shortName;

    // One group (or an old database): the general switches; a value the
    // group still has from earlier (when the account had more groups) is
    // removed, so the switch shown is the one that applies.
    final singleId = !perGroup && groupTenants.length == 1 ? groupTenants.first.id : null;
    bool topic(String t) => perGroup
        ? config.topicFor(t, selected!.id!)
        : singleId != null
            ? config.topicFor(t, singleId)
            : config.generalTopic(t);
    NotificationConfig setTopic(String t, bool v) => perGroup
        ? config.setTopicFor(t, selected!.id!, v)
        : config.setGeneralTopic(t, v).clearTopicFor(t, singleId);
    Widget topicRow(String title, String hint, String t) =>
        _switch(title, topic(t), (v) => _update(setTopic(t, v)), subtitle: hint);

    final groupIsLead = perGroup
        ? selected!.role == Role.admin.value || selected.role == Role.responsible.value
        : isLead;
    final groupHasDuties = perGroup
        ? ref.watch(tenantHasDutyTypesByIdProvider(selected!.id!)).valueOrNull ?? false
        : hasDutyTypes;
    final groupOn = !perGroup || config.isTenantOn(selected!.id!);

    final more = <Widget>[
      topicRow(l10n.notifTasks, l10n.redesignNotifTasksHint, NotificationTopic.tasks),
      if (groupIsLead) topicRow(l10n.notifChecklist, l10n.redesignNotifChecklistHint, NotificationTopic.checklist),
      // App-Updates are not tied to a group: in "Für alle Gruppen" then.
      if (!perGroup)
        row(l10n.notifAppUpdates, l10n.redesignNotifUpdatesHint, config.updates,
            set((v) => config.copyWith(updates: v))),
    ];

    return RdPage(
      children: [
        ...header,
        if (_blocked && config.enabled && config.pushEnabled) ...[
          Container(
            key: const Key('rd-notif-blocked'),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
            decoration: BoxDecoration(color: p.lateSoft, borderRadius: BorderRadius.circular(14)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.redesignNotifBlockedTitle,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: p.late)),
                const SizedBox(height: 2),
                Text(
                    ios
                        ? l10n.redesignNotifBlockedIos
                        : macos
                            ? l10n.redesignNotifBlockedMacos
                            : l10n.redesignNotifBlockedAndroid,
                    style: TextStyle(fontSize: 14, color: p.text, height: 1.35)),
                if (ios || macos)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: RdTextLink(label: l10n.redesignNotifOpenSettings, onTap: _openSystemSettings),
                  )
                else
                  const SizedBox(height: 8),
              ],
            ),
          ),
          const SizedBox(height: 18),
        ],
        RdGroupedList(
          children: [
            _switch(l10n.redesignNotifMaster, config.enabled, (v) => _update(config.copyWith(enabled: v)),
                subtitle: config.enabled ? null : l10n.redesignNotifMasterHint),
          ],
        ),
        if (config.enabled) ...[
          const SizedBox(height: 24),
          RdGroupLabel(l10n.redesignNotifHow),
          RdGroupedList(
            children: [
              if (isNativePushPlatform)
                _switch(l10n.redesignNotifPush, config.pushEnabled, (v) => _togglePush(config, v),
                    subtitle: l10n.redesignNotifPushHint),
              RdListRow(
                title: l10n.redesignNotifTelegram,
                subtitle: connected ? l10n.redesignNotifTelegramConnected : l10n.redesignNotifTelegramHint,
                showChevron: false,
                trailing: RdTextLink(
                  label: connected ? l10n.redesignNotifTelegramDisconnect : l10n.redesignNotifTelegramConnect,
                  onTap: connected ? () => _disconnectTelegram(config) : _connectTelegram,
                ),
              ),
              if (config.pushEnabled && connected)
                _switch(
                  l10n.notifBothChannels,
                  config.pushAndTelegram,
                  (v) => _update(config.copyWith(pushAndTelegram: v)),
                  subtitle: l10n.notifBothChannelsHelper,
                ),
            ],
          ),
        ],
        if (gemeindeApp != null) ...[
          const SizedBox(height: 24),
          RdGroupLabel(l10n.gemeindeAppConnectAppName),
          RdGroupedList(
            children: [
              RdListRow(
                key: const Key('rd-notif-gemeinde-app'),
                title: gemeindeApp.linked
                    ? l10n.gemeindeAppConnectConnectedAs(gemeindeApp.name ?? '')
                    : l10n.gemeindeAppConnectNotConnected,
                subtitle: l10n.gemeindeAppConnectHint,
                showChevron: false,
                trailing: gemeindeApp.linked
                    ? null
                    : RdTextLink(label: l10n.gemeindeAppConnectAction, onTap: _connectGemeindeApp),
              ),
            ],
          ),
        ],
        if (liveActivity) ...[
          const SizedBox(height: 24),
          RdGroupedList(
            children: [
              _switch(
                l10n.notifLiveActivity,
                config.liveActivity != false,
                (v) => _toggleLiveActivity(config, v),
                subtitle: LiveActivityService.isSupportedPlatform
                    ? l10n.notifLiveActivityHelperIos
                    : l10n.notifLiveActivityHelper,
              ),
              if (config.liveActivity != false && isLead && hasOrg)
                RdSwitchRow(
                  key: const Key('rd-notif-live-activity-org'),
                  title: l10n.rdOrgLiveActivityOrgPlans,
                  subtitle: l10n.rdOrgLiveActivityOrgPlansHint,
                  value: liveActivityOrgPlans,
                  onChanged: (v) => ref.read(liveActivityOrgPlansEnabledProvider.notifier).setEnabled(v),
                ),
            ],
          ),
        ],
        if (config.enabled && perGroup) ...[
          const SizedBox(height: 24),
          RdGroupLabel(l10n.redesignNotifAllGroups),
          RdGroupedList(
            children: [
              row(l10n.notifAppUpdates, l10n.redesignNotifUpdatesHint, config.updates,
                  set((v) => config.copyWith(updates: v))),
            ],
          ),
          const SizedBox(height: 24),
          RdGroupLabel(l10n.redesignNotifSettingsFor),
          RdChipScroller(
            key: const Key('rd-notif-group-picker'),
            children: [
              for (final t in groupTenants)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: RdChoiceChip(
                    key: Key('rd-notif-group-${t.id}'),
                    label: groupName(t),
                    selected: t.id == selected!.id,
                    onTap: () => setState(() {
                      _groupId = t.id;
                      _showMore = false;
                    }),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          RdGroupedList(
            children: [
              RdSwitchRow(
                key: const Key('rd-notif-group-enabled'),
                title: l10n.redesignNotifGroupEnabled,
                value: groupOn,
                onChanged: (_) => _update(config.toggleTenantIn(selected!.id!, [for (final t in groupTenants) t.id!])),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              groupOn
                  ? l10n.redesignNotifGroupScope(groupName(selected!))
                  : l10n.redesignNotifGroupOff(groupName(selected)),
              style: RdType.meta(p, size: 13),
            ),
          ),
        ],
        if (config.enabled && groupOn) ...[
          const SizedBox(height: 24),
          RdGroupLabel(l10n.redesignNotifForMe),
          RdGroupedList(
            children: [
              topicRow(l10n.notifEventReminders, l10n.redesignNotifRemindersHint, NotificationTopic.reminders),
              topicRow(l10n.notifAnnouncements, l10n.redesignNotifMessagesHint, NotificationTopic.messages),
              if (groupHasDuties) topicRow(l10n.notifDuties, l10n.redesignNotifDutiesHint, NotificationTopic.duties),
              topicRow(l10n.notifBirthdays, l10n.redesignNotifBirthdaysHint, NotificationTopic.birthdays),
              if (_showMore)
                ...more
              else
                RdListRow(
                  key: const Key('rd-notif-more'),
                  title: l10n.redesignNotifMore,
                  value: '${more.length}',
                  onTap: () => setState(() => _showMore = true),
                ),
            ],
          ),
          if (groupIsLead) ...[
            const SizedBox(height: 24),
            RdGroupLabel(l10n.redesignNotifLead),
            RdGroupedList(
              children: [
                topicRow(l10n.redesignNotifSignouts, l10n.redesignNotifSignoutsHint, NotificationTopic.signouts),
                topicRow(l10n.redesignNotifSignins, l10n.redesignNotifSigninsHint, NotificationTopic.signins),
                topicRow(l10n.redesignNotifRegistrations, l10n.redesignNotifRegistrationsHint,
                    NotificationTopic.registrations),
                topicRow(l10n.redesignNotifCriticals, l10n.redesignNotifCriticalsHint, NotificationTopic.criticals),
              ],
            ),
          ],
        ],
        // Old database (no switches per group yet): mute whole groups only.
        if (config.enabled && !perGroup && groupTenants.length > 1) ...[
          const SizedBox(height: 24),
          RdGroupLabel(l10n.redesignNotifGroups),
          RdGroupedList(
            children: [
              for (final tenant in groupTenants)
                _switch(
                  groupName(tenant),
                  config.isTenantEnabled(tenant.id!),
                  (_) => _update(config.toggleTenant(tenant.id!)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(l10n.redesignNotifGroupsHint, style: RdType.meta(p, size: 13)),
          ),
        ],
      ],
    );
  }
}
