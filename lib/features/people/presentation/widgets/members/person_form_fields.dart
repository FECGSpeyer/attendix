import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../core/providers/church_providers.dart';
import '../../../../../core/providers/debug_providers.dart' show effectiveRoleProvider;
import '../../../../../core/providers/parent_providers.dart';
import '../../../../../core/providers/profile_providers.dart' show personExtraFieldsProvider;
import '../../../../../core/providers/shift_providers.dart';
import '../../../../../core/providers/teacher_providers.dart';
import '../../../../../core/providers/tenant_providers.dart';
import '../../../../../core/logic/words.dart';
import '../../../../../core/theme/design_theme.dart';
import '../../../../../core/utils/extra_field_utils.dart' show parseExtraFieldNumber;
import '../../../../../core/utils/helper_member.dart';
import '../../../../../core/utils/person_matcher.dart' show RankedMatch;
import '../../../../../data/models/parent/parent_model.dart';
import '../../../../../data/models/person/person.dart';
import '../../../../../data/models/shift/shift_plan.dart';
import '../../../../../data/models/teacher/teacher.dart';
import '../../../../../data/models/tenant/tenant.dart';
import '../../../../../data/repositories/cross_tenant_person_repository.dart' show CrossTenantPersonCandidate;
import '../../../../../l10n/l10n.dart';
import '../../../../../shared/widgets/adaptive/adaptive.dart';
import '../../../../../shared/widgets/components/components.dart';
import '../../../../attendance/presentation/widgets/event/form_widgets.dart';
import '../../../../teachers/presentation/widgets/teacher_create_sheet.dart' show showRdAddTeacherSheet;
import '../../../../settings/presentation/widgets/manage/manage_list.dart' show rdLoadedValue;
import '../../../person_extra_fields.dart' show otherOrchestraOptions, personExtraFields;
import '../../../person_write.dart' show personUtcMidnightIso;
import '../church_picker_sheet.dart';
import 'person_form.dart' show RdPersonColumnsChanged, RdPersonExtraChanged;

String? _textOrNull(String s) => s.trim().isEmpty ? null : s.trim();

/// Persons of other instances matching the typed name (Ionic
/// person.page name suggestions): tapping one takes over its data.
class RdPersonMatchList extends StatelessWidget {
  const RdPersonMatchList({super.key, required this.matches, required this.onSelected, required this.onDismiss});

  final List<RankedMatch<CrossTenantPersonCandidate>> matches;
  final ValueChanged<CrossTenantPersonCandidate> onSelected;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: RdGroupLabel(l10n.redesignPersonFormMatchFound)),
            RdTextLink(label: l10n.redesignPersonFormMatchDismiss, onTap: onDismiss),
          ],
        ),
        RdGroupedList(
          children: [
            for (final m in matches)
              RdListRow(
                title: m.candidate.label,
                subtitle: [
                  m.reason,
                  if (m.candidate.person.appId != null) l10n.personAccountBadge,
                ].where((s) => s.isNotEmpty).join(' · '),
                leading: Icon(Icons.person_search, color: context.rd.softText),
                onTap: () => onSelected(m.candidate),
              ),
          ],
        ),
      ],
    );
  }
}

/// Which fields [RdPersonMoreFields] shows: all of them ("Neue Person",
/// below "Weitere Angaben") or one section of "Bearbeiten".
enum RdPersonFieldsPart {
  all,

  /// "In der Gruppe": Stimmführer, dates, Lehrer, Eltern, Aushilfe, VoS,
  /// Schichten (below [RdPersonMoreFields.leading], e.g. the Instrument row).
  group,

  /// "Persönlich": Geburtstag and Sonstige Dienste.
  personal,

  /// "Zusatzfelder" with its label (nothing without fields).
  extra,
}

