import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/supabase_config.dart';
import '../../../../core/providers/debug_providers.dart';
import '../../../../core/providers/tenant_providers.dart';
import '../../../../shared/widgets/dialogs/native_app_ad.dart';
import '../../data/welcome_tour_logic.dart';
import '../pages/welcome_tour_page.dart';

/// WELCOME_TOUR: wraps the app shell and opens the tour once per account
/// and device, as soon as the account, its group and its list of groups are
/// known (the tour adapts to role and number of groups). Not for people
/// still waiting for approval, who only see the waiting page.
class WelcomeTourGate extends ConsumerStatefulWidget {
  const WelcomeTourGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<WelcomeTourGate> createState() => _WelcomeTourGateState();
}

class _WelcomeTourGateState extends ConsumerState<WelcomeTourGate> {
  /// Accounts already checked in this run (also after an account switch).
  final _checked = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShow());
  }

  Future<void> _maybeShow() async {
    if (!mounted) return;
    final userId = ref.read(currentAuthUserIdProvider);
    if (userId == null || _checked.contains(userId)) return;
    if (ref.read(currentTenantProvider) == null) return;
    if (!ref.read(userTenantsProvider).hasValue) return;
    final role = ref.read(effectiveRoleProvider);
    if (role.isApplicant) return;
    _checked.add(userId);
    if (await welcomeTourSeen(userId)) return;
    if (!mounted || ref.read(currentAuthUserIdProvider) != userId) return;
    // A dialog on top (web: "Attendix als App verfügbar") is answered
    // first; the tour follows.
    for (var i = 0; i < 600 && mounted && ref.read(nativeAppAdShowingProvider); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    if (!mounted || ref.read(currentAuthUserIdProvider) != userId) return;
    await markWelcomeTourSeen(userId);
    if (!mounted) return;
    // One welcome at a time: a web hint "Attendix als App verfügbar" that
    // has not come yet follows once the tour is closed.
    final adPending = ref.read(nativeAppAdPendingProvider.notifier);
    final deferAd = adPending.state;
    if (deferAd) adPending.state = false;
    await showWelcomeTour(context);
    if (deferAd && mounted) ref.read(nativeAppAdPendingProvider.notifier).state = true;
  }

  @override
  Widget build(BuildContext context) {
    void retry() => WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShow());
    ref.listen(currentAuthUserIdProvider, (_, _) => retry());
    ref.listen(currentTenantProvider, (_, _) => retry());
    ref.listen(userTenantsProvider, (_, _) => retry());
    ref.listen(effectiveRoleProvider, (_, _) => retry());
    return widget.child;
  }
}
