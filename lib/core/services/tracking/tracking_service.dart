import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:attendix/core/providers/tenant_providers.dart';
import 'package:attendix/data/models/usage_event.dart';
import 'package:attendix/data/repositories/usage_events_repository.dart';
import 'tracking_event.dart';

/// Resolves the current device platform once per process.
///
/// Override in tests with `trackingDeviceTypeProvider.overrideWithValue('web')`
/// so suites are deterministic on any host.
final trackingDeviceTypeProvider = Provider<String>((ref) {
  if (kIsWeb) return 'web';
  switch (defaultTargetPlatform) {
    case TargetPlatform.iOS:
      return 'ios';
    case TargetPlatform.android:
      return 'android';
    default:
      return 'web';
  }
});

/// Cross-cutting analytics service. Fire-and-forget — never throws.
///
/// Mirrors Ionic's `TrackingService` (`tracking.service.ts:49-90`):
/// inserts a row into `usage_events` for every `track()` call, derives
/// `tenant_id` lazily so a service-construction-before-login sequence still
/// works, and swallows all errors because tracking must not disrupt UX.
class TrackingService {
  TrackingService(this._ref);

  final Ref _ref;

  /// [tenantId]: the group the event belongs to when it is not the
  /// signed-in one (the public Werk page counts for the shared group).
  void track(
    TrackingEvent event, {
    Map<String, dynamic> properties = const {},
    int? tenantId,
  }) {
    unawaited(_fire(event, properties, tenantId));
  }

  Future<void> _fire(
    TrackingEvent event,
    Map<String, dynamic> properties,
    int? tenantId,
  ) async {
    try {
      final id = tenantId ?? _ref.read(currentTenantProvider)?.id;
      final repo = _ref.read(usageEventsRepositoryProvider);
      await repo.insert(UsageEvent(
        eventName: event.wireName,
        tenantId: id,
        deviceType: _ref.read(trackingDeviceTypeProvider),
        properties: properties,
      ));
    } catch (_) {
      // Swallow — tracking must never disrupt UX.
    }
  }
}

final trackingServiceProvider = Provider<TrackingService>(
  TrackingService.new,
);