/// "Weitere Angaben": secondary person fields with tenant/main-group visibility
/// rules and extra fields.
class RdPersonMoreFields extends ConsumerStatefulWidget {
  const RdPersonMoreFields({
    super.key,
    required this.person,
    required this.isMainGroup,
    required this.additionalValues,
    required this.onColumns,
    required this.onExtra,
    this.birthdayHighlight = false,
    this.part = RdPersonFieldsPart.all,
    this.leading = const [],
  });

  final RdPersonFieldsPart part;

  /// Rows on top of the first list of [RdPersonFieldsPart.group].
  final List<Widget> leading;

  /// Current values (draft or stored).
  final Person person;
  final bool isMainGroup;
  final Map<String, dynamic> additionalValues;
  final RdPersonColumnsChanged onColumns;
  final RdPersonExtraChanged onExtra;

  /// Birthday not confirmed yet (Ionic warning colour).
  final bool birthdayHighlight;

  @override
  ConsumerState<RdPersonMoreFields> createState() => _RdPersonMoreFieldsState();
}

class _RdPersonMoreFieldsState extends ConsumerState<RdPersonMoreFields> {
  final Map<String, TextEditingController> _texts = {};

  TextEditingController _text(String key, String? initial) =>
      _texts.putIfAbsent(key, () => TextEditingController(text: initial ?? ''));

  @override
  void dispose() {
    for (final c in _texts.values) {
      c.dispose();
    }
    super.dispose();
  }

  Person get _p => widget.person;

