import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/config/supabase_config.dart' show currentAuthUserIdProvider;
import '../../../../core/providers/debug_providers.dart';
import '../../../../core/providers/person_detail_providers.dart' show personProvider;
import '../../../../core/providers/person_note_providers.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/design_theme.dart';
import '../../../../core/utils/dialog_helper.dart';
import '../../../../core/utils/error_message.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../data/models/person_note/person_note.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/adaptive/adaptive.dart' show AppActionSheetAction, showAppActionSheet;
import '../../../../shared/widgets/components/components.dart';
import '../../../today/presentation/widgets/today_common.dart' show RdInfoCard;
import '../widgets/members/person_notes.dart';

/// "Notizen" of a person, like a chat: oldest at the top, newest at the
/// bottom next to the input. Own entries on the right. Long-press an entry
/// to copy it, change or delete an own one (an Admin may delete any).
/// Only Admins and Verantwortliche get here (person page section).
class RdPersonNotesPage extends ConsumerStatefulWidget {
  const RdPersonNotesPage({super.key, required this.personId, this.write = false});

  final int personId;

  /// Opened with "Notiz schreiben": the keyboard comes up at once.
  final bool write;

  @override
  ConsumerState<RdPersonNotesPage> createState() => _RdPersonNotesPageState();
}

enum _NoteAction { edit, copy, delete }

class _RdPersonNotesPageState extends ConsumerState<RdPersonNotesPage> {
  final _input = TextEditingController();
  final _focus = FocusNode();

  /// The own entry being changed in the input, null while writing a new one.
  PersonNote? _editing;
  bool _busy = false;

  int get _id => widget.personId;

