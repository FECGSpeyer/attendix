part of 'members_page.dart';

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.section, this.selectedCount, this.onSelectAll});

  final RdMemberSection section;

  /// Number of selected members in this section while selecting (`null` otherwise).
  final int? selectedCount;

  /// "Auswählen": selects the whole section (or none when all are).
  final VoidCallback? onSelectAll;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    if (selectedCount != null && onSelectAll != null) {
      final total = section.people.length;
      final allSelected = total > 0 && selectedCount == total;
      final someSelected = selectedCount! > 0 && !allSelected;
      final titleText = section.title.isEmpty
          ? l10n.redesignBulkSelectAll.toUpperCase()
          : l10n.redesignMembersSection(section.title, total).toUpperCase();
      final semanticsLabel = allSelected
          ? l10n.redesignBulkClear
          : (section.title.isEmpty ? l10n.redesignBulkSelectAll : l10n.redesignBulkSelectGroup(section.title));
      return Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 28),
          child: Semantics(
            button: true,
            checked: allSelected,
            label: semanticsLabel,
            child: InkWell(
              key: Key('rd-members-section-check-${section.title}'),
              borderRadius: BorderRadius.circular(8),
              onTap: onSelectAll,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 10, 4),
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: allSelected
                            ? p.primary
                            : (someSelected ? p.soft : p.surface),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: (allSelected || someSelected) ? p.primary : p.offBorder,
                          width: someSelected ? 1.6 : 1.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: allSelected
                          ? Icon(Icons.check, size: 14, color: p.onPrimary)
                          : (someSelected ? Icon(Icons.remove, size: 14, color: p.primary) : null),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          titleText,
                          style: RdType.eyebrow(p.text2),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    if (selectedCount! > 0) ...[
                      const SizedBox(width: 8),
                      Text(
                        '$selectedCount/$total',
                        style: RdType.meta(p, size: 13).copyWith(
                          color: p.primary,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 28),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  section.title.isEmpty
                      ? ''
                      : l10n.redesignMembersSection(section.title, section.people.length).toUpperCase(),
                  style: RdType.eyebrow(p.text2),
                ),
              ),
            ),
            if (section.average != null)
              Text(l10n.redesignMembersAverage(section.average!), style: RdType.meta(p, size: 13)),
          ],
        ),
      ),
    );
  }
}

/// Date of the latest past Termin whose type counts for the attendance
/// rate; null while the list loads or nothing counted yet.
final _lastCountedTerminProvider = Provider.autoDispose<DateTime?>((ref) {
  final attendances = ref.watch(realtimeAttendanceListProvider).valueOrNull;
  final types = ref.watch(attendanceTypesProvider).valueOrNull;
  if (attendances == null || types == null) return null;
  final counted = {
    for (final t in types)
      if (t.includeInAverage && t.id != null) t.id!,
  };
  final now = DateTime.now();
  DateTime? last;
  for (final a in attendances) {
    if (a.typeId == null || !counted.contains(a.typeId)) continue;
    final date = DateTime.tryParse(a.date)?.toLocal();
    if (date == null || !date.isBefore(now)) continue;
    if (last == null || date.isAfter(last)) last = date;
  }
  return last;
});

