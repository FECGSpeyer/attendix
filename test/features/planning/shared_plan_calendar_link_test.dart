// Ablaufplan link in the calendar subscription (`/plan?cal=<id>&sig=<sig>`):
// loaded through the signed ical-tenant endpoint, read-only, no polling.
import 'package:attendix/data/models/plan/plan.dart';
import 'package:attendix/data/repositories/public_plan_repository.dart';
import 'package:attendix/features/planning/presentation/pages/shared_plan_page.dart';
import 'package:attendix/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/source_reader.dart';

class _FakeRepo extends PublicPlanRepository {
  _FakeRepo(super.ref);

  PlanAttendance? att;
  final calls = <(int, String)>[];
  int shareKeyCalls = 0;

  @override
  Future<PlanAttendance?> getCalendarAttendancePlan(int id, String signature) async {
    calls.add((id, signature));
    return att;
  }

  @override
  Future<PlanAttendance?> getSharedAttendancePlan(int id, String key) async {
    shareKeyCalls++;
    return att;
  }
}

void main() {
  late _FakeRepo repo;

  Future<void> pumpPage(WidgetTester tester, SharedPlanPage page, PlanAttendance? att) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        publicPlanRepositoryProvider.overrideWith((ref) => repo = _FakeRepo(ref)..att = att),
      ],
      child: MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: page,
      ),
    ));
    await tester.pump();
    await tester.pump();
  }

  const att = PlanAttendance(
    id: 42,
    date: '2026-12-22',
    typeInfo: 'Gemeinsame Probe',
    plan: Plan(time: '19:00', fields: [PlanField(id: 'a', name: 'Begrüßung + Einsingen', time: '20')]),
  );

  testWidgets('calendar link shows the plan via the signature, without polling', (tester) async {
    await pumpPage(tester, const SharedPlanPage(calendarId: 42, calendarSignature: 'abc'), att);
    expect(repo.calls, [(42, 'abc')]);
    expect(find.text('Begrüßung + Einsingen'), findsOneWidget);

    await tester.pump(const Duration(seconds: 45));
    expect(repo.calls.length, 1, reason: 'calendar links are not polled');
    expect(repo.shareKeyCalls, 0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('wrong signature shows the not-found card', (tester) async {
    await pumpPage(tester, const SharedPlanPage(calendarId: 42, calendarSignature: 'bad'), null);
    expect(find.text('Begrüßung + Einsingen'), findsNothing);
    expect(find.text(lookupAppLocalizations(const Locale('de')).plansNotFound), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  test('route passes cal, sig and pdf to the page', () {
    final src = readDartLibrary('lib/core/router/app_router_public_routes.dart');
    expect(src, contains("calendarId: int.tryParse(state.uri.queryParameters['cal'] ?? '')"));
    expect(src, contains("calendarSignature: state.uri.queryParameters['sig']"));
    expect(src, contains("openPdf: state.uri.queryParameters['pdf'] == '1'"));
  });

  test('repository asks ical-tenant with planId and sig, never the attendance table', () {
    final src = readDartLibrary('lib/data/repositories/public_plan_repository.dart');
    final start = src.indexOf('Future<PlanAttendance?> getCalendarAttendancePlan');
    final body = src.substring(start, src.indexOf('Future<bool> verifySharedAttendanceEditKey'));
    expect(body, contains("'ical-tenant'"));
    expect(body, contains("'planId': '\$id', 'sig': signature"));
    expect(body, isNot(contains(".from('attendance')")));
  });
}