  @override
  void initState() {
    super.initState();
    _input.addListener(() => setState(() {}));
    if (widget.write) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _busy) return;
    final l10n = context.l10n;
    // TENANT: bound before the first await.
    final repo = ref.read(personNoteRepositoryWithTenantProvider);
    if (!repo.hasTenantId) return;
    final editing = _editing;
    setState(() => _busy = true);
    try {
      if (editing == null) {
        await repo.create(_id, text);
      } else {
        await repo.update(editing.id, text);
      }
      ref.invalidate(personNotesProvider(_id));
      if (!mounted) return;
      _input.clear();
      setState(() => _editing = null);
    } catch (e) {
      if (mounted) ToastHelper.showError(context, '${l10n.personNotesSaveFailed} ${friendlyErrorMessage(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _cancelEdit() {
    _input.clear();
    setState(() => _editing = null);
  }

  Future<void> _actions(RdNoteItem item, {required bool own, required bool isAdmin}) async {
    final l10n = context.l10n;
    final note = item.note;
    final date = note.createdAt;
    final canChange = item.stored && own;
    final canDelete = item.stored && (own || isAdmin);
    final action = await showAppActionSheet<_NoteAction>(
      context,
      title: own && date != null
          ? l10n.personNotesOwnTitle(rdNoteDate(date))
          : rdNoteAuthor(context, note, null).isEmpty
              ? l10n.personNotesTalk
              : l10n.personNotesOtherTitle(rdNoteAuthor(context, note, null)),
      message: item.stored && !own ? l10n.personNotesOwnOnlyHint : null,
      actions: [
        if (canChange) AppActionSheetAction(label: l10n.commonEdit, value: _NoteAction.edit, icon: Icons.edit_outlined),
        AppActionSheetAction(label: l10n.personNotesCopy, value: _NoteAction.copy, icon: Icons.copy_outlined),
        if (canDelete)
          AppActionSheetAction(
            label: l10n.commonDelete,
            value: _NoteAction.delete,
            icon: Icons.delete_outline,
            destructive: true,
          ),
      ],
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _NoteAction.edit:
        _input.text = note.text;
        _input.selection = TextSelection.collapsed(offset: note.text.length);
        setState(() => _editing = note);
        _focus.requestFocus();
      case _NoteAction.copy:
        await Clipboard.setData(ClipboardData(text: note.text));
        if (mounted) ToastHelper.showSuccess(context, l10n.personNotesCopied);
      case _NoteAction.delete:
        await _delete(note);
    }
  }

  Future<void> _delete(PersonNote note) async {
    final l10n = context.l10n;
    final repo = ref.read(personNoteRepositoryWithTenantProvider);
    if (!repo.hasTenantId) return;
    final ok = await DialogHelper.showConfirmation(
      context,
      title: l10n.personNotesDeleteTitle,
      message: l10n.personNotesDeleteMessage,
      confirmText: l10n.commonDelete,
      isDestructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await repo.delete(note.id);
      ref.invalidate(personNotesProvider(_id));
      if (_editing?.id == note.id) _cancelEdit();
    } catch (e) {
      if (mounted) ToastHelper.showError(context, '${l10n.personNotesDeleteFailed} ${friendlyErrorMessage(e)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final person = ref.watch(personProvider(_id)).valueOrNull;
    final async = ref.watch(personNotesProvider(_id));
    final me = ref.watch(currentAuthUserIdProvider);
    final isAdmin = ref.watch(effectiveRoleProvider).isAdmin;
    final name = person == null ? '' : '${person.firstName} ${person.lastName}'.trim();
    final items = person == null ? const <RdNoteItem>[] : rdNoteItems(async.valueOrNull ?? const [], person);

    Widget body;
    if (async.isLoading && !async.hasValue) {
      body = ListView(padding: const EdgeInsets.all(20), children: [RdInfoCard(text: l10n.redesignTodayLoading, loading: true)]);
    } else if (async.hasError && !async.hasValue) {
      body = ListView(padding: const EdgeInsets.all(20), children: [
        RdInfoCard(
          text: l10n.personNotesLoadFailed,
          icon: Icons.cloud_off_outlined,
          action: RdOutlineButton(
            label: l10n.redesignCommonRetry,
            onPressed: () => ref.invalidate(personNotesProvider(_id)),
          ),
        ),
      ]);
    } else if (items.isEmpty) {
      body = ListView(padding: const EdgeInsets.all(20), children: [
        RdInfoCard(text: l10n.personNotesEmpty, icon: Icons.forum_outlined),
      ]);
    } else {
      // Newest at the bottom, like a chat: the list is built from the end.
      final rows = <Widget>[];
      String? lastDay;
      for (final item in items) {
        final at = item.note.createdAt?.toLocal();
        final day = at == null ? null : DateFormat.yMMMMd(currentIntlLocale()).format(at);
        if (day != null && day != lastDay) {
          rows.add(_DayLabel(day));
          lastDay = day;
        }
        final own = me != null && item.stored && item.note.authorId == me;
        rows.add(_Bubble(
          item: item,
          own: own,
          author: rdNoteAuthor(context, item.note, me),
          selected: _editing?.id == item.note.id && item.stored,
          onLongPress: () => _actions(item, own: own, isAdmin: isAdmin),
        ));
      }
      body = ListView(
        reverse: true,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        children: rows.reversed.toList(),
      );
    }

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      RdBackLink(
                        label: name.isEmpty ? l10n.redesignTabMembers : name,
                        onTap: () => context.canPop() ? context.pop() : context.go(RedesignRoutes.person(_id)),
                      ),
                      const SizedBox(height: 4),
                      Semantics(header: true, child: Text(l10n.personNotesTitle, style: RdType.title(p))),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(Icons.lock_outline, size: 15, color: p.text2),
                          const SizedBox(width: 6),
                          Flexible(child: Text(l10n.personNotesLeadsOnly, style: RdType.meta(p, size: 13.5))),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(child: body),
                _InputBar(
                  controller: _input,
                  focus: _focus,
                  editing: _editing != null,
                  busy: _busy,
                  onSend: _send,
                  onCancelEdit: _cancelEdit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DayLabel extends StatelessWidget {
  const _DayLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 8),
        child: Text(text, textAlign: TextAlign.center, style: RdType.meta(context.rd, size: 12.5)),
      );
}

/// One entry: own ones on the right in the tinted colour, the others on
/// the left in white. Author (+ "Gespräch"/"Bisherige Notiz") on top, time
/// and "bearbeitet" below.
class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.item,
    required this.own,
    required this.author,
    required this.selected,
    required this.onLongPress,
  });

  final RdNoteItem item;
  final bool own;
  final String author;
  final bool selected;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final note = item.note;
    final at = note.createdAt?.toLocal();
    final foot = [
      // The copied former note has no real time.
      if (at != null && note.kind != PersonNoteKind.legacy) DateFormat.Hm(currentIntlLocale()).format(at),
      if (note.isEdited) l10n.personNotesEdited,
    ].join(' · ');
    const r = Radius.circular(18);
    const tail = Radius.circular(6);
    final maxWidth = MediaQuery.sizeOf(context).width.clamp(0.0, 720.0) * 0.84;
    return Align(
      alignment: own ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: own ? p.soft : p.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.only(
                  topLeft: r,
                  topRight: r,
                  bottomLeft: own ? r : tail,
                  bottomRight: own ? tail : r,
                ),
                side: selected ? BorderSide(color: p.primary, width: 2) : BorderSide.none,
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onLongPress: onLongPress,
                // Desktop: right click opens the same menu.
                onSecondaryTap: onLongPress,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(13, 9, 13, 8),
                  child: Column(
                    crossAxisAlignment: own ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (author.isNotEmpty)
                            Text(author, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.softText)),
                          if (note.kind == PersonNoteKind.talk) RdNoteKindPill(item),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(note.text, style: TextStyle(fontSize: 15.5, height: 1.38, color: p.text)),
                      if (foot.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(foot, style: RdType.meta(p, size: 11.5)),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
      ),
    );
  }
}

