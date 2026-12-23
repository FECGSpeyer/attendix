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

/// Other details of the old list's eye menu that can be shown in the rows
/// (besides the extra fields). Group, Anwesenheit, Stimmführung and
/// Pausiert are always shown in the new list.
enum RdMembersShowOption {
  birthday,
  instruments,
  otherDuties,
  teacher,
  testResult,
  notes,
  photo,
  critical,
  newPerson,
  examinee,
}

/// Stored id of [option] in [rdMembersShownFieldsProvider]; `@` keeps it
/// apart from extra field ids.
String rdMembersShowOptionKey(RdMembersShowOption option) => '@${option.name}';

/// The options the group offers, like the old list: Instrumente only in a
/// choir, Lehrer only with "Lehrer pflegen", VoS extras only there.
List<RdMembersShowOption> rdMembersShowOptions({
  required bool choir,
  required bool teachers,
  required bool vos,
}) => [
      RdMembersShowOption.birthday,
      if (choir) RdMembersShowOption.instruments,
      RdMembersShowOption.otherDuties,
      if (teachers) RdMembersShowOption.teacher,
      if (vos) RdMembersShowOption.testResult,
      RdMembersShowOption.notes,
      RdMembersShowOption.photo,
      RdMembersShowOption.critical,
      if (vos) RdMembersShowOption.newPerson,
      if (vos) RdMembersShowOption.examinee,
    ];

/// The chosen [options] among the stored [shown] ids.
Set<RdMembersShowOption> rdMembersShownOptions(Set<String> shown, List<RdMembersShowOption> options) => {
      for (final o in options)
        if (shown.contains(rdMembersShowOptionKey(o))) o,
    };
