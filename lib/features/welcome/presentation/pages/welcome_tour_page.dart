import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/supabase_config.dart';
import '../../../../core/logic/words.dart';
import '../../../../core/providers/assistant_providers.dart';
import '../../../../core/providers/debug_providers.dart';
import '../../../../core/providers/player_absence_providers.dart';
import '../../../../core/providers/self_service_providers.dart';
import '../../../../core/providers/tenant_providers.dart';
import '../../../../core/theme/design_theme.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/shell/destinations.dart';
import '../../../../shared/widgets/components/components.dart';
import '../../../../shared/widgets/components/logo.dart';
import '../../../practice/data/practice_visibility.dart';
import '../../../settings/data/manage_logic.dart';
import '../../../settings/presentation/widgets/manage/manage_entries.dart';
import '../../data/welcome_tour_logic.dart';

/// WELCOME_TOUR: opens the tour as a full-screen page above the shell.
Future<void> showWelcomeTour(BuildContext context) {
  return Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => const WelcomeTourPage(),
    ),
  );
}

/// What the tour adapts to, read from the signed-in account and group.
WelcomeTourContext welcomeTourContextOf(WidgetRef ref, {DateTime? now}) {
  final role = ref.read(effectiveRoleProvider);
  final tenants = ref.read(userTenantsProvider).valueOrNull ?? const [];
  DateTime? created;
  try {
    final raw = ref.read(supabaseAuthProvider).currentUser?.createdAt;
    created = raw == null ? null : DateTime.tryParse(raw);
  } catch (_) {}
  return WelcomeTourContext(
    intro: welcomeIntroFor(created, now ?? DateTime.now()),
    isLead: role.isAdmin || role.isResponsible,
    isParent: role.isParent,
    hasEventsTab: !role.isApplicant,
    showManage: rdShowsManage(ref.read(rdManageAccessProvider)),
    multipleGroups: tenants.length > 1,
  );
}

/// The tour: a few pages with the biggest changes since the old app,
/// adapted to the role ([welcomeTourSteps]).
class WelcomeTourPage extends ConsumerStatefulWidget {
  const WelcomeTourPage({super.key, this.tourContext});

  /// Fixed context (tests); read from the account otherwise.
  final WelcomeTourContext? tourContext;

  @override
  ConsumerState<WelcomeTourPage> createState() => _WelcomeTourPageState();
}

class _WelcomeTourPageState extends ConsumerState<WelcomeTourPage> {
  final _controller = PageController();
  late WelcomeTourContext _ctx;
  late List<WelcomeTourStep> _steps;
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _isLast => _index == _steps.length - 1;

  void _close() => Navigator.of(context).maybePop();