/// Input at the bottom: grows to five lines, the round button sends. While
/// changing an own entry a line "Notiz bearbeiten ×" sits above it.
class _InputBar extends StatelessWidget {
  const _InputBar({
    required this.controller,
    required this.focus,
    required this.editing,
    required this.busy,
    required this.onSend,
    required this.onCancelEdit,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final bool editing;
  final bool busy;
  final VoidCallback onSend;
  final VoidCallback onCancelEdit;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final canSend = !busy && controller.text.trim().isNotEmpty;
    return Container(
      decoration: BoxDecoration(color: p.bg, border: Border(top: BorderSide(color: p.line))),
      padding: EdgeInsets.fromLTRB(14, 8, 10, 8 + MediaQuery.paddingOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (editing)
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 4),
              child: Row(
                children: [
                  Icon(Icons.edit_outlined, size: 16, color: p.softText),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(l10n.personNotesEditing,
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: p.softText)),
                  ),
                  IconButton(
                    tooltip: l10n.commonCancel,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.close, size: 20, color: p.text2),
                    onPressed: onCancelEdit,
                  ),
                ],
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  key: const Key('person-notes-input'),
                  controller: controller,
                  focusNode: focus,
                  minLines: 1,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: l10n.personNotesInputHint,
                    isDense: true,
                    filled: true,
                    fillColor: p.surface,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide(color: p.line)),
                    enabledBorder:
                        OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide(color: p.line)),
                    focusedBorder:
                        OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide(color: p.primary)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Semantics(
                button: true,
                label: l10n.personNotesSend,
                child: Material(
                  color: canSend ? p.primary : p.track,
                  shape: const CircleBorder(),
                  child: InkWell(
                    key: const Key('person-notes-send'),
                    customBorder: const CircleBorder(),
                    onTap: canSend ? onSend : null,
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: busy
                          ? Padding(
                              padding: const EdgeInsets.all(12),
                              child: CircularProgressIndicator(strokeWidth: 2, color: p.onPrimary),
                            )
                          : Icon(editing ? Icons.check : Icons.arrow_upward, color: canSend ? p.onPrimary : p.text2),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
