// rdLoadedValue / rdHasLoadedValue keep groups apart on the screens: a
// value counts only when it belongs to the current group and account.
import 'package:attendix/core/utils/async_value_utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Multi-Tenant Security: rdLoadedValue', () {
    const data = AsyncValue<String?>.data('a');

    test('loaded data, also a loaded null', () {
      expect(rdLoadedValue(data), 'a');
      expect(rdHasLoadedValue(data), isTrue);
      const off = AsyncValue<String?>.data(null);
      expect(rdLoadedValue(off), isNull);
      expect(rdHasLoadedValue(off), isTrue);
    });

    test('a refresh of the same value keeps it', () {
      final refreshing = const AsyncLoading<String?>().copyWithPrevious(data);
      expect(refreshing.isRefreshing, isTrue);
      expect(rdLoadedValue(refreshing), 'a');
    });

    test('a reload after a switch hides the previous value', () {
      final reloading = const AsyncLoading<String?>().copyWithPrevious(data, isRefresh: false);
      expect(reloading.isReloading, isTrue);
      expect(rdLoadedValue(reloading), isNull);
      expect(rdHasLoadedValue(reloading), isFalse);
    });

    test('an error hides the previous value', () {
      final failed = AsyncError<String?>(Exception('x'), StackTrace.empty).copyWithPrevious(data);
      expect(failed.hasValue, isTrue);
      expect(rdLoadedValue(failed), isNull);
      expect(rdHasLoadedValue(failed), isFalse);
    });

    test('nothing loaded yet', () {
      expect(rdHasLoadedValue(const AsyncLoading<String?>()), isFalse);
    });
  });
}
