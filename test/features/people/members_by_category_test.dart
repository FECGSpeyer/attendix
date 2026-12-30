import 'package:attendix/core/config/supabase_config.dart' show currentAuthUserIdProvider;
import 'package:attendix/core/providers/tenant_providers.dart';
import 'package:attendix/features/people/data/providers/members_view_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// "Gliedern nach" of the Mitglieder tab: by instrument (Stimme) unless the
/// group chose Register, kept per group on the device. In a file of its own,
/// as the mocked preferences stay set for the tests after it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ProviderContainer> container(Map<String, Object> stored) async {
    SharedPreferences.setMockInitialValues(stored);
    final c = ProviderContainer(overrides: [
      currentTenantIdProvider.overrideWithValue(7),
      currentAuthUserIdProvider.overrideWithValue('u'),
    ]);
    addTearDown(c.dispose);
    c.listen(rdMembersByCategoryProvider, (_, __) {});
    await pumpEventQueue();
    return c;
  }

  test('nothing chosen: by instrument', () async {
    final c = await container({});
    expect(c.read(rdMembersByCategoryProvider), isFalse);
  });

  test('Register chosen: kept for this group only', () async {
    expect((await container({'rdMembersByCategory_7': true})).read(rdMembersByCategoryProvider), isTrue);
    expect((await container({'rdMembersByCategory_8': true})).read(rdMembersByCategoryProvider), isFalse);
  });

  test('stores Register and forgets it again', () async {
    final c = await container({});
    final prefs = await SharedPreferences.getInstance();
    await c.read(rdMembersByCategoryProvider.notifier).set(true);
    expect(prefs.getBool('rdMembersByCategory_7'), isTrue);
    await c.read(rdMembersByCategoryProvider.notifier).set(false);
    expect(prefs.containsKey('rdMembersByCategory_7'), isFalse);
  });
}