  void _goTo(int index) {
    final reduce = MediaQuery.of(context).disableAnimations;
    if (reduce) {
      _controller.jumpToPage(index);
    } else {
      _controller.animateToPage(index, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    // Watched, so a list of groups that arrives after opening still adds
    // the page about switching groups.
    ref.watch(userTenantsProvider);
    _ctx = widget.tourContext ?? welcomeTourContextOf(ref);
    _steps = welcomeTourSteps(_ctx);
    if (_index >= _steps.length) _index = _steps.length - 1;
    final primaryLabel = _isLast
        ? l10n.welcomeTourFinish
        : _index == 0
            ? l10n.welcomeTourStart
            : l10n.welcomeTourNext;

    return Scaffold(
      key: const Key('welcome-tour'),
      backgroundColor: p.bg,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 52,
              child: Align(
                alignment: Alignment.centerRight,
                child: _isLast
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: TextButton(
                          key: const Key('welcome-tour-skip'),
                          onPressed: _close,
                          style: TextButton.styleFrom(foregroundColor: p.link, minimumSize: const Size(44, 44)),
                          child: Text(l10n.welcomeTourSkip, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                        ),
                      ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (i) => setState(() => _index = i),
                children: [
                  for (final step in _steps) _WelcomeStepView(step: step, ctx: _ctx),
                ],
              ),
            ),
            Semantics(
              label: l10n.welcomeTourProgress(_index + 1, _steps.length),
              excludeSemantics: true,
              child: _Dots(count: _steps.length, index: _index),
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  child: Row(
                    children: [
                      if (_index > 0) ...[
                        Expanded(
                          child: RdOutlineButton(
                            key: const Key('welcome-tour-back'),
                            label: l10n.welcomeTourBack,
                            onPressed: () => _goTo(_index - 1),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        flex: 2,
                        child: RdPrimaryButton(
                          key: const Key('welcome-tour-next'),
                          label: primaryLabel,
                          icon: _isLast ? Icons.check : null,
                          onPressed: _isLast ? _close : () => _goTo(_index + 1),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One tip line under the text of a page.
typedef _Tip = ({IconData icon, String text});

class _WelcomeStepView extends ConsumerWidget {
  const _WelcomeStepView({required this.step, required this.ctx});

  final WelcomeTourStep step;
  final WelcomeTourContext ctx;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final moved = ctx.intro == WelcomeIntro.moved;
    // Like the row in „Mehr“: own person and the group lets members report.
    final canReportAbsence = ref.watch(currentSelfServicePlayerProvider).valueOrNull != null &&
        ref.watch(canSelfReportAbsenceProvider);

    String? eyebrow;
    late final String title;
    late final String body;
    var tips = <_Tip>[];
    Widget hero;
    Widget? illustration;

    switch (step) {
      case WelcomeTourStep.intro:
        eyebrow = moved ? l10n.welcomeTourMovedEyebrow : l10n.welcomeTourFreshEyebrow;
        title = moved ? l10n.welcomeTourMovedTitle : l10n.welcomeTourFreshTitle;
        body = moved ? l10n.welcomeTourMovedBody : l10n.welcomeTourFreshBody;
        if (moved) {
          tips = [
            (icon: Icons.verified_outlined, text: l10n.welcomeTourMovedPointData),
            (icon: Icons.devices_outlined, text: l10n.welcomeTourMovedPointDevices),
            (icon: Icons.explore_outlined, text: l10n.welcomeTourMovedPointTour),
          ];
        }
        hero = const _Hero(child: RdLogo(size: 64));
      case WelcomeTourStep.today:
        title = l10n.welcomeTourTodayTitle;
        body = ctx.isLead ? l10n.welcomeTourTodayBodyLead : l10n.welcomeTourTodayBody;
        tips = [
          (icon: Icons.notifications_none, text: l10n.welcomeTourTodayTipBell),
          if (ctx.isLead) (icon: Icons.dashboard_customize_outlined, text: l10n.welcomeTourTodayTipCustomize),
        ];
        hero = const _Hero(icon: Icons.home_outlined);
        illustration = _TabBarMock(highlight: RdTab.today);
      case WelcomeTourStep.events:
        title = l10n.welcomeTourEventsTitle;
        body = ctx.isParent
            ? l10n.welcomeTourEventsBodyParent
            : ctx.isLead
                ? l10n.welcomeTourEventsBodyLead
                : l10n.welcomeTourEventsBody;
        tips = [
          if (ctx.isLead) (icon: Icons.view_agenda_outlined, text: l10n.welcomeTourEventsTipPlans),
          if (canReportAbsence) (icon: Icons.event_busy_outlined, text: l10n.welcomeTourEventsTipAbsence),
        ];
        hero = const _Hero(icon: Icons.calendar_today_outlined);
        illustration = _TabBarMock(highlight: RdTab.events);
      case WelcomeTourStep.manage:
        title = l10n.welcomeTourManageTitle(l10n.rdWordsMyGroup(ref.watch(rdGroupKindProvider)));
        body = l10n.welcomeTourManageBody;
        tips = [(icon: Icons.drive_file_move_outline, text: l10n.welcomeTourManageTip)];
        hero = const _Hero(icon: Icons.tune);
        illustration = _TabBarMock(highlight: RdTab.me);
      case WelcomeTourStep.groups:
        title = l10n.welcomeTourGroupsTitle;
        body = l10n.welcomeTourGroupsBody;
        hero = const _Hero(icon: Icons.swap_horiz);
        illustration = const _GroupChipMock();
      case WelcomeTourStep.more:
        title = l10n.welcomeTourMoreTitle;
        body = l10n.welcomeTourMoreBody;
        tips = [
          if (canReportAbsence) (icon: Icons.event_busy_outlined, text: l10n.welcomeTourMoreAbsence),
          (icon: Icons.notifications_active_outlined, text: l10n.welcomeTourMoreNotifications),
          (icon: Icons.event_repeat_outlined, text: l10n.welcomeTourMoreCalendar),
          (icon: Icons.palette_outlined, text: l10n.welcomeTourMoreAppearance),
          if (ref.watch(assistantEnabledProvider)) (icon: Icons.auto_awesome_outlined, text: l10n.welcomeTourMoreAssistant),
          if (ref.watch(practiceToolsVisibleProvider)) (icon: Icons.graphic_eq, text: l10n.welcomeTourMorePractice),
        ];
        hero = const _Hero(icon: Icons.more_horiz);
        illustration = _TabBarMock(highlight: RdTab.me);
      case WelcomeTourStep.done:
        title = l10n.welcomeTourDoneTitle;
        body = l10n.welcomeTourDoneBody;
        tips = [
          (icon: Icons.explore_outlined, text: l10n.welcomeTourDoneTipReopen),
          (icon: Icons.help_outline, text: l10n.welcomeTourDoneTipHelp),
          (icon: Icons.chat_bubble_outline, text: l10n.welcomeTourDoneTipFeedback),
        ];
        hero = const _Hero(icon: Icons.celebration_outlined);
    }

    return SingleChildScrollView(
      key: Key('welcome-tour-step-${step.name}'),
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: hero),
              const SizedBox(height: 24),
              if (eyebrow != null) ...[
                Center(child: RdEyebrow(eyebrow, color: p.primary)),
                const SizedBox(height: 8),
              ],
              Semantics(
                header: true,
                child: Text(title, textAlign: TextAlign.center, style: RdType.title(p)),
              ),
              const SizedBox(height: 12),
              Text(body, textAlign: TextAlign.center, style: RdType.body(p).copyWith(fontSize: 16, color: p.text2)),
              if (illustration != null) ...[
                const SizedBox(height: 24),
                illustration,
              ],
              if (tips.isNotEmpty) ...[
                const SizedBox(height: 24),
                RdCard(
                  child: Column(
                    children: [
                      for (var i = 0; i < tips.length; i++) ...[
                        if (i > 0) const SizedBox(height: 14),
                        _TipRow(tip: tips[i]),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Big round picture at the top of a page; grows in once (not with
/// reduced motion).
class _Hero extends StatelessWidget {
  const _Hero({this.icon, this.child});

  final IconData? icon;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final circle = Container(
      width: 112,
      height: 112,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: p.soft, shape: BoxShape.circle),
      child: child ?? Icon(icon, size: 52, color: p.primary),
    );
    if (MediaQuery.of(context).disableAnimations) return circle;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.6, end: 1),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutBack,
      builder: (context, value, child) => Transform.scale(
        scale: value,
        child: Opacity(opacity: ((value - 0.6) / 0.4).clamp(0.0, 1.0), child: child),
      ),
      child: circle,
    );
  }
}

class _TipRow extends StatelessWidget {
  const _TipRow({required this.tip});

  final _Tip tip;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(tip.icon, size: 22, color: p.primary),
        const SizedBox(width: 12),
        Expanded(child: Text(tip.text, style: RdType.body(p))),
      ],
    );
  }
}

/// The person's own tabs, with the one the page is about highlighted.
class _TabBarMock extends ConsumerWidget {
  const _TabBarMock({required this.highlight});

  final RdTab highlight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final tenant = ref.watch(currentTenantProvider);
    final destinations = rdDestinationsFor(
      ref.watch(effectiveRoleProvider),
      showMembersList: tenant?.showMembersList ?? false,
      tenantType: tenant?.type ?? '',
    );
    String label(RdTab tab) => switch (tab) {
          RdTab.today => l10n.redesignTabToday,
          RdTab.events => l10n.redesignTabEvents,
          RdTab.members => l10n.redesignTabMembers,
          RdTab.works => l10n.redesignTabWorks,
          RdTab.me => l10n.redesignTabMe,
        };
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: p.line),
        ),
        child: Row(
          children: [
            for (final d in destinations)
              Expanded(
                child: Builder(builder: (context) {
                  final on = d.tab == highlight;
                  final color = on ? p.primary : p.text2;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: on ? p.soft : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(on ? d.selectedIcon : d.icon, size: 22, color: color),
                        const SizedBox(height: 2),
                        Text(
                          label(d.tab),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: color, fontWeight: on ? FontWeight.w700 : FontWeight.w500),
                        ),
                      ],
                    ),
                  );
                }),
              ),
          ],
        ),
      ),
    );
  }
}

/// The group name with the chevron, as above the title of the main pages.
class _GroupChipMock extends ConsumerWidget {
  const _GroupChipMock();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final tenant = ref.watch(currentTenantProvider);
    final name = tenant == null ? '' : (tenant.longName.isNotEmpty ? tenant.longName : tenant.shortName);
    if (name.isEmpty) return const SizedBox.shrink();
    return ExcludeSemantics(
      child: Center(
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
          decoration: BoxDecoration(
            color: p.soft,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.softText),
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.expand_more, size: 20, color: p.softText),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == index ? 22 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == index ? p.primary : p.track,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }
}
