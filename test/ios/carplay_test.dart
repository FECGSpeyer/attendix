import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CARPLAY_AUDIO: the Swift of the CarPlay scene is compiled only on a Mac,
/// so guard that Info.plist, the delegate, the channel and the entitlement
/// fit together.
void main() {
  final plist = File('ios/Runner/Info.plist').readAsStringSync();
  final delegate = File('ios/Runner/AppDelegate.swift').readAsStringSync();
  final entitlements = File('ios/Runner/Runner.entitlements').readAsStringSync();

  test('Info.plist names the CarPlay scene delegate that exists in Swift', () {
    expect(plist, contains('<key>CPTemplateApplicationSceneSessionRoleApplication</key>'));
    expect(plist, contains(r'$(PRODUCT_MODULE_NAME).CarPlaySceneDelegate'));
    expect(delegate, contains('class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate'));
    expect(delegate, contains('import CarPlay'));
  });

  test('native side uses the channel of the Dart bridge', () {
    expect(delegate, contains('"de.attendix/carplay"'));
    final bridge = File('lib/features/carplay/data/carplay_bridge.dart').readAsStringSync();
    expect(bridge, contains("MethodChannel('de.attendix/carplay')"));
  });

  test('app has the CarPlay audio entitlement (granted on the App ID)', () {
    expect(
      RegExp(r'<key>com\.apple\.developer\.carplay-audio</key>\s*<true/>').hasMatch(entitlements),
      isTrue,
    );
  });
}
