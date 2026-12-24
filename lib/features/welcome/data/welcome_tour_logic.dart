import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// WELCOME_TOUR: the short tour through the new app, shown once per account
/// and device on the first start of the app shell, and again from
/// „Mehr“ › „Rundgang durch die App“.
///
/// Accounts that existed before (people moving over from the old app) get
/// the moving notice as the first page, brand-new accounts a plain welcome.

/// First page of the tour.
enum WelcomeIntro {
  /// The account is older: „Willkommen in der neuen App“ with the moving
  /// notes (login, groups and data came along).
  moved,

  /// The account was just created: a plain welcome.
  fresh,
}

/// Pages of the tour, in order. Which ones are shown depends on the role
/// and the group ([welcomeTourSteps]).
enum WelcomeTourStep { intro, today, events, manage, groups, more, done }

/// What the tour adapts to.
@immutable
class WelcomeTourContext {
  const WelcomeTourContext({
    required this.intro,
    this.isLead = false,
    this.isParent = false,
    this.hasEventsTab = true,
    this.showManage = false,
    this.multipleGroups = false,
  });

  final WelcomeIntro intro;

  /// Admin or responsible: Heute and Termine read as for the leadership.
  final bool isLead;
  final bool isParent;

  /// Applicants only have Heute and Mehr.
  final bool hasEventsTab;

  /// The person sees „Mein Orchester“ (the former Verwaltung).
  final bool showManage;

  /// The account belongs to more than one group.
  final bool multipleGroups;
}

/// Accounts at least this old count as moving over from the old app.
/// A fresh registration opens the app within minutes, so a few days leave
/// room for a confirmation mail that is opened later.
const welcomeMovedMinAccountAge = Duration(days: 3);

/// [WelcomeIntro.moved] for accounts created at least
/// [welcomeMovedMinAccountAge] before [now]; unknown dates count as moved
/// (all accounts from before the new app have one).
WelcomeIntro welcomeIntroFor(DateTime? accountCreatedAt, DateTime now) {
  if (accountCreatedAt == null) return WelcomeIntro.moved;
  return now.difference(accountCreatedAt) >= welcomeMovedMinAccountAge
      ? WelcomeIntro.moved
      : WelcomeIntro.fresh;
}

/// The pages for [ctx], always starting with the intro and ending with
/// the closing page.
List<WelcomeTourStep> welcomeTourSteps(WelcomeTourContext ctx) => [
      WelcomeTourStep.intro,
      WelcomeTourStep.today,
      if (ctx.hasEventsTab) WelcomeTourStep.events,
      if (ctx.showManage) WelcomeTourStep.manage,
      if (ctx.multipleGroups) WelcomeTourStep.groups,
      WelcomeTourStep.more,
      WelcomeTourStep.done,
    ];

/// Bump the version to show the tour once more to everybody (e.g. after a
/// big redesign).
const welcomeTourVersion = 1;

@visibleForTesting
String welcomeTourSeenKey(String userId) =>
    'welcome_tour_seen_v$welcomeTourVersion.$userId';

/// Set by the E2E flows (patrol_test/support/app.dart): no tour opens on
/// its own, so the flows reach the pages they test.
const welcomeTourOffKey = 'welcome_tour_off';

/// Whether [userId] has already seen the tour on this device. Storage
/// errors count as seen: better no tour than one on every start.
Future<bool> welcomeTourSeen(String userId) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(welcomeTourOffKey) ?? false) return true;
    return prefs.getBool(welcomeTourSeenKey(userId)) ?? false;
  } catch (_) {
    return true;
  }
}

/// Stored as soon as the tour opens, so it never comes back on its own,
/// also when the app is closed half-way. „Mehr“ opens it again.
Future<void> markWelcomeTourSeen(String userId) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(welcomeTourSeenKey(userId), true);
  } catch (_) {
    // Not stored: shown once more on the next start.
  }
}
