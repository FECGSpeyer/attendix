import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/supabase_config.dart';
import '../../core/providers/tenant_providers.dart';
import '../../core/providers/organisation_providers.dart';
import '../../core/services/gemeinde_app_chat_service.dart';
import '../../core/services/gemeinde_app_print_service.dart';
import '../../core/theme/design_theme.dart';
import '../../core/utils/toast_helper.dart';
import '../../l10n/l10n.dart';
import 'components/components.dart';

/// Whether this Attendix account is connected with the Gemeinde App; null
/// outside the linked organisations.
final gemeindeAppConnectionProvider = FutureProvider.autoDispose<GemeindeAppConnection?>((ref) async {
  final userId = ref.watch(currentAuthUserIdProvider);
  final tenantId = ref.watch(currentTenantIdProvider);
  if (userId == null || tenantId == null) return null;
  final org = await ref.watch(currentOrganisationProvider.future);
  if (!(org?.fecgLinkEnabled ?? false)) return null;
  return ref.watch(gemeindeAppChatServiceProvider).connectStatus(tenantId);
});

/// "Mit der Gemeinde App verbinden" (code, QR code, link). True once the
/// Gemeinde App has confirmed.
Future<bool> showGemeindeAppConnectSheet(BuildContext context, int tenantId) async =>
    await showRdSheet<bool>(context, GemeindeAppConnectSheet(tenantId: tenantId)) ?? false;

class GemeindeAppConnectSheet extends ConsumerStatefulWidget {
  const GemeindeAppConnectSheet({super.key, required this.tenantId});

  final int tenantId;

  @override
  ConsumerState<GemeindeAppConnectSheet> createState() => _GemeindeAppConnectSheetState();
}

class _GemeindeAppConnectSheetState extends ConsumerState<GemeindeAppConnectSheet> {
  static const _validFor = Duration(minutes: 10);
  static const _pollEvery = Duration(seconds: 3);

  GemeindeAppConnection? _offer;
  Timer? _poll;
  DateTime? _expiresAt;
  bool _checking = false;
  bool _expired = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    if (!mounted) return;
    setState(() {
      _offer = null;
      _expired = false;
    });
    try {
      final offer = await ref.read(gemeindeAppChatServiceProvider).connect(widget.tenantId);
      if (!mounted) return;
      if (offer.linked) return _done(offer.name);
      if (offer.code == null) throw const GemeindeAppChatException(null);
      setState(() => _offer = offer);
      _expiresAt = DateTime.now().add(_validFor);
      _poll?.cancel();
      _poll = Timer.periodic(_pollEvery, (_) => _check());
    } catch (e) {
      if (!mounted) return;
      final message = e is GemeindeAppChatException ? e.message : null;
      ToastHelper.showError(context, message ?? context.l10n.gemeindeAppConnectFailed);
      Navigator.of(context).pop(false);
    }
  }

  Future<void> _check() async {
    if (_checking) return;
    if (DateTime.now().isAfter(_expiresAt!)) {
      _poll?.cancel();
      setState(() => _expired = true);
      return;
    }
    _checking = true;
    try {
      final status = await ref.read(gemeindeAppChatServiceProvider).connectStatus(widget.tenantId);
      if (mounted && status.linked) _done(status.name);
    } catch (_) {
      // Asked again in a few seconds.
    } finally {
      _checking = false;
    }
  }

  void _done(String? name) {
    _poll?.cancel();
    // The Gemeinde App knows the account now: its printers may appear.
    ref.invalidate(gemeindeAppConnectionProvider);
    ref.invalidate(gemeindeAppPrintersProvider);
    ToastHelper.showSuccess(context, context.l10n.gemeindeAppConnectConnectedAs(name ?? ''));
    Navigator.of(context).pop(true);
  }

  Future<void> _open(String url) async {
    var opened = false;
    try {
      opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!opened && mounted) ToastHelper.showError(context, context.l10n.gemeindeAppConnectFailed);
  }

  Future<void> _copy(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (mounted) ToastHelper.showSuccess(context, context.l10n.gemeindeAppConnectCodeCopied);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final offer = _offer;
    final url = offer?.url;
    final email = ref.read(supabaseClientProvider).auth.currentUser?.email;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(l10n.gemeindeAppConnectTitle, style: RdType.section(p))),
          const SizedBox(height: 8),
          Text(l10n.gemeindeAppConnectText, style: RdType.body(p)),
          if (email != null) ...[
            const SizedBox(height: 8),
            Text('${l10n.gemeindeAppConnectYourAccount} $email', style: RdType.meta(p, size: 14)),
          ],
          const SizedBox(height: 16),
          if (offer == null)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator(color: p.primary)),
            )
          else if (_expired)
            RdOutlineButton(label: l10n.gemeindeAppConnectExpired, onPressed: _start)
          else ...[
            if (url != null) ...[
              RdPrimaryButton(
                label: l10n.gemeindeAppConnectConfirmInApp,
                icon: Icons.open_in_new,
                wrapLabel: true,
                onPressed: () => _open(url),
              ),
              const SizedBox(height: 16),
            ],
            Text(l10n.gemeindeAppConnectCodeHint, style: RdType.meta(p, size: 14)),
            const SizedBox(height: 12),
            if (url != null) ...[
              Center(
                child: Semantics(
                  image: true,
                  label: l10n.gemeindeAppConnectQrLabel,
                  child: Container(
                    color: Colors.white,
                    padding: const EdgeInsets.all(8),
                    child: QrImageView(data: url, size: 160, backgroundColor: Colors.white, padding: EdgeInsets.zero),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            TextButton(
              onPressed: () => _copy(offer.code!),
              child: Text(formatConnectCode(offer.code), style: RdType.largeTitle(p)),
            ),
            const SizedBox(height: 4),
            Text(
              '${l10n.gemeindeAppConnectValid} ${l10n.gemeindeAppConnectWaiting}',
              textAlign: TextAlign.center,
              style: RdType.meta(p, size: 13),
            ),
          ],
        ],
      ),
    );
  }
}
