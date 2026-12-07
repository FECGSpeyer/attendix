import 'package:flutter/foundation.dart';

/// Kind of a [PersonNote] (column `kind`).
enum PersonNoteKind {
  /// Written on the "Notizen" page.
  note('note'),

  /// Written with "Gespräch eintragen".
  talk('talk'),

  /// The former single note (player.notes), copied once.
  legacy('legacy');

  const PersonNoteKind(this.value);
  final String value;

  static PersonNoteKind fromValue(String? value) =>
      PersonNoteKind.values.firstWhere((k) => k.value == value, orElse: () => PersonNoteKind.note);
}

/// One entry of the notes of a person (table `person_notes`, see
/// supabase/sql/person_notes.sql). Only Admins and Verantwortliche read
/// them. Author, name and times are set by the database.
@immutable
class PersonNote {
  const PersonNote({
    required this.id,
    required this.tenantId,
    required this.personId,
    required this.text,
    this.createdAt,
    this.authorId,
    this.authorName,
    this.kind = PersonNoteKind.note,
    this.editedAt,
  });

  final int id;
  final int tenantId;
  final int personId;
  final String text;
  final DateTime? createdAt;
  final String? authorId;
  final String? authorName;
  final PersonNoteKind kind;
  final DateTime? editedAt;

  bool get isEdited => editedAt != null;

  PersonNote copyWith({String? text, DateTime? editedAt}) => PersonNote(
        id: id,
        tenantId: tenantId,
        personId: personId,
        text: text ?? this.text,
        createdAt: createdAt,
        authorId: authorId,
        authorName: authorName,
        kind: kind,
        editedAt: editedAt ?? this.editedAt,
      );

  factory PersonNote.fromJson(Map<String, dynamic> json) => PersonNote(
        id: _int(json['id']) ?? 0,
        tenantId: _int(json['tenant_id']) ?? 0,
        personId: _int(json['person_id']) ?? 0,
        text: (json['text'] ?? '').toString(),
        createdAt: _date(json['created_at']),
        authorId: json['author_id']?.toString(),
        authorName: json['author_name']?.toString(),
        kind: PersonNoteKind.fromValue(json['kind']?.toString()),
        editedAt: _date(json['edited_at']),
      );

  static int? _int(Object? v) => v is int ? v : int.tryParse('${v ?? ''}');
  static DateTime? _date(Object? v) => v == null ? null : DateTime.tryParse(v.toString());

  @override
  bool operator ==(Object other) =>
      other is PersonNote &&
      other.id == id &&
      other.tenantId == tenantId &&
      other.personId == personId &&
      other.text == text &&
      other.createdAt == createdAt &&
      other.authorId == authorId &&
      other.authorName == authorName &&
      other.kind == kind &&
      other.editedAt == editedAt;

  @override
  int get hashCode => Object.hash(id, tenantId, personId, text, createdAt, authorId, authorName, kind, editedAt);
}
