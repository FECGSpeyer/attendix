import 'package:flutter/material.dart';
import '../../../../../core/utils/toast_helper.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../../core/providers/tenant_providers.dart';
import '../../../../../core/router/app_routes.dart';
import '../../../../../core/theme/design_theme.dart';
import '../../../../../core/utils/async_value_utils.dart';
import '../../../../../core/utils/error_message.dart';
import '../../../../../l10n/l10n.dart';
import '../../../../../shared/widgets/components/actions.dart' show rdShareLink;
import '../../../../../shared/widgets/components/components.dart';

/// Sign-up link for the registration link id [registerId]
/// (`currentTenantRegisterIdProvider`, as in Verwaltung › Allgemein), null
/// while registration is off.
String? rdInviteLink(String? registerId) {
  final id = registerId?.trim();
  if (id == null || id.isEmpty) return null;
  return 'https://attendix.de/register/$id';
}

/// REDESIGN (UX D1): "Mitglieder einladen" right in the Mitglieder tab:
/// the existing sign-up link to share or copy and as QR code to show in
/// the rehearsal. Reads only; switching registration on stays in
/// Verwaltung › Allgemein.
Future<void> showRdInviteSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.rd.bg,
    builder: (_) => RdSheetCap(child: const _InviteSheet()),
  );
}

class _InviteSheet extends ConsumerWidget {
  const _InviteSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final tenant = ref.watch(currentTenantProvider);
    final registerId = ref.watch(currentTenantRegisterIdProvider);
    // Only admins and Verantwortliche get the link from the database: wait
    // for it instead of showing "off" for a moment. TENANT: only the link of
    // the current group; after a group switch or with an error the provider
    // may still hold the previous group's link (rdLoadedValue).
    final loaded = rdHasLoadedValue(registerId);
    final link = rdInviteLink(rdLoadedValue<String?>(registerId));
    final group = tenant?.longName.isNotEmpty == true ? tenant!.longName : (tenant?.shortName ?? '');

    final children = <Widget>[
      Text(l10n.redesignInviteTitle, style: RdType.cardTitle(p)),
      const SizedBox(height: 4),
    ];
    if (registerId.hasError && !registerId.isLoading) {
      children.addAll([
        Text(
          l10n.settingsFlutterLoadFailed(friendlyErrorMessage(registerId.error, l10n)),
          style: RdType.body(p).copyWith(color: p.text2),
        ),
        const SizedBox(height: 12),
        RdOutlineButton(
          label: l10n.messagesRetry,
          icon: Icons.refresh,
          onPressed: () => ref.invalidate(currentTenantRegisterIdProvider),
        ),
      ]);
    } else if (!loaded) {
      children.add(const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator.adaptive()),
      ));
    } else if (link == null) {
      children.addAll([
        Text(l10n.redesignInviteOff, style: RdType.body(p).copyWith(color: p.text2)),
        const SizedBox(height: 16),
        RdOutlineButton(
          label: l10n.redesignInviteTurnOn,
          icon: Icons.settings_outlined,
          onPressed: () {
            final router = GoRouter.of(context);
            Navigator.of(context).pop();
            router.push(RedesignRoutes.registration);
          },
        ),
      ]);
    } else {
      children.addAll([
        Text(
          tenant?.autoApproveRegistrations == true ? l10n.redesignInviteIntroAuto : l10n.redesignInviteIntro,
          style: RdType.body(p).copyWith(color: p.text2),
        ),
        const SizedBox(height: 16),
        RdCard(
          child: Column(
            children: [
              _InviteQr(link: link, group: group, size: 200),
              const SizedBox(height: 12),
              if (group.isNotEmpty) Text(group, style: RdType.body(p).copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      link.replaceFirst('https://', ''),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: RdType.meta(p, size: 13),
                    ),
                  ),
                  RdTextLink(
                    label: l10n.redesignInviteCopy,
                    onTap: () async {
                      await Clipboard.setData(ClipboardData(text: link));
                      if (context.mounted) {
                        ToastHelper.showSuccess(context, l10n.redesignInviteCopied);
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Builder(
          builder: (button) => RdPrimaryButton(
            label: l10n.redesignInviteShare,
            icon: Icons.ios_share,
            onPressed: () => rdShareLink(
              button,
              link,
              subject: l10n.redesignInviteShareSubject(group),
              message: l10n.redesignInviteShareText(group, link),
              copiedMessage: l10n.redesignInviteCopied,
            ),
          ),
        ),
        const SizedBox(height: 8),
        RdOutlineButton(
          label: l10n.redesignInviteFullscreen,
          icon: Icons.fullscreen,
          onPressed: () => _showFullscreen(context, link, group),
        ),
      ]);
    }

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      ),
    );
  }

  static Future<void> _showFullscreen(BuildContext context, String link, String group) {
    return Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (context) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close),
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, c) {
              final size = (c.biggest.shortestSide - 96).clamp(160.0, 520.0);
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _InviteQr(link: link, group: group, size: size),
                    const SizedBox(height: 16),
                    if (group.isNotEmpty)
                      Text(
                        group,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.black),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    ));
  }
}

/// Black on white in every Farbwelt, so every camera reads it.
class _InviteQr extends StatelessWidget {
  const _InviteQr({required this.link, required this.group, required this.size});

  final String link;
  final String group;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: context.l10n.redesignInviteQrLabel(group),
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.all(8),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Level H restores up to 30 % of the code, so the logo in the
            // middle (about 7 % with its white frame) still scans reliably.
            QrImageView(
              data: link,
              size: size,
              backgroundColor: Colors.white,
              padding: EdgeInsets.zero,
              errorCorrectionLevel: QrErrorCorrectLevel.H,
            ),
            ExcludeSemantics(
              child: Container(
                width: size * 0.26,
                height: size * 0.26,
                padding: EdgeInsets.all(size * 0.02),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(size * 0.05),
                ),
                child: Image.asset('assets/images/logo.png', filterQuality: FilterQuality.medium),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
