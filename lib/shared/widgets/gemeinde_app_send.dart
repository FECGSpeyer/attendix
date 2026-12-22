import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/tenant_providers.dart';
import '../../core/services/gemeinde_app_chat_service.dart';
import '../../core/utils/toast_helper.dart';
import '../../l10n/l10n.dart';
import 'adaptive/adaptive.dart' show AppActionSheetAction, showAppActionSheet;
import 'adaptive/ion_loading.dart' show showIonLoading;
import 'gemeinde_app_connect.dart';

/// Lets the user pick the chat ("Alle", "Verantwortliche", …); null when
/// cancelled, not linked or no chat available (a toast says why). Ionic
/// `GemeindeAppChatService.pickChat`. An account the Gemeinde App does not know
/// is connected first.
Future<String?> pickGemeindeAppChat(BuildContext context, WidgetRef ref, int tenantId) async {
  final l10n = context.l10n;
  final service = ref.read(gemeindeAppChatServiceProvider);
  GemeindeAppChats? result;
  String? error;
  var noAccount = false;
  final loading = showIonLoading(context);
  try {
    result = await service.chats(tenantId);
  } on GemeindeAppChatException catch (e) {
    error = e.message ?? l10n.gemeindeAppChatFailed;
    noAccount = e.noAccount;
  } catch (_) {
    error = l10n.gemeindeAppChatFailed;
  } finally {
    loading.dismiss();
  }
  if (!context.mounted) return null;
  if (noAccount) {
    final connected = await showGemeindeAppConnectSheet(context, tenantId);
    return connected && context.mounted ? pickGemeindeAppChat(context, ref, tenantId) : null;
  }
  if (error != null) {
    ToastHelper.showError(context, error);
    return null;
  }
  if (result == null || !result.linked) {
    ToastHelper.showWarning(context, l10n.gemeindeAppChatNotLinked);
    return null;
  }
  if (result.chats.isEmpty) {
    ToastHelper.showWarning(context, l10n.gemeindeAppChatNoChats);
    return null;
  }
  if (result.chats.length == 1) return result.chats.first.id;
  return showAppActionSheet<String>(
    context,
    title: l10n.gemeindeAppChatChooseChat,
    actions: [
      for (final chat in result.chats)
        AppActionSheetAction(value: chat.id, label: chat.title, icon: Icons.forum_outlined),
    ],
  );
}

/// Picks the chat, then runs [send] (the service call) under a spinner and
/// reports the outcome with a toast. [send] gets the tenant and the chat id.
Future<void> sendToGemeindeApp(
  BuildContext context,
  WidgetRef ref,
  Future<void> Function(GemeindeAppChatService service, int tenantId, String chatId) send,
) async {
  final tenantId = ref.read(currentTenantIdProvider);
  if (tenantId == null) return;
  final chatId = await pickGemeindeAppChat(context, ref, tenantId);
  if (chatId == null || !context.mounted) return;
  final l10n = context.l10n;
  final service = ref.read(gemeindeAppChatServiceProvider);
  String? error;
  final loading = showIonLoading(context);
  try {
    await send(service, tenantId, chatId);
  } on GemeindeAppChatException catch (e) {
    error = e.message ?? l10n.gemeindeAppChatFailed;
  } catch (_) {
    error = l10n.gemeindeAppChatFailed;
  } finally {
    loading.dismiss();
  }
  if (!context.mounted) return;
  if (error != null) {
    ToastHelper.showError(context, error);
  } else {
    ToastHelper.showSuccess(context, l10n.gemeindeAppChatSent);
  }
}