  Future<void> _pickDate(String column, String? current, {bool birthday = false, DateTime? lastDate}) async {
    final initial = DateTime.tryParse(current ?? '')?.toLocal() ?? DateTime.now();
    final picked = await showAppDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: lastDate ?? DateTime.now(),
    );
    if (picked == null || !mounted) return;
    widget.onColumns({
      column: personUtcMidnightIso(picked),
      if (birthday) 'correctBirthday': true,
    });
  }

  /// Aushilfe on (asks for the last day first; nothing is stored when the
  /// picker is cancelled, so no Termin is touched) or off.
  void _toggleHelper(bool on) {
    if (on) {
      _pickHelperDay();
    } else {
      widget.onExtra(helperUntilKey, null);
    }
  }

  Future<void> _pickHelperDay() async {
    final current = DateTime.tryParse(helperUntilOf(widget.additionalValues) ?? '') ?? DateTime.now();
    final today = DateTime.now();
    final picked = await showAppDatePicker(
      context: context,
      initialDate: current.isBefore(today) ? today : current,
      firstDate: DateTime(today.year, today.month, today.day),
      lastDate: DateTime(today.year + 5),
    );
    if (picked == null || !mounted) return;
    widget.onExtra(helperUntilKey, helperDay(picked));
  }

  Future<T?> _choose<T>(String title, List<(T, String)> options) => showAppActionSheet<T>(
    context,
    title: title,
    actions: [for (final o in options) AppActionSheetAction<T>(value: o.$1, label: o.$2)],
  );

  /// Teacher picker; admins/responsibles also get "Neuer Lehrer".
  Future<void> _pickTeacher(List<Teacher> teachers) async {
    final l10n = context.l10n;
    final role = ref.read(effectiveRoleProvider);
    final canAdd = role.isAdmin || role.isResponsible;
    const addNew = -1;
    const none = -2;
    final options = [
      for (final t in teachers)
        if (t.id != null) (t.id!, t.name),
    ];
    final v = await showAppActionSheet<int>(
      context,
      title: l10n.peopleTeacher,
      message: options.isEmpty ? l10n.rdPeopleTeacherNone(ref.read(rdGroupKindProvider)) : null,
      actions: [
        AppActionSheetAction<int>(value: none, label: l10n.peopleNoTeacher, selected: !_p.hasTeacher),
        for (final o in options)
          AppActionSheetAction<int>(value: o.$1, label: o.$2, selected: _p.hasTeacher && _p.teacher == o.$1),
        if (canAdd)
          AppActionSheetAction<int>(
            value: addNew,
            label: l10n.rdPeopleTeacherAdd,
            icon: Icons.add,
            color: context.rd.primary,
          ),
      ],
    );
    if (v == null || !mounted) return;
    // "Kein Lehrer" keeps the stored teacher (teacher pages count students
    // via player.teacher, like the old switch).
    if (v == none) {
      widget.onColumns({'hasTeacher': false});
      return;
    }
    if (v != addNew) {
      widget.onColumns({'teacher': v, 'hasTeacher': true});
      return;
    }
    final instrument = _p.instrument;
    final created = await showRdAddTeacherSheet(
      context,
      ref,
      initialInstruments: [if (instrument != null) instrument],
    );
    if (created?.id != null && mounted) widget.onColumns({'teacher': created!.id, 'hasTeacher': true});
  }

  String _date(String? iso) {
    final d = DateTime.tryParse(iso ?? '')?.toLocal();
    return d == null ? context.l10n.redesignPersonFormNotSet : DateFormat.yMMMd(currentIntlLocale()).format(d);
  }

  Widget _switchRow(String title, bool value, ValueChanged<bool> onChanged, {Key? key}) => RdListRow(
    key: key,
    title: title,
    showChevron: false,
    trailing: Switch.adaptive(value: value, activeTrackColor: context.rd.primary, onChanged: onChanged),
    onTap: () => onChanged(!value),
  );

  Widget _textRow(String label, String column, String? value, {TextInputType? keyboard, int maxLines = 1}) {
    final p = context.rd;
    return RdFieldRow(
      label: label,
      child: TextField(
        key: Key('rd-person-field-$column'),
        controller: _text(column, value),
        keyboardType: keyboard,
        minLines: 1,
        maxLines: maxLines,
        textCapitalization: TextCapitalization.sentences,
        style: TextStyle(fontSize: 17, color: p.text),
        decoration: rdInputDecoration(p, ''),
        onChanged: (v) => widget.onColumns({column: _textOrNull(v)}, typing: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.rd;
    final tenant = ref.watch(currentTenantProvider);
    final isGeneral = tenant?.type == 'general';
    final isChoir = tenant?.type == 'choir';
    final isVoS = tenant?.shortName == 'VoS';
    final isMain = widget.isMainGroup;
    final notSet = l10n.redesignPersonFormNotSet;

    // Dates
    final birthday = RdListRow(
      key: const Key('rd-person-birthday'),
      title: l10n.peopleBirthday,
      titleColor: widget.birthdayHighlight ? p.late : null,
      value: _date(_p.birthday),
      onTap: () => _pickDate('birthday', _p.birthday, birthday: true),
    );
    final playsSince = !isGeneral && !isChoir && !isMain
        ? RdListRow(
            title: l10n.personPlaysSince,
            value: _date(_p.playsSince),
            onTap: () => _pickDate('playsSince', _p.playsSince),
          )
        : null;
    final joined = RdListRow(
      title: l10n.personJoinedOn,
      value: _date(_p.joined),
      onTap: () => _pickDate('joined', _p.joined),
    );
    final dates = <Widget?>[birthday, playsSince, joined].nonNulls.toList();

    // Aushilfe ("dabei bis"): stored in additional_fields.
    final helperDayValue = helperUntilOf(widget.additionalValues);
    final helper = <Widget>[
      RdListRow(
        key: const Key('rd-person-helper'),
        title: l10n.rdHelperTitle,
        subtitle: l10n.rdHelperSwitchHint,
        showChevron: false,
        trailing: Switch.adaptive(
          value: helperDayValue != null,
          activeTrackColor: p.primary,
          onChanged: _toggleHelper,
        ),
        onTap: () => _toggleHelper(helperDayValue == null),
      ),
      if (helperDayValue != null)
        RdListRow(
          key: const Key('rd-person-helper-until'),
          title: l10n.rdHelperLastDay,
          value: _date(helperDayValue),
          onTap: _pickHelperDay,
        ),
    ];

    // Rolle in der Gruppe
    final supportsTeachers = (tenant?.maintainTeachers ?? false) || tenant?.type == 'orchestra';
    final loadedTeachers =
        supportsTeachers ? (rdLoadedValue(ref.watch(teachersProvider)) ?? const <Teacher>[]) : const <Teacher>[];
    final allTeachers = [
      for (final t in loadedTeachers)
        if (tenant?.id == null || t.tenantId == null || t.tenantId == tenant!.id) t,
    ];
    final teachers = allTeachers
        .where((t) => _p.instrument == null || t.instruments.contains(_p.instrument))
        .toList();
    // Typed on purpose: an untyped `const []` made the list dynamic, so the
    // `fullName` extension getter failed at runtime and the tap did nothing.
    // Shown as soon as the group has Eltern (there is no switch for it), and
    // while the person still points to one (so the link can be cleared).
    final List<ParentModel> parents = rdLoadedValue(ref.watch(parentsProvider)) ?? const [];
    final parentRow = (parents.isNotEmpty || _p.parentId != null) && !isMain
        ? RdListRow(
          title: l10n.personParents,
          value: parents.where((x) => x.id == _p.parentId).firstOrNull?.fullName ?? l10n.personNotSet,
          onTap: () async {
            final v = await _choose<int>(l10n.personParents, [
              (-1, l10n.personNotSet),
              for (final x in parents)
                if (x.id != null) (x.id!, x.fullName),
            ]);
            if (v != null) widget.onColumns({'parent_id': v == -1 ? null : v});
          },
        )
        : null;
    // One row: "Kein Lehrer" or the teacher (the old switch "Spielt beim
    // Lehrer" is the first choice of the picker). Automatically active as soon
    // as an orchestra has at least one teacher (or legacy maintainTeachers).
    final showTeacherField =
        !isMain && ((tenant?.maintainTeachers ?? false) || (tenant?.type == 'orchestra' && allTeachers.isNotEmpty));
    final teacherRow = showTeacherField
        ? RdListRow(
            key: const Key('rd-person-teacher'),
            title: l10n.peopleTeacher,
            value: _p.hasTeacher
                ? allTeachers.where((t) => t.id == _p.teacher).firstOrNull?.name ?? l10n.peopleNoTeacher
                : l10n.peopleNoTeacher,
            onTap: () => _pickTeacher(teachers),
          )
        : null;
    final leaderRow = !isGeneral && !isMain
        ? _switchRow(
            l10n.peopleVoiceLeader,
            _p.isLeader,
            (v) => widget.onColumns({'isLeader': v}),
            key: const Key('rd-person-leader'),
          )
        : null;
    final rangeRow = isChoir ? _textRow(l10n.personVocalRange, 'range', _p.range) : null;
    final instrumentsRow = isChoir && !isMain ? _textRow(l10n.peopleInstruments, 'instruments', _p.instruments) : null;
    final otherExercise = _textRow(l10n.peopleOtherDuties, 'otherExercise', _p.otherExercise);
    final membership =
        <Widget?>[parentRow, teacherRow, leaderRow, rangeRow, instrumentsRow, otherExercise].nonNulls.toList();

    // VoS
    final orchestras = _p.otherOrchestras ?? const <String>[];
    final vos = <Widget>[
      _switchRow(l10n.peopleCandidate, _p.examinee, (v) => widget.onColumns({'examinee': v})),
      _textRow(l10n.peopleTestResult, 'testResult', _p.testResult),
    ];

    // Schichten
    final shifts = ref.watch(shiftsProvider).valueOrNull ?? const [];
    final shift = shifts.where((s) => s.id == _p.shiftId).firstOrNull;
    final shiftRows = <Widget>[
      RdListRow(
        title: l10n.personShiftPlan,
        value: shift?.name ?? l10n.personNoShift,
        onTap: () async {
          final v = await _choose<String>(l10n.personShiftPlan, [
            ('', l10n.personNoShift),
            for (final s in shifts)
              if (s.id != null) (s.id!, s.name),
          ]);
          if (v == null) return;
          final plan = shifts.where((s) => s.id == v).firstOrNull;
          // Ionic onShiftChange: named shifts start with the first one,
          // otherwise the start date is today.
          widget.onColumns({
            'shift_id': plan?.id,
            'shift_name': plan != null && plan.hasNamedShifts ? plan.shifts.first.name : null,
            'shift_start': plan != null && !plan.hasNamedShifts ? DateTime.now().toUtc().toIso8601String() : null,
          });
        },
      ),
      if (shift != null && shift.hasNamedShifts)
        RdListRow(
          title: l10n.personShift,
          value: _p.shiftName ?? notSet,
          onTap: () async {
            final v = await _choose<String>(l10n.personShift, [
              for (final name in shift.shifts.map((x) => x.name).toSet()) (name, name),
            ]);
            if (v != null) widget.onColumns({'shift_name': v});
          },
        ),
      if (shift != null && !shift.hasNamedShifts)
        RdListRow(
          title: l10n.personStartDate,
          value: _date(_p.shiftStart),
          onTap: () => _pickDate('shift_start', _p.shiftStart, lastDate: DateTime(2100)),
        ),
    ];

    final extraFields = personExtraFields(ref, tenant);
    final orgFieldIds = {
      for (final f in ref.watch(personExtraFieldsProvider).valueOrNull ?? const [])
        if (f.isOrganisationField) f.id,
    };

    final helperHint = helperDayValue == null
        ? null
        : Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(l10n.rdHelperFormHint, style: RdType.meta(p, size: 13)),
          );
    final vosPart = isVoS && !isMain
        ? <Widget>[
            const SizedBox(height: 20),
            RdGroupLabel(l10n.personOtherOrchestras),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final o in otherOrchestraOptions)
                  RdChoiceChip(
                    label: o,
                    selected: orchestras.contains(o),
                    onTap: () {
                      final next = orchestras.contains(o)
                          ? orchestras.where((x) => x != o).toList()
                          : otherOrchestraOptions.where((x) => x == o || orchestras.contains(x)).toList();
                      widget.onColumns({'otherOrchestras': next.isEmpty ? null : next});
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            RdGroupedList(children: vos),
          ]
        : const <Widget>[];
    final shiftPart = shifts.isNotEmpty
        ? <Widget>[const SizedBox(height: 12), RdGroupedList(children: shiftRows)]
        : const <Widget>[];
    final extraPart = extraFields.isNotEmpty
        ? <Widget>[
            RdGroupLabel(l10n.peopleExtraFields),
            RdGroupedList(
              children: [
                for (final f in extraFields) _extraRow(f, isOrgField: orgFieldIds.contains(f.id)),
              ],
            ),
          ]
        : const <Widget>[];

    switch (widget.part) {
      case RdPersonFieldsPart.group:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RdGroupedList(
              children: <Widget?>[
                ...widget.leading,
                leaderRow,
                joined,
                playsSince,
                teacherRow,
                parentRow,
                rangeRow,
                instrumentsRow,
                ...helper,
              ].nonNulls.toList(),
            ),
            if (helperHint != null) helperHint,
            ...vosPart,
            ...shiftPart,
          ],
        );
      case RdPersonFieldsPart.personal:
        return RdGroupedList(children: [birthday, otherExercise]);
      case RdPersonFieldsPart.extra:
        if (extraPart.isEmpty) return const SizedBox.shrink();
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [const SizedBox(height: 20), ...extraPart]);
      case RdPersonFieldsPart.all:
        break;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RdGroupedList(children: dates),
        const SizedBox(height: 12),
        RdGroupedList(children: helper),
        if (helperHint != null) helperHint,
        const SizedBox(height: 12),
        RdGroupedList(children: membership),
        ...vosPart,
        ...shiftPart,
        if (extraPart.isNotEmpty) ...[const SizedBox(height: 20), ...extraPart],
      ],
    );
  }

  Widget _extraRow(ExtraField field, {bool isOrgField = false}) {
    final l10n = context.l10n;
    final value = widget.additionalValues[field.id];
    final orgHint = isOrgField ? l10n.rdOrgFieldSharedHint : null;
    Widget wrapOrgField(Widget child) {
      if (!isOrgField) return child;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          child,
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
            child: Row(
              children: [
                RdOrgPill(l10n.rdOrgBadge, compact: true),
                const SizedBox(width: 8),
                Expanded(child: Text(l10n.rdOrgFieldSharedHint, style: RdType.meta(context.rd, size: 12))),
              ],
            ),
          ),
        ],
      );
    }

    switch (field.type) {
      case 'boolean':
        return isOrgField
            ? RdListRow(
              title: field.name,
              subtitle: orgHint,
              leading: RdOrgPill(l10n.rdOrgBadge, compact: true),
              showChevron: false,
              trailing: Switch.adaptive(
                value: value == true,
                activeTrackColor: context.rd.primary,
                onChanged: (v) => widget.onExtra(field.id, v),
              ),
              onTap: () => widget.onExtra(field.id, value != true),
            )
            : _switchRow(field.name, value == true, (v) => widget.onExtra(field.id, v));
      case 'date':
        return RdListRow(
          title: field.name,
          subtitle: orgHint,
          leading: isOrgField ? RdOrgPill(l10n.rdOrgBadge, compact: true) : null,
          value: _date(value?.toString()),
          onTap: () async {
            final picked = await showAppDatePicker(
              context: context,
              initialDate: DateTime.tryParse(value?.toString() ?? '') ?? DateTime.now(),
              firstDate: DateTime(1900),
              lastDate: DateTime.now(),
            );
            if (picked != null) widget.onExtra(field.id, personUtcMidnightIso(picked));
          },
        );
      case 'select':
        final options = field.options ?? const <String>[];
        return RdListRow(
          title: field.name,
          subtitle: orgHint,
          leading: isOrgField ? RdOrgPill(l10n.rdOrgBadge, compact: true) : null,
          value: value?.toString().isNotEmpty == true ? value.toString() : l10n.redesignPersonFormNotSet,
          onTap:
              options.isEmpty
                  ? null
                  : () async {
                    final v = await _choose<String>(field.name, [for (final o in options) (o, o)]);
                    if (v != null) widget.onExtra(field.id, v);
                  },
        );
      case 'bfecg_church':
        final churches = ref.watch(churchesProvider).valueOrNull ?? const [];
        return RdListRow(
          title: field.name,
          subtitle: orgHint,
          leading: isOrgField ? RdOrgPill(l10n.rdOrgBadge, compact: true) : null,
          value: churchLabel(value, churches),
          onTap: () async {
            final selected = await showChurchPickerSheet(
              context,
              title: field.name,
              churches: churches,
              selectedId: value?.toString(),
            );
            if (selected != null) widget.onExtra(field.id, selected);
          },
        );
      case 'number':
        return wrapOrgField(
          RdFieldRow(
            label: field.name,
            child: TextField(
              key: Key('rd-person-extra-${field.id}'),
              controller: _text('extra.${field.id}', value?.toString()),
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              style: TextStyle(fontSize: 17, color: context.rd.text),
              decoration: rdInputDecoration(context.rd, ''),
              onChanged: (v) => widget.onExtra(field.id, parseExtraFieldNumber(v), typing: true),
            ),
          ),
        );
      case 'text':
      case 'textarea':
        return wrapOrgField(
          RdFieldRow(
            label: field.name,
            child: TextField(
              key: Key('rd-person-extra-${field.id}'),
              controller: _text('extra.${field.id}', value?.toString()),
              minLines: 1,
              maxLines: field.type == 'textarea' ? 6 : 1,
              textCapitalization: TextCapitalization.sentences,
              style: TextStyle(fontSize: 17, color: context.rd.text),
              decoration: rdInputDecoration(context.rd, ''),
              onChanged: (v) => widget.onExtra(field.id, v, typing: true),
            ),
          ),
        );
      default:
        return const SizedBox.shrink();
    }
  }
}
