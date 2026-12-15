import 'package:flutter_riverpod/flutter_riverpod.dart';

/// TENANT: the value of [async] only when it surely belongs to the current
/// group and account (like `permissionsConfirmed`): fully loaded, or a
/// pull-to-refresh / invalidate of the same value (`isRefreshing`). After a
/// group or account switch the provider reloads (`isReloading`) and still
/// holds the old group's value, an error may carry it as well; then null,
/// so the page shows its loading (or error) state and offers no actions.
T? rdLoadedValue<T>(AsyncValue<T> async) => rdHasLoadedValue(async) ? async.value : null;

/// Whether [async] holds a value of the current group and account (see
/// [rdLoadedValue]); tells a loaded null ("off") from one still loading.
bool rdHasLoadedValue<T>(AsyncValue<T> async) =>
    async.hasValue && !async.hasError && !(async.isLoading && !async.isRefreshing);
