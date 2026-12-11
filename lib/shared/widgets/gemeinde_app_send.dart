import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/supabase_config.dart';
import '../../core/providers/tenant_providers.dart';
import '../../core/services/gemeinde_app_chat_service.dart';
import '../../core/theme/design_theme.dart';
import '../../core/utils/toast_helper.dart';
import '../../l10n/l10n.dart';
import 'components/components.dart';

/// A file built when the user taps "Senden" (plan as PDF or image).
class GemeindeAppFile {
  const GemeindeAppFile({required this.bytes, required this.name, required this.extension, required this.contentType});

  /// A plan built as PDF or PNG.
  factory GemeindeAppFile.plan(Uint8List bytes, String name, {required bool asImage}) => GemeindeAppFile(
    bytes: bytes,
    name: name,
    extension: asImage ? '.png' : '.pdf',
    contentType: asImage ? 'image/png' : 'application/pdf',
  );

  final Uint8List bytes;
  final String name;
  final String extension;
  final String contentType;
}

/// One way to send the thing ("Anwesenheit (Karte)", "PDF", "Bild", the
/// file itself, a link). The send sheet shows them as chips when there is
/// more than one. Ionic `GemeindeAppOption`.
sealed class GemeindeAppOption {
  const GemeindeAppOption(this.id, this.label);

  final String id;
  final String label;
}

class GemeindeAppCardOption extends GemeindeAppOption {
  const GemeindeAppCardOption(super.id, super.label, {required this.attendanceId});

  final int attendanceId;
}

class GemeindeAppFileOption extends GemeindeAppOption {
  const GemeindeAppFileOption(super.id, super.label, {required this.build});

  final Future<GemeindeAppFile?> Function() build;
}

class GemeindeAppUrlOption extends GemeindeAppOption {
  const GemeindeAppUrlOption(super.id, super.label, {required this.url, required this.name, this.contentType});

  /// Built when sending (e.g. a short-lived signed link).
  final Future<String> Function() url;
  final String name;
  final String? contentType;
}

class GemeindeAppTextOption extends GemeindeAppOption {
  const GemeindeAppTextOption(super.id, super.label, {required this.text});

  final String text;
}

/// What the send sheet shows on top and offers to send.
class GemeindeAppItem {
  const GemeindeAppItem({required this.title, this.subtitle, this.icon, required this.options});

  final String title;
  final String? subtitle;
  final IconData? icon;
  final List<GemeindeAppOption> options;
}

/// The message of a text option: the user's text above the link.
String gemeindeAppTextMessage(String userText, String text) =>
    [userText.trim(), text].where((t) => t.isNotEmpty).join('\n');

/// Sends one option into the chat (throws [GemeindeAppChatException]).
Future<void> sendGemeindeAppOption(
  GemeindeAppChatService service,
  int tenantId,
  String chatId,
  GemeindeAppOption option,
  String text,
) async {
  switch (option) {
    case GemeindeAppCardOption(:final attendanceId):
      await service.sendCard(tenantId, chatId, attendanceId, text: text);
    case GemeindeAppTextOption(text: final link):
      await service.sendText(tenantId, chatId, gemeindeAppTextMessage(text, link));
    case GemeindeAppUrlOption():
      final url = await option.url();
      await service.sendUrl(tenantId, chatId, url, name: option.name, contentType: option.contentType, text: text);
    case GemeindeAppFileOption():
      final file = await option.build();
      if (file == null) throw const GemeindeAppChatException(null);
      await service.sendBytes(
        tenantId,
        chatId,
        file.bytes,
        name: file.name,
        extension: file.extension,
        contentType: file.contentType,
        text: text,
      );
  }
}

const _lastChatKey = 'gemeindeAppChat:';

/// Opens the send sheet for [item] (chat, format, optional message, and
/// "Mit der Gemeinde App verbinden" when the account is not known yet).
/// True when something was sent. Ionic `GemeindeAppChatService.open`.
Future<bool> openGemeindeAppSend(BuildContext context, GemeindeAppItem item) async {
  final sent = await showRdSheet<bool>(context, GemeindeAppSendSheet(item: item));
  return sent ?? false;
}

/// Only "Mit der Gemeinde App verbinden" (notification settings). The name
/// of the Gemeinde App account once connected, null when cancelled.
Future<String?> openGemeindeAppConnect(BuildContext context) async {
  final item = GemeindeAppItem(
    title: context.l10n.gemeindeAppChatProfileTitle,
    icon: Icons.forum_outlined,
    options: const [],
  );
  return showRdSheet<String>(context, GemeindeAppSendSheet(item: item, connectOnly: true));
}

enum _State { loading, chats, notLinked, connect, error }

/// The send sheet (Ionic `GemeindeAppSendComponent`).
class GemeindeAppSendSheet extends ConsumerStatefulWidget {
  const GemeindeAppSendSheet({super.key, required this.item, this.connectOnly = false});

  final GemeindeAppItem item;

  /// Only connect; pops with the account name once done.
  final bool connectOnly;

