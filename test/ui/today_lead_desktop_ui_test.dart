// Layout invariants of the desktop "Heute" of the Leitung (two columns):
// 1280 and 1440 wide, normal and 1.6x text, full and empty.
import 'package:attendix/core/constants/enums.dart';
import 'package:attendix/features/today/presentation/pages/today_page.dart';
import 'package:attendix/shared/shell/app_shell.dart';
import 'package:attendix/shared/widgets/components/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/today_desktop_fixture.dart';
import '../golden/support/golden_world.dart';
import 'ui_layout_invariants.dart';

const _profiles = [
  UiViewportProfile.desktop,
  UiViewportProfile(name: 'desktopWide (1440x900, macOS, 1.0x)', size: Size(1440, 900), platform: TargetPlatform.macOS),
  UiViewportProfile(
    name: 'desktopWideLargeText (1440x900, macOS, 1.6x)',
    size: Size(1440, 900),
    platform: TargetPlatform.macOS,
    textScale: 1.6,
  ),
  UiViewportProfile(
    name: 'desktopLargeText (1280x800, macOS, 1.6x)',
    size: Size(1280, 800),
    platform: TargetPlatform.macOS,
    textScale: 1.6,
  ),
];

Finder _inPage(Finder f) => find.descendant(of: find.byType(RdPage), matching: f);

void main() {
  for (final profile in _profiles) {
    for (final empty in [false, true]) {
      testWidgets('Heute Leitung desktop [${profile.name}, ${empty ? 'leer' : 'voll'}]: no overflow, columns apart',
          (tester) async {
        await runCapturingFlutterErrors(() async {
          await pumpUiApp(
            tester,
            const RdTodayPage(),
            profile: profile,
            path: '/heute',
            shell: (child) => RdShell(child: child),
            // Five birthdays: the head must wrap them, not overflow.
            overrides: [...worldOverrides(role: Role.admin), ...todayDesktopOverrides(empty: empty, birthdays: 5)],
          );

          final heading = _inPage(find.byWidgetPredicate(
            (w) => w is Text && w.data == 'Heute' && (w.style?.fontSize ?? 0) >= 28,
          ));
          final bell = _inPage(find.byIcon(Icons.notifications_outlined));
          final add = find.byKey(const Key('rd-events-add'));
          expectWithinViewport(tester, heading, profile.size);
          expectWithinViewport(tester, bell, profile.size);
          expectWithinViewport(tester, add, profile.size);
          expectNoOverlaps(tester, [heading, bell, add]);
          for (final id in [301, 302, 303]) {
            expectHorizontallyWithinViewport(tester, find.byKey(Key('rd-today-birthday-$id')), profile.size);
          }

          // Left column (Zu erledigen) and right column (next Termin) side by side.
          final todo = find.text('Zu erledigen');
          final next = find.byKey(const Key('rd-today-next'));
          expect(todo, findsOneWidget);
          expect(next, findsOneWidget);
          expect(tester.getRect(todo).right, lessThan(tester.getRect(next).left));
          expectHorizontallyWithinViewport(tester, next, profile.size);
          if (empty) {
            expect(find.byKey(const Key('rd-today-todo-none')), findsOneWidget);
          } else {
            expectHorizontallyWithinViewport(tester, find.byKey(const Key('rd-today-todo-unrecorded')), profile.size);
            expectHorizontallyWithinViewport(tester, find.byKey(const Key('rd-today-todo-remind-102')), profile.size);
          }
        });
      });
    }
  }
}
