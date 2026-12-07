import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../../core/config/supabase_config.dart' show currentAuthUserIdProvider;
import '../../../../../core/constants/enums.dart';
import '../../../../../core/providers/person_note_providers.dart';
import '../../../../../core/router/app_routes.dart';
import '../../../../../core/theme/design_theme.dart';
import '../../../../../data/models/person/person.dart';
import '../../../../../data/models/person_note/person_note.dart';
import '../../../../../l10n/l10n.dart';
import '../../../../../shared/widgets/components/components.dart';

/// Notes of a person are read and written by Admins and Verantwortliche
/// (the database allows nobody else).
bool rdCanSeePersonNotes(Role role) => role.isAdmin || role.isResponsible;

/// A shown entry: a stored [PersonNote], or (id null) the person's old
/// single note that the old app still writes and that is not stored as an
/// entry yet. That one can only be read and copied.
class RdNoteItem {
  const RdNoteItem(this.note, {this.oldApp = false});

  final PersonNote note;

  /// The text of `player.notes` without a stored entry.
  final bool oldApp;

  bool get stored => !oldApp;
}

/// Stored entries (oldest first) plus the old single note at the top when
/// no "Bisherige Notiz" entry has its text (old app wrote it later, or the
/// copy has not run yet).
List<RdNoteItem> rdNoteItems(List<PersonNote> notes, Person person) {
  final old = (person.notes ?? '').trim();
  final hasOld = old.isNotEmpty && !notes.any((n) => n.kind == PersonNoteKind.legacy && n.text.trim() == old);
  return [
    if (hasOld)
      RdNoteItem(
        PersonNote(id: -1, tenantId: person.tenantId ?? 0, personId: person.id ?? 0, text: old, kind: PersonNoteKind.legacy),
        oldApp: true,
      ),
    for (final n in notes) RdNoteItem(n),
  ];
}

/// "Du", the author's name, or what the entry is when nobody is known.
String rdNoteAuthor(BuildContext context, PersonNote note, String? me) {
  final l10n = context.l10n;
  if (me != null && note.authorId == me) return l10n.personNotesYou;
  final name = (note.authorName ?? '').trim();
  if (name.isNotEmpty) return name;
  return switch (note.kind) {
    PersonNoteKind.legacy => l10n.personNotesLegacy,
    PersonNoteKind.talk => l10n.personNotesTalk,
    PersonNoteKind.note => l10n.personNotesUnknownAuthor,
  };
}

/// "5. Dez." this year, "5. Dez. 2025" before.
String rdNoteDate(DateTime date) {
  final local = date.toLocal();
  final locale = currentIntlLocale();
  return local.year == DateTime.now().year
      ? DateFormat.MMMd(locale).format(local)
      : DateFormat.yMMMd(locale).format(local);
}

/// Small label of a talk or the former note ("Gespräch", "Bisherige Notiz").
class RdNoteKindPill extends StatelessWidget {
  const RdNoteKindPill(this.item, {super.key});

  final RdNoteItem item;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return switch (item.note.kind) {
      PersonNoteKind.talk => RdPill(l10n.personNotesTalk, tone: RdTone.primary),
      PersonNoteKind.legacy => RdPill(item.oldApp ? l10n.personNotesLegacyOldApp : l10n.personNotesLegacy),
      PersonNoteKind.note => const SizedBox.shrink(),
    };
  }
}

/// "Notizen · nur Leitung" on the person page: the two newest entries,
/// "Alle N Notizen" and "Notiz schreiben". Every row opens the page.
class RdPersonNotesSection extends ConsumerWidget {
  const RdPersonNotesSection({super.key, required this.person});

  final Person person;

  static const _preview = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rd;
    final l10n = context.l10n;
    final id = person.id;
    if (id == null) return const SizedBox.shrink();
    final async = ref.watch(personNotesProvider(id));
    final me = ref.watch(currentAuthUserIdProvider);
    final items = rdNoteItems(async.valueOrNull ?? const [], person);
    final newest = items.reversed.take(_preview).toList();
    void open({bool write = false}) => context.push(RedesignRoutes.personNotes(id, write: write));

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RdGroupLabel(l10n.personNotesSection),
          RdGroupedList(
            children: [
              for (final item in newest)
                _NoteRow(
                  item: item,
                  author: rdNoteAuthor(context, item.note, me),
                  onTap: open,
                ),
              if (async.hasError && !async.hasValue)
                RdListRow(
                  title: l10n.personNotesLoadFailed,
                  titleColor: p.text2,
                  leading: Icon(Icons.refresh, color: p.softText),
                  showChevron: false,
                  onTap: () => ref.invalidate(personNotesProvider(id)),
                ),
              if (items.length > _preview)
                RdListRow(
                  key: const Key('person-notes-all'),
                  title: l10n.personNotesAll(items.length),
                  leading: Icon(Icons.forum_outlined, color: p.softText),
                  onTap: open,
                ),
              RdListRow(
                key: const Key('person-notes-write'),
                title: l10n.personNotesWrite,
                leading: Icon(Icons.add_circle_outline, color: p.softText),
                onTap: () => open(write: true),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One entry on the person page: "Anna Leitner · 5. Dez." over the text
/// (three lines at most).
class _NoteRow extends StatelessWidget {
  const _NoteRow({required this.item, required this.author, required this.onTap});

  final RdNoteItem item;
  final String author;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final date = item.note.createdAt;
    final meta = [author, if (date != null) rdNoteDate(date)].join(' · ');
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(child: Text(meta, style: RdType.meta(p, size: 13), overflow: TextOverflow.ellipsis)),
                if (item.note.kind != PersonNoteKind.note) ...[
                  const SizedBox(width: 6),
                  RdNoteKindPill(item),
                ],
              ],
            ),
            const SizedBox(height: 3),
            Text(
              item.note.text,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 15.5, height: 1.35, color: p.text),
            ),
          ],
        ),
      ),
    );
  }
}