  @override
  ConsumerState<GemeindeAppSendSheet> createState() => _GemeindeAppSendSheetState();
}

class _GemeindeAppSendSheetState extends ConsumerState<GemeindeAppSendSheet> {
  static const _pollEvery = Duration(seconds: 3);

  _State _state = _State.loading;
  List<GemeindeAppChat> _chats = const [];
  String? _chatId;
  String? _optionId;
  String? _message;
  bool _sending = false;
  GemeindeAppConnect? _connect;
  Timer? _poll;
  final _text = TextEditingController();

  GemeindeAppChatService get _service => ref.read(gemeindeAppChatServiceProvider);
  int? get _tenantId => ref.read(currentTenantIdProvider);

  GemeindeAppOption? get _option {
    final options = widget.item.options;
    if (options.isEmpty) return null;
    return options.firstWhere((o) => o.id == _optionId, orElse: () => options.first);
  }

  @override
  void initState() {
    super.initState();
    _optionId = widget.item.options.isEmpty ? null : widget.item.options.first.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.connectOnly) {
        _startConnect();
      } else {
        _load();
      }
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    _text.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final tenantId = _tenantId;
    if (tenantId == null) return;
    setState(() => _state = _State.loading);
    try {
      final result = await _service.chats(tenantId);
      if (!mounted) return;
      if (!result.linked) {
        setState(() {
          _message = result.message;
          _state = _State.notLinked;
        });
        return;
      }
      String? last;
      try {
        last = (await SharedPreferences.getInstance()).getString('$_lastChatKey$tenantId');
      } catch (_) {
        // no preferences on this platform: first chat
      }
      if (!mounted) return;
      setState(() {
        _chats = result.chats;
        _chatId = preselectGemeindeAppChat(result.chats, last);
        _state = _State.chats;
      });
    } on GemeindeAppChatException catch (e) {
      if (!mounted) return;
      if (e.noAccount) {
        await _startConnect();
        return;
      }
      setState(() {
        _message = e.message;
        _state = _State.error;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _message = null;
        _state = _State.error;
      });
    }
  }

  Future<void> _startConnect() async {
    final tenantId = _tenantId;
    if (tenantId == null) return;
    setState(() => _state = _State.loading);
    try {
      final answer = await _service.connect(tenantId);
      if (!mounted) return;
      if (answer.linked) {
        await _connected(answer.name);
        return;
      }
      setState(() {
        _connect = answer;
        _state = _State.connect;
      });
      _poll?.cancel();
      _poll = Timer.periodic(_pollEvery, (_) => _checkConnected());
    } on GemeindeAppChatException catch (e) {
      if (!mounted) return;
      setState(() {
        _message = e.message;
        _state = _State.error;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _message = null;
        _state = _State.error;
      });
    }
  }

  Future<void> _checkConnected() async {
    final tenantId = _tenantId;
    if (!mounted || _state != _State.connect || tenantId == null) {
      _poll?.cancel();
      return;
    }
    if (_connect?.expiredAt(DateTime.now()) ?? false) {
      _poll?.cancel();
      setState(() {});
      return;
    }
    try {
      final status = await _service.connectStatus(tenantId);
      if (!mounted || !status.linked || _state != _State.connect) return;
      _poll?.cancel();
      ToastHelper.showSuccess(context, context.l10n.gemeindeAppChatConnectedAs(status.name ?? _email));
      await _connected(status.name);
    } catch (_) {
      // try again on the next tick
    }
  }

  Future<void> _connected(String? name) async {
    if (widget.connectOnly) {
      Navigator.of(context).pop(name ?? '');
      return;
    }
    await _load();
  }

  String get _email => ref.read(supabaseClientProvider).auth.currentUser?.email ?? '';

  Future<void> _openInGemeindeApp() async {
    final url = _connect?.url;
    if (url == null) return;
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      // no browser / app link handler: the code still works
    }
  }

  Future<void> _copyCode() async {
    final code = _connect?.code;
    if (code == null) return;
    await Clipboard.setData(ClipboardData(text: code));
    if (mounted) ToastHelper.showSuccess(context, context.l10n.gemeindeAppChatCodeCopied);
  }

  Future<void> _send() async {
    final tenantId = _tenantId;
    final chatId = _chatId;
    final option = _option;
    if (tenantId == null || chatId == null || option == null || _sending) return;
    final l10n = context.l10n;
    setState(() => _sending = true);
    String? error;
    try {
      await sendGemeindeAppOption(_service, tenantId, chatId, option, _text.text);
    } on GemeindeAppChatException catch (e) {
      error = e.message ?? l10n.gemeindeAppChatFailed;
    } catch (_) {
      error = l10n.gemeindeAppChatFailed;
    }
    if (!mounted) return;
    setState(() => _sending = false);
    if (error != null) {
      ToastHelper.showError(context, error);
      return;
    }
    try {
      await (await SharedPreferences.getInstance()).setString('$_lastChatKey$tenantId', chatId);
    } catch (_) {
      // remembering the chat is optional
    }
    if (!mounted) return;
    ToastHelper.showSuccess(context, l10n.gemeindeAppChatSent);
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final item = widget.item;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          RdSheetTitle(widget.connectOnly ? l10n.gemeindeAppChatConnectTitle : l10n.gemeindeAppChatSendTo),
          if (!widget.connectOnly) ...[
            RdGroupedList(
              children: [
                RdListRow(
                  title: item.title,
                  subtitle: item.subtitle,
                  leading: Icon(item.icon ?? Icons.description_outlined, color: p.primary),
                  showChevron: false,
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          ..._body(context),
        ],
      ),
    );
  }

  List<Widget> _body(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    switch (_state) {
      case _State.loading:
        return const [Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))];
      case _State.notLinked:
        return [
          Text(l10n.gemeindeAppChatNotLinkedTitle, style: RdType.section(p)),
          const SizedBox(height: 6),
          RdHintBox(_message ?? l10n.gemeindeAppChatNotLinkedText),
        ];
      case _State.error:
        return [
          RdHintBox(_message ?? l10n.gemeindeAppChatFailed, liveRegion: true),
          const SizedBox(height: 8),
          RdTextLink(label: l10n.gemeindeAppChatRetry, onTap: widget.connectOnly ? _startConnect : _load),
        ];
      case _State.connect:
        return _connectBody(context);
      case _State.chats:
        return _chatsBody(context);
    }
  }

  List<Widget> _connectBody(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final connect = _connect;
    final expired = connect?.expiredAt(DateTime.now()) ?? false;
    final url = connect?.url;
    return [
      if (!widget.connectOnly) ...[
        Text(l10n.gemeindeAppChatConnectTitle, style: RdType.section(p)),
        const SizedBox(height: 6),
      ],
      Text(l10n.gemeindeAppChatConnectText, style: RdType.body(p)),
      const SizedBox(height: 8),
      Text.rich(
        TextSpan(
          children: [
            TextSpan(text: '${l10n.gemeindeAppChatYourAccount} ', style: RdType.meta(p)),
            TextSpan(text: _email, style: RdType.body(p).copyWith(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
      const SizedBox(height: 16),
      if (expired)
        RdGroupedList(
          children: [
            RdListRow(
              title: l10n.gemeindeAppChatConnectExpired,
              leading: Icon(Icons.refresh, color: p.primary),
              showChevron: false,
              onTap: _startConnect,
            ),
          ],
        )
      else ...[
        if (url != null)
          RdPrimaryButton(
            label: l10n.gemeindeAppChatConfirmInApp,
            icon: Icons.open_in_new,
            onPressed: _openInGemeindeApp,
          ),
        const SizedBox(height: 16),
        RdCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (url != null) ...[
                ExcludeSemantics(
                  child: QrImageView(
                    data: url,
                    size: 112,
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.all(4),
                  ),
                ),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.gemeindeAppChatConnectCodeHint, style: RdType.meta(p)),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: _copyCode,
                      child: Text(
                        formatGemeindeAppCode(connect?.code),
                        style: RdType.title(p).copyWith(letterSpacing: 3),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(l10n.gemeindeAppChatConnectValid, style: RdType.meta(p, size: 13)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Semantics(
          liveRegion: true,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: p.text2)),
              const SizedBox(width: 10),
              Flexible(child: Text(l10n.gemeindeAppChatWaitingForConfirm, style: RdType.meta(p))),
            ],
          ),
        ),
      ],
    ];
  }

  List<Widget> _chatsBody(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final options = widget.item.options;
    final option = _option;
    return [
      if (options.length > 1) ...[
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final o in options)
              RdChoiceChip(label: o.label, selected: o.id == option?.id, onTap: () => setState(() => _optionId = o.id)),
          ],
        ),
        const SizedBox(height: 16),
      ],
      if (_chats.isEmpty)
        RdHintBox(l10n.gemeindeAppChatNoChats)
      else ...[
        RdGroupLabel(l10n.gemeindeAppChatChooseChat),
        RdGroupedList(
          children: [
            for (final chat in _chats)
              RdListRow(
                title: chat.title,
                leading: Icon(Icons.forum_outlined, color: p.primary),
                trailing: RdSheetCheck(chat.id == _chatId),
                showChevron: false,
                selected: chat.id == _chatId,
                onTap: () => setState(() => _chatId = chat.id),
              ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _text,
          minLines: 2,
          maxLines: 5,
          maxLength: 500,
          decoration: InputDecoration(
            labelText: option is GemeindeAppTextOption ? l10n.gemeindeAppChatMessageAbove : l10n.gemeindeAppChatMessage,
            hintText: l10n.gemeindeAppChatMessagePlaceholder,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        RdPrimaryButton(
          label: l10n.gemeindeAppChatSend,
          icon: Icons.send,
          loading: _sending,
          onPressed: _chatId == null ? null : _send,
        ),
      ],
    ];
  }
}