/// Color of an attendance percentage (≥ 75 present, ≥ 50 late, else absent).
Color rdPercentColor(RdPalette p, int percent) =>
    percent >= 75 ? p.present : (percent >= 50 ? p.late : p.absent);

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    super.key,
    required this.person,
    required this.showGroup,
    required this.percent,
    required this.absence,
    required this.onTap,
    this.onLongPress,
    this.lastCounted,
    this.seasonRate = false,
    this.selected = false,
    this.checked,
    this.readOnly = false,
    this.einteilung,
    this.sortHint,
    this.reason,
    this.fieldTexts = const [],
    this.options = const {},
    this.teacherText,
  });

  /// Other details chosen under "In der Liste anzeigen" (Geburtsdatum,
  /// Notizen, Passbild, Problemfall …).
  final Set<RdMembersShowOption> options;

  /// "Lehrer: …" / "Kein Lehrer" while Lehrer is shown (null: not shown).
  final String? teacherText;

  /// Extra fields chosen under "In der Liste anzeigen": pills below the
  /// name, or own lines for fields shown "Unter dem Namen". Never in the
  /// name's line, so long names keep their room.
  final List<RdMemberFieldText> fieldTexts;

  /// Why the person is a Problemfall ("4-mal unentschuldigt gefehlt").
  final String? reason;

  /// Date of the chosen sort order (birthday, joined).
  final String? sortHint;

  /// Spieler/Helfer view: no birthdays, absences, pauses or mail addresses.
  final bool readOnly;

  /// "Nord" / "Süd" while all are shown (read-only view).
  final String? einteilung;

  final Person person;
  final bool showGroup;
  final int? percent;

  /// For "neu" instead of 0 % (see [rdShownRate]).
  final DateTime? lastCounted;
  final bool seasonRate;
  final PlayerAbsence? absence;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Open on the right of the split view.
  final bool selected;

  /// "Auswählen": whether the person is in the selection (null: not
  /// selecting). Shows a selection circle instead of the initials.
  final bool? checked;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final l10n = context.l10n;
    final locale = currentIntlLocale();
    final short = DateFormat.Md(locale);
    final name = '${person.firstName} ${person.lastName}'.trim();

    final hints = <String>[
      if (showGroup && (person.groupName ?? '').isNotEmpty) person.groupName!,
      if (einteilung != null) einteilung!,
      if (sortHint != null) sortHint!,
    ];
    // A placeholder birthday (correctBirthday false, e.g. "today" of a new
    // person) is no birthday.
    final birthdayIn = readOnly || !person.correctBirthday ? null : rdDaysToBirthday(person.birthday);
    if (birthdayIn != null && birthdayIn <= 7) {
      hints.add(switch (birthdayIn) {
        0 => l10n.redesignMembersBirthdayToday,
        1 => l10n.redesignMembersBirthdayTomorrow,
        _ => l10n.redesignMembersBirthdayIn(birthdayIn),
      });
    }
    if (readOnly) {
      // Names only, like the old list.
    } else if (person.paused) {
      final until = DateTime.tryParse(person.pausedUntil ?? '');
      if (until != null) hints.add(l10n.redesignMembersPausedUntil(short.format(until)));
    } else if (absence != null) {
      final from = DateTime.tryParse(absence!.fromDate);
      final until = DateTime.tryParse(absence!.untilDate);
      final today = DateTime.now();
      final running = from != null && !from.isAfter(DateTime(today.year, today.month, today.day));
      if (running && until != null) {
        hints.add(l10n.redesignMembersAbsentUntil(short.format(until)));
      } else if (from != null) {
        hints.add(l10n.redesignMembersAbsentFrom(short.format(from)));
      }
    }
    final parentReg = person.pending ? parentRegistrationOf(person) : null;
    final handover = handoverRequestOf(person);
    if (!readOnly && handover != null) {
      // Another group of the organisation asks to hand the person over.
      hints.add(l10n.peopleFlutterHandoverRequestFrom(handover.fromTenantName));
    } else if (!readOnly && parentReg != null) {
      // Registered by an Elternteil via the link ("Mein Kind").
      hints.add(l10n.parentRegisterChildOf(parentReg.fullName));
    } else if (!readOnly && person.pending && (person.email ?? '').isNotEmpty) {
      hints.add(person.email!);
    }
    final helperLastDay = readOnly ? null : helperUntil(person);
    if (helperLastDay != null) hints.add(l10n.rdHelperUntil(short.format(DateTime.parse(helperLastDay))));

    final rate = rdShownRate(person, percent, lastCounted: lastCounted, seasonRate: seasonRate);
    final pct = rate.percent;
    final low = pct != null && pct < 50;
    final color = pct == null ? p.text2 : rdPercentColor(p, pct);

    // "In der Liste anzeigen": details in one line, notes below, flags
    // as pills next to the extra field chips.
    String? nonEmpty(String? v) => (v ?? '').trim().isEmpty ? null : v!.trim();
    final birthDate = options.contains(RdMembersShowOption.birthday) && person.correctBirthday
        ? DateTime.tryParse(person.birthday ?? '')?.toLocal()
        : null;
    final details = <String>[
      if (birthDate != null)
        l10n.peopleAgeShort(DateFormat(dateFmt()).format(birthDate), ageInYears(person.birthday!)),
      if (options.contains(RdMembersShowOption.instruments) && nonEmpty(person.instruments) != null)
        nonEmpty(person.instruments)!,
      if (options.contains(RdMembersShowOption.testResult)) nonEmpty(person.testResult) ?? l10n.peopleNoResult,
      if (options.contains(RdMembersShowOption.otherDuties) && nonEmpty(person.otherExercise) != null)
        nonEmpty(person.otherExercise)!,
      if (teacherText != null) teacherText!,
    ];
    final notes = options.contains(RdMembersShowOption.notes) ? nonEmpty(person.notes) : null;
    final pills = <Widget>[
      if (options.contains(RdMembersShowOption.critical) && person.isCritical)
        RdPill(l10n.peopleProblemCase, tone: RdTone.absent),
      if (options.contains(RdMembersShowOption.newPerson) && isNewPerson(person))
        RdPill(l10n.peopleNew, tone: RdTone.primary),
      if (options.contains(RdMembersShowOption.examinee) && person.examinee) RdPill(l10n.peopleCandidate),
      for (final f in fieldTexts.where((f) => !f.underneath)) RdPill(f.text),
    ];
    final photo = options.contains(RdMembersShowOption.photo) ? nonEmpty(person.img) : null;

    final isChecked = checked;
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 20;
    return Semantics(
      button: onTap != null && isChecked == null,
      selected: selected,
      checked: isChecked,
      child: Material(
        color: selected || isChecked == true ? p.soft : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final tight = largeText || constraints.maxWidth < 300;
                  final nameText = Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.text),
                  );
                  return Row(
                    children: [
                      if (isChecked != null)
                        SizedBox.square(
                          dimension: 40,
                          child: Icon(
                            isChecked ? Icons.check_circle : Icons.radio_button_unchecked,
                            color: isChecked ? p.primary : p.text2,
                          ),
                        )
                      else if (photo != null)
                        ExcludeSemantics(
                          child: RdPersonAvatar(name: name, imageUrl: photo, onTap: null, size: 40),
                        )
                      else
                        RdInitials(rdInitialsOf(name.isEmpty ? '?' : name)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (tight)
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  nameText,
                                  if (person.isLeader)
                                    const FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: AlignmentDirectional.centerStart,
                                      child: RdLeaderTag(short: true),
                                    ),
                                ],
                              )
                            else
                              Row(
                                children: [
                                  Flexible(child: nameText),
                                  if (person.isLeader) ...[
                                    const SizedBox(width: 6),
                                    const RdLeaderTag(short: true),
                                  ],
                                ],
                              ),
                            if (hints.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  hints.join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: RdType.meta(p, size: 13),
                                ),
                              ),
                            if (details.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  details.join(' · '),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: RdType.meta(p, size: 13),
                                ),
                              ),
                            if (notes != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  notes,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: RdType.meta(p, size: 13),
                                ),
                              ),
                            for (final f in fieldTexts.where((f) => f.underneath))
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  f.text,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: RdType.meta(p, size: 13),
                                ),
                              ),
                            if (pills.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Wrap(spacing: 6, runSpacing: 4, children: pills),
                              ),
                            if (reason != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  reason!,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 13, color: p.absent),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (rate.isNew) ...[
                        const SizedBox(width: 8),
                        Text(l10n.redesignMembersNew, style: TextStyle(fontSize: 15, color: p.text2)),
                      ],
                      if (pct != null) ...[
                        const SizedBox(width: 8),
                        if (low) ...[
                          Icon(Icons.warning_amber_rounded, size: 16, color: color, semanticLabel: l10n.redesignMembersLow),
                          const SizedBox(width: 2),
                        ],
                        Text(
                          l10n.redesignMembersPercent(pct),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: color,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                      if (onTap != null) ...[
                        const SizedBox(width: 4),
                        if (isChecked == null)
                          Icon(Icons.chevron_right, size: 20, color: p.text2)
                        else
                          const SizedBox.square(dimension: 20),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
