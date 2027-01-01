import 'dart:io';

import 'package:attendix/core/services/next_event_widget_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(NextEventWidgetService.channelName);
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late Map<String, Object?>? access;
  late List<String> log;
  late bool keychainWorks;
  late bool offline;
  late DateTime now;
  var issued = 0;

  NextEventWidgetService service() => NextEventWidgetService(
        url: 'https://api.example',
        apiKey: 'anon',
        now: () => now,
        invoke: (body) async {
          log.add('${body['action']}:${body['replaces'] ?? body['token'] ?? ''}');
          if (offline) throw Exception('offline');
          return body['action'] == 'register' ? {'token': 't${++issued}'} : {'ok': true};
        },
      );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    access = null;
    log = [];
    keychainWorks = true;
    offline = false;
    issued = 0;
    now = DateTime(2027, 1, 1);
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'access':
          return access;
        case 'save':
          if (!keychainWorks) return false;
          access = Map<String, Object?>.from(call.arguments as Map);
          return true;
        case 'clear':
          log.add('clear');
          access = null;
      }
      return null;
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('registers once per account and renews after 30 days', () async {
    await service().sync('anna');
    expect(access, {'token': 't1', 'url': 'https://api.example', 'apiKey': 'anon', 'userId': 'anna'});
    await service().sync('anna');
    expect(log, ['register:']);
    now = now.add(const Duration(days: 31));
    await service().sync('anna');
    expect(log, ['register:', 'register:t1']);
    expect(access?['token'], 't2');
  });

  test('registers again after the widget dropped a refused access', () async {
    await service().sync('anna');
    access = null;
    await service().sync('anna');
    expect(access?['token'], 't2');
  });

  test('logout clears the widget and revokes the token', () async {
    final s = service();
    await s.sync('anna');
    await s.sync(null);
    expect(access, isNull);
    expect(log, ['register:', 'clear', 'revoke:t1']);
  });

  test('account switch never leaves the other account in the widget, even offline', () async {
    final s = service();
    await s.sync('anna');
    offline = true;
    await s.sync('ben');
    expect(access, isNull);
    offline = false;
    await s.sync('ben');
    expect(access?['userId'], 'ben');
  });

  test('a logout right after the login wins', () async {
    final s = service();
    await Future.wait([s.sync('anna'), s.sync(null)]);
    expect(access, isNull);
    expect(log, ['register:', 'clear', 'revoke:t1']);
  });

  test('a token the keychain did not take is revoked', () async {
    keychainWorks = false;
    await service().sync('anna');
    expect(log, ['register:', 'revoke:t1']);
  });

  test('widget link opens the Termin', () {
    expect(nextEventWidgetLocation(Uri.parse('attendix://open-attendance?id=42&tenantId=7')),
        '/open-attendance?id=42&tenantId=7');
    expect(nextEventWidgetLocation(Uri.parse('attendix://open-attendance?id=x&tenantId=7')), isNull);
    expect(nextEventWidgetLocation(Uri.parse('attendix://tools/metronom')), isNull);
    expect(nextEventWidgetLocation(Uri.parse('https://attendix.de/open-attendance?id=42&tenantId=7')), isNull);
  });

  group('iOS project', () {
    String read(String path) => File('ios/$path').readAsStringSync();

    test('widget is in the bundle and its files in the right targets', () {
      expect(read('AttendixLiveActivity/AttendixLiveActivityBundle.swift'), contains('NextEventWidget()'));
      final project = read('Runner.xcodeproj/project.pbxproj');
      // Build file, and entry in the Sources phase; the store is in both targets.
      expect('NextEventStore.swift in Sources */,'.allMatches(project).length, 2);
      for (final file in ['NextEventModel', 'NextEventWidget', 'NextEventWidgetPlugin']) {
        expect('$file.swift in Sources */,'.allMatches(project).length, 1, reason: file);
      }
      expect('AttendixLiveActivity/AttendixLiveActivity.entitlements;'.allMatches(project).length, 3);
      expect(read('Runner/AppDelegate.swift'), contains('NextEventWidgetPlugin.register'));
      expect(read('Runner/NextEventWidgetPlugin.swift'), contains('"${NextEventWidgetService.channelName}"'));
    });

    test('both share one keychain group, the app keeps its own as default', () {
      const shared = '<string>MXM3YWAKPL.io.stephanus.attendix.shared</string>';
      const own = '<string>MXM3YWAKPL.io.stephanus.attendix</string>';
      for (final plist in ['Runner/Info.plist', 'AttendixLiveActivity/Info.plist']) {
        expect(read(plist), contains(shared), reason: plist);
      }
      final app = read('Runner/Runner.entitlements');
      expect(app.indexOf(own), greaterThan(0));
      expect(app.indexOf(own), lessThan(app.indexOf(shared)));
      final extension = read('AttendixLiveActivity/AttendixLiveActivity.entitlements');
      expect(extension, contains(shared));
      expect(extension, isNot(contains(own)));
    });
  });
}
