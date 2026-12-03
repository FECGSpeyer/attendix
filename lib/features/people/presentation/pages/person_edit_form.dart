part of 'person_edit_page.dart';

extension _RdPersonEditForm on _RdPersonEditPageState {
  Widget _form(BuildContext context, Person person) {
    final p = context.rd;
    final l10n = context.l10n;
    final role = ref.watch(currentRoleProvider);
    final isAdmin = role.isAdmin || role.isResponsible;
    final main = ref.watch(mainGroupProvider).valueOrNull;
    final isMainGroup = main?.id != null && main!.id == person.instrument;
    final textStyle = TextStyle(fontSize: 17, color: p.text);
    final userId = ref.watch(currentAuthUserIdProvider);
    final isSelf = person.appId != null && person.appId == userId;
    final hasEmail = (person.email ?? '').trim().isNotEmpty;

    Widget hint(String text, {Color? color}) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Text(text, style: RdType.meta(p, size: 13).copyWith(color: color)),
        );
    Widget field(String label, TextEditingController c, FocusNode f, Key key,
            {TextInputType? keyboard, bool readOnly = false, int maxLines = 1, TextCapitalization caps = TextCapitalization.none}) =>
        RdFieldRow(
          label: label,
          child: TextField(
            key: key,
            controller: c,
            focusNode: f,
            readOnly: readOnly,
            keyboardType: keyboard,
            minLines: 1,
            maxLines: maxLines,
            textCapitalization: caps,
            style: readOnly ? textStyle.copyWith(color: p.text2) : textStyle,
            decoration: rdInputDecoration(p, ''),
            onChanged: (_) => _update(() {}),
          ),
        );
    Widget row(String title, VoidCallback? onTap, {IconData? icon, Color? color, String? value, String? subtitle, Key? key}) =>
        RdListRow(
          key: key,
          title: title,
          subtitle: subtitle,
          value: value,
          titleColor: color,
          leading: icon == null ? null : Icon(icon, color: color ?? p.softText),
          showChevron: color == null,
          onTap: onTap,
        );

    final namesEmpty = _first.text.trim().isEmpty || _last.text.trim().isEmpty;
    Widget fields(RdPersonFieldsPart part, {List<Widget> leading = const []}) => RdPersonMoreFields(
          key: ValueKey('rd-person-fields-${part.name}'),
          person: person,
          isMainGroup: isMainGroup,
          additionalValues: _additional,
          birthdayHighlight: !person.correctBirthday,
          onColumns: _onColumns,
          onExtra: _onExtra,
          part: part,
          leading: leading,
        );

    // Only the person's data. What is done with the person (Problemfall,
    // Abwesenheiten, Pausieren, Übertragen, Austritt) lives on the person
    // page; "Person löschen" stays at the bottom, like "Termin löschen".
    return RdFormBody(
      children: [
        RdCard(
          padding: EdgeInsets.zero,
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: RdPersonAvatar(name: _name(person), imageUrl: person.img, onTap: () => _onAvatarTap(person)),
              ),
              Expanded(
                child: Column(
                  children: [
                    field(l10n.peopleFirstName, _first, _firstFocus, const Key('rd-person-first'), caps: TextCapitalization.words),
                    Divider(height: 1, thickness: 1, color: p.line),
                    field(l10n.peopleLastName, _last, _lastFocus, const Key('rd-person-last'), caps: TextCapitalization.words),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (namesEmpty) hint(l10n.personEnterNames, color: p.absent),
        const SizedBox(height: 20),
        RdGroupLabel(l10n.rdPersonEditInGroup),
        fields(
          RdPersonFieldsPart.group,
          leading: [
            RdPersonGroupRow(
              selected: person.instrument,
              onSelected: _setGroup,
              onManage: _canEdit ? () => context.push(RedesignRoutes.groups) : null,
            ),
          ],
        ),
        const SizedBox(height: 20),
        RdGroupLabel(l10n.redesignPersonFormContact),
        RdGroupedList(
          children: [
            field(l10n.peopleEmail, _email, _emailFocus, const Key('rd-person-email'),
                keyboard: TextInputType.emailAddress, readOnly: person.appId != null),
            field(l10n.peoplePhone, _phone, _phoneFocus, const Key('rd-person-phone'), keyboard: TextInputType.phone),
          ],
        ),
        if (_emailInvalid) hint(l10n.personInvalidEmail, color: p.absent),
        if (person.appId == null) hint(l10n.redesignPersonFormEmailHint),
        const SizedBox(height: 20),
        RdGroupLabel(l10n.rdPersonEditPersonal),
        fields(RdPersonFieldsPart.personal),
        // Ionic: "Notizen" for Admins and Verantwortliche.
        if (isAdmin) ...[
          const SizedBox(height: 20),
          RdGroupLabel(l10n.rdPersonEditNotesLabel),
          RdGroupedList(children: [
            field(l10n.peopleNotes, _notes, _notesFocus, const Key('rd-person-notes'),
                maxLines: 6, caps: TextCapitalization.sentences),
          ]),
        ],
        fields(RdPersonFieldsPart.extra),

        // Account: one row; role, help and unlinking in its sheet.
        const SizedBox(height: 20),
        RdGroupLabel(l10n.personAccount),
        RdGroupedList(children: [
          if (person.appId != null)
            RdListRow(
              key: const Key('rd-person-account'),
              title: _loadingRole ? '…' : rdRoleLabel(_userRole ?? Role.player, isLeader: person.isLeader),
              subtitle: hasEmail ? person.email!.trim() : null,
              value: l10n.personFlutterLinked,
              onTap: () => _openAccount(person, isMainGroup: isMainGroup),
            )
          else ...[
            if (hasEmail) row(l10n.personFlutterCreateAccount, () => _createAccount(person), icon: Icons.person_add_alt_outlined),
            if (hasEmail)
              row(l10n.redesignPersonFormSearchOtherGroup, () => _searchOtherInstance(person), icon: Icons.person_search),
            row(l10n.personHelp, () => _showAccountHelp(person), icon: Icons.help_outline),
          ],
        ]),
        if (person.appId == null && !hasEmail) hint(l10n.personFlutterEmailRequiredForAccount),

        if (!isSelf) ...[
          const SizedBox(height: 32),
          RdGroupedList(children: [
            row(l10n.rdPersonDelete, () => _delete(person),
                icon: Icons.delete_outline, color: p.absent, key: const Key('rd-person-delete')),
          ]),
        ],
      ],
    );
  }

}
