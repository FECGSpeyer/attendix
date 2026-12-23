import '../../../data/models/person/person.dart';
import '../../../data/models/tenant/tenant.dart';

/// Extra field types that can be shown in the rows of the Mitglieder tab
/// (old list: eye menu with Ja/Nein, Text, Auswahl, Gemeinde and Zahl).
bool rdMembersShowableField(ExtraField f) =>
    const ['boolean', 'text', 'select', 'number', 'bfecg_church'].contains(f.type);

/// One shown extra field of a member row: a small pill ("Als Chip") or a
/// line below the name ("Unter dem Namen"), as set at the field.
class RdMemberFieldText {
  const RdMemberFieldText(this.text, {required this.underneath});

  final String text;
  final bool underneath;

  @override
  bool operator ==(Object other) =>
      other is RdMemberFieldText && other.text == text && other.underneath == underneath;

  @override
  int get hashCode => Object.hash(text, underneath);

  @override
  String toString() => 'RdMemberFieldText($text, underneath: $underneath)';
}

/// The texts of the [shown] extra fields of [person], in the order of
/// [fields] (old list: only set values; Ja/Nein shows the field's name when
/// yes). [churchNames] maps church ids to names for Gemeinde fields.
List<RdMemberFieldText> rdMemberFieldTexts(
  Person person,
  List<ExtraField> fields,
  Set<String> shown, {
  Map<String, String> churchNames = const {},
}) {
  if (shown.isEmpty) return const [];
  final values = person.additionalFields ?? const <String, dynamic>{};
  final result = <RdMemberFieldText>[];
  for (final f in fields) {
    if (!shown.contains(f.id) || !rdMembersShowableField(f)) continue;
    final raw = values[f.id];
    if (raw == null || raw == false || raw == 'false' || raw == 0) continue;
    final value = raw.toString().trim();
    if (value.isEmpty) continue;
    final underneath = f.displayMode == 'underneath';
    final String text;
    switch (f.type) {
      case 'boolean':
        if (raw != true && value != 'true') continue;
        text = f.name;
      case 'bfecg_church':
        final name = churchNames[value] ?? value;
        text = underneath ? '${f.name}: $name' : name;
      case 'number':
        text = underneath ? '${f.name}: $value' : '${f.name} $value';
      default:
        text = underneath ? '${f.name}: $value' : value;
    }
    result.add(RdMemberFieldText(text, underneath: underneath));
  }
  return result;
}
