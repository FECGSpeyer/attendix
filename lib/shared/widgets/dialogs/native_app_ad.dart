import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../features/public_links/presentation/pages/app_redirect_page.dart'
    show appStoreUrl, playStoreUrl;
import 'native_app_ad_storage.dart';
import '../../../l10n/l10n.dart';
import '../adaptive/adaptive.dart';

/// LINKS_STARTUP: set on a fresh sign-in (Ionic `listenToAuthChanges`
/// SIGNED_IN → `showNativeAppAd`); consumed once the app shell is visible.
final nativeAppAdPendingProvider = StateProvider<bool>((ref) => false);

/// True while the ad is on screen; the welcome tour waits for it.
final nativeAppAdShowingProvider = StateProvider<bool>((ref) => false);

/// Store target of the ad, chosen by the user agent like Ionic.
@immutable
class NativeAppAdStore {
  const NativeAppAdStore({required this.name, required this.url});

  factory NativeAppAdStore.forUserAgent({required bool isIos}) => isIos
      ? const NativeAppAdStore(name: 'App Store', url: appStoreUrl)
      : const NativeAppAdStore(name: 'Play Store', url: playStoreUrl);

  final String name;
  final String url;
}

/// WINDOWS_APP: installer of the newest Windows release (docs/windows.md);
/// GitHub sends the browser straight to the download.
const windowsAppDownloadUrl =
    'https://github.com/FECGSpeyer/attendix/releases/latest/download/Attendix-Setup.exe';

/// WINDOWS_APP: the web app runs in a browser on a Windows PC; there "Mehr"
/// offers the Windows app and the hint below replaces the store hint.
bool get isWindowsBrowser => kIsWeb && isWindowsUserAgent();

/// Starts the download of the Windows installer in the browser.
Future<void> downloadWindowsApp() async {
  try {
    await launchUrl(Uri.parse(windowsAppDownloadUrl),
        mode: LaunchMode.externalApplication);
  } catch (_) {}
}

/// WINDOWS_APP: hint on the Windows app with a direct download, shown once
/// in the browser on a Windows PC.
Future<void> showWindowsAppAdDialog(BuildContext context) {
  return showAppDialog<void>(
    context: context,
    builder: (dialogContext) => AppAlertDialog(
      title: Text(dialogContext.l10n.windowsAppAdTitle),
      content: Text(dialogContext.l10n.windowsAppAdMessage),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(dialogContext.l10n.svcLater),
        ),
        TextButton(
          onPressed: () {
            Navigator.of(dialogContext).pop();
            downloadWindowsApp();
          },
          child: Text(dialogContext.l10n.windowsAppAdDownload),
        ),
      ],
    ),
  );
}

/// The Ionic alert "Attendix als App verfügbar!" (de.json `app.nativeAd`).
Future<void> showNativeAppAdDialog(
  BuildContext context,
  NativeAppAdStore store,
) {
  return showAppDialog<void>(
    context: context,
    builder: (dialogContext) => AppAlertDialog(
      title: Text(dialogContext.l10n.appNativeAdHeader),
      content: Text(dialogContext.l10n.appNativeAdMessage(store.name)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(dialogContext.l10n.svcLater),
        ),
        TextButton(
          onPressed: () {
            Navigator.of(dialogContext).pop();
            try {
              launchUrl(Uri.parse(store.url),
                  mode: LaunchMode.externalApplication);
            } catch (_) {}
          },
          child: Text(dialogContext.l10n.appNativeAdGoTo(store.name)),
        ),
      ],
    ),
  );
}

/// Wraps the app shell and shows the native app ad once after the first web
/// sign-in (Ionic: web only, `localStorage native_app_ad_shown`). In a
/// browser on Windows the hint on the Windows app comes instead, once and
/// also for people who are already signed in (WINDOWS_APP).
class NativeAppAdGate extends ConsumerStatefulWidget {
  const NativeAppAdGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<NativeAppAdGate> createState() => _NativeAppAdGateState();
}

class _NativeAppAdGateState extends ConsumerState<NativeAppAdGate> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShow());
  }

  void _maybeShow() {
    if (!mounted || !kIsWeb) return;
    if (isWindowsUserAgent()) {
      _maybeShowWindows();
      return;
    }
    if (!ref.read(nativeAppAdPendingProvider)) return;
    ref.read(nativeAppAdPendingProvider.notifier).state = false;
    if (nativeAppAdWasShown()) return;
    markNativeAppAdShown();
    final showing = ref.read(nativeAppAdShowingProvider.notifier);
    showing.state = true;
    showNativeAppAdDialog(
      context,
      NativeAppAdStore.forUserAgent(isIos: isIosUserAgent()),
    ).whenComplete(() => showing.state = false);
  }

  void _maybeShowWindows() {
    ref.read(nativeAppAdPendingProvider.notifier).state = false;
    if (windowsAppAdWasShown()) return;
    markWindowsAppAdShown();
    final showing = ref.read(nativeAppAdShowingProvider.notifier);
    showing.state = true;
    showWindowsAppAdDialog(context).whenComplete(() => showing.state = false);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(nativeAppAdPendingProvider, (_, pending) {
      if (pending) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShow());
      }
    });
    return widget.child;
  }
}
