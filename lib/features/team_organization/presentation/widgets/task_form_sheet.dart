import 'package:flutter/material.dart';
import 'package:attendix/core/theme/app_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/providers/player_providers.dart';
import '../../../../core/providers/team_org_providers.dart';
import '../../../../core/utils/toast_helper.dart';
import '../../../../data/models/person/person.dart';
import '../../../../data/models/team_org/team_org.dart';
import '../../../../shared/widgets/layout/ion_items.dart';
import '../../../../l10n/l10n.dart';
import '../../team_org_utils.dart';
import '../../../../shared/widgets/adaptive/adaptive.dart';

/// Opens "Neue Aufgabe" / "Aufgabe bearbeiten" as a sheet (leadership only).
/// Resolves with the created/updated task, or null when closed without saving.
Future<TeamTask?> showTaskFormSheet(
  BuildContext context, {
  TeamTask? task,
  int? attendanceId,
  String? protocolId,
  String? agendaItemId,
  String? presetTitle,
  int? presetPersonId,
  String? contextLabel,
}) {
  return showModalBottomSheet<TeamTask>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    builder: (_) => TaskFormSheet(
      task: task,
      attendanceId: attendanceId,
      protocolId: protocolId,
      agendaItemId: agendaItemId,
      presetTitle: presetTitle,
      presetPersonId: presetPersonId,
      contextLabel: contextLabel,
    ),
  );
}

class TaskFormSheet extends ConsumerStatefulWidget {
  const TaskFormSheet({
    super.key,
    this.task,
    this.attendanceId,
    this.protocolId,
    this.agendaItemId,
    this.presetTitle,
    this.presetPersonId,
    this.contextLabel,
  });

  final TeamTask? task;
  final int? attendanceId;
  final String? protocolId;
  final String? agendaItemId;
  final String? presetTitle;
  final int? presetPersonId;
  final String? contextLabel;

  @override
  ConsumerState<TaskFormSheet> createState() => _TaskFormSheetState();
}

class _TaskFormSheetState extends ConsumerState<TaskFormSheet> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  List<int> _personIds = const <int>[];
  String? _dueDate;
  String _priority = 'medium';
  bool _saving = false;

  bool get _isEdit => widget.task?.id != null;

  @override
  void initState() {
    super.initState();
    final t = widget.task;
    _title = TextEditingController(text: t?.title ?? widget.presetTitle ?? '');
    _description = TextEditingController(text: t?.description ?? '');
    _personIds = t != null
        ? [...t.assignedPersonIds]
        : [if (widget.presetPersonId != null) widget.presetPersonId!];
    _dueDate = t?.dueDate;
    _priority = t?.priority ?? 'medium';
    _title.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  /// Persons newly assigned by this save (they get the "Neue Aufgabe" notice).
  List<int> get _newlyAssigned => newlyAssignedPersonIds(widget.task?.assignedPersonIds ?? const <int>[], _personIds);

  List<Person> _persons() {
    final players = ref.watch(playersProvider).valueOrNull ?? const <Person>[];
    final list = players.where((p) => (p.left == null || p.left!.isEmpty) && !p.pending).toList()
      ..sort((a, b) => a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()));
    return list;
  }

  /// Name of one assigned person: from the person list, otherwise from the
  /// names loaded with the task (e.g. a person who left in the meantime).
  String _nameOf(int id, List<Person> persons) {
    for (final p in persons) {
      if (p.id == id) return p.fullName;
    }
    for (final p in widget.task?.assignedPersons ?? const <PersonRef>[]) {
      if (p.id == id) return p.fullName;
    }
    return '';
  }

  String _initialsFor(int id, List<Person> persons) {
    for (final p in persons) {
      if (p.id == id) return p.initials;
    }
    for (final p in widget.task?.assignedPersons ?? const <PersonRef>[]) {
      if (p.id == id) return p.initials;
    }
    return '';
  }

  /// "Anna Muster" for one person, "Anna Muster, Ben Beispiel" for several.
  String _personsLabel(List<Person> persons) =>
      _personIds.map((id) => _nameOf(id, persons)).where((n) => n.isNotEmpty).join(', ');

  Future<void> _pickPersons(List<Person> persons) async {
    final result = await showModalBottomSheet<List<int>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => _PersonPicker(persons: persons, selectedIds: _personIds),
    );
    if (result != null) setState(() => _personIds = result);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initial = DateTime.tryParse(_dueDate ?? '') ?? now;
    final picked = await showAppDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 5),
      locale: Locale(currentLanguage()),
    );
    if (picked != null) setState(() => _dueDate = localToday(picked));
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      ToastHelper.showWarning(context, context.l10n.tasksEnterTitle);
      return;
    }
    if (_saving) return;
    setState(() => _saving = true);
    final description = _description.text.trim();
    final newlyAssigned = _newlyAssigned;
    final notifier = ref.read(teamTaskNotifierProvider.notifier);
    try {
      TeamTask saved;
      if (_isEdit) {
        saved = await notifier.update(widget.task!.id!, {
          'title': title,
          'description': description.isEmpty ? null : description,
          'assignee_ids': _personIds,
          'due_date': _dueDate,
          'priority': _priority,
        }, notifyPersonIds: newlyAssigned);
      } else {
        saved = await notifier.create(
          TeamTask(
            title: title,
            description: description.isEmpty ? null : description,
            responsiblePersonId: _personIds.isEmpty ? null : _personIds.first,
            assigneeIds: _personIds,
            dueDate: _dueDate,
            priority: _priority,
            status: 'open',
            attendanceId: widget.attendanceId,
            protocolId: widget.protocolId,
            agendaItemId: widget.agendaItemId,
          ),
          notifyPersonIds: newlyAssigned,
        );
      }
      if (!mounted) return;
      ToastHelper.showSuccess(context, _isEdit ? context.l10n.tasksSaved : context.l10n.tasksCreated);
      Navigator.of(context).pop(saved);
    } catch (_) {
      if (mounted) ToastHelper.showError(context, context.l10n.tasksSaveFailed);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final persons = _persons();
    final personName = _personsLabel(persons);
    final l10n = context.l10n;

    final hasPerson = _personIds.isNotEmpty && personName.isNotEmpty;
    final title = _isEdit ? l10n.tasksFlutterEditTask : l10n.tasksFlutterNewTask;
    final rows = _formRows(context, persons, personName, hasPerson);
    final footer = _footer(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height,
        child: Column(
          children: [
            AppBar(
              toolbarHeight: ionModalToolbarHeight(context),
              automaticallyImplyLeading: false,
              primary: false,
              leading: IconButton(
                icon: Icon(AppIcons.close),
                tooltip: l10n.commonClose,
                onPressed: () => Navigator.of(context).pop(),
              ),
              title: Text(title),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 16),
                children: rows,
              ),
            ),
            footer,
          ],
        ),
      ),
    );
  }

  List<Widget> _formRows(BuildContext context, List<Person> persons, String personName, bool hasPerson) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return [
                  // Ionic `.task-form-context`
                  if (widget.contextLabel != null && widget.contextLabel!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: Row(
                        children: [
                          Icon(AppIcons.link, size: 18, color: AppColors.primaryDark),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(widget.contextLabel!,
                                style: const TextStyle(
                                    fontSize: 13.6, fontWeight: FontWeight.w600, color: AppColors.primaryDark)),
                          ),
                        ],
                      ),
                    ),
                  // Ionic: title + description without labels (placeholders only).
                  IonInsetList(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: TextField(
                          controller: _title,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: ionStackedInputDecoration(label: '', hint: l10n.tasksWhatToDo).copyWith(
                            labelText: null,
                            contentPadding: const EdgeInsets.symmetric(vertical: 14),
                            suffixIcon: _title.text.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: l10n.commonDelete,
                                    icon: Icon(AppIcons.cancel, size: 18, color: AppColors.mediumOf(context)),
                                    onPressed: () => setState(() => _title.clear()),
                                  ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: TextField(
                          controller: _description,
                          minLines: 3,
                          maxLines: 8,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: ionStackedInputDecoration(label: '', hint: l10n.tasksDescriptionOptional)
                              .copyWith(labelText: null, contentPadding: const EdgeInsets.symmetric(vertical: 12)),
                        ),
                      ),
                    ],
                  ),
                  IonInsetList(
                    header: l10n.tasksWhoWhen,
                    children: [
                      ListTile(
                        key: const ValueKey('rd-task-assignees'),
                        title: Text(l10n.tasksResponsible),
                        trailing: ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.6),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (hasPerson && _personIds.length == 1) ...[
                                _Initials(text: _initialsFor(_personIds.first, persons)),
                                const SizedBox(width: 8),
                              ],
                              Flexible(
                                child: Text(
                                  hasPerson ? personName : l10n.tasksNobody,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.end,
                                  style: TextStyle(
                                      color: hasPerson ? theme.colorScheme.onSurface : AppColors.mediumOf(context)),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const IonDetailIcon(),
                            ],
                          ),
                        ),
                        onTap: () => _pickPersons(persons),
                      ),
                      ListTile(
                        key: const ValueKey('rd-task-due'),
                        title: Text(l10n.tasksDueOn),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _dueDate != null ? formatLongDate(_dueDate) : l10n.tasksFlutterNoDate,
                              style: TextStyle(
                                  color: _dueDate != null ? theme.colorScheme.onSurface : AppColors.mediumOf(context)),
                            ),
                            if (_dueDate != null)
                              IconButton(
                                tooltip: l10n.commonDelete,
                                visualDensity: VisualDensity.compact,
                                icon: Icon(AppIcons.cancel, size: 18, color: AppColors.mediumOf(context)),
                                onPressed: () => setState(() => _dueDate = null),
                              )
                            else ...[
                              const SizedBox(width: 4),
                              const IonDetailIcon(),
                            ],
                          ],
                        ),
                        onTap: _pickDate,
                      ),
                      IonSelect<String>(
                        label: l10n.tasksPriority,
                        value: _priority,
                        items: const ['low', 'medium', 'high']
                            .map((p) => DropdownMenuItem(value: p, child: Text(priorityLabels[p]!)))
                            .toList(),
                        onChanged: (v) => setState(() => _priority = v ?? 'medium'),
                      ),
                    ],
                  ),
    ];
  }

  Widget _footer(BuildContext context) {
    final l10n = context.l10n;
    // Ionic `.task-form-footer`: round primary-shade button, 50px.
    return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryDark,
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                    ),
                    onPressed: _saving || _title.text.trim().isEmpty ? null : _save,
                    child: IonButtonLabel(_isEdit ? l10n.commonSave : l10n.teamOrgCreateTask),
                  ),
                ),
              ),
            );
  }
}

/// Multi-select of the assigned persons: tapping a person toggles them,
/// "Fertig" takes over the selection, "Niemand" clears it.
class _PersonPicker extends StatefulWidget {
  const _PersonPicker({required this.persons, required this.selectedIds});
  final List<Person> persons;
  final List<int> selectedIds;

  @override
  State<_PersonPicker> createState() => _PersonPickerState();
}

class _PersonPickerState extends State<_PersonPicker> {
  String _search = '';
  late List<int> _selected = [...widget.selectedIds];

  void _toggle(int id) => setState(() {
        if (_selected.contains(id)) {
          _selected = _selected.where((s) => s != id).toList();
        } else {
          _selected = [..._selected, id];
        }
      });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final q = _search.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.persons
        : widget.persons.where((p) => p.fullName.toLowerCase().contains(q)).toList();
    final list = ListView.separated(
              itemCount: (q.isEmpty ? 1 : 0) + (filtered.isEmpty ? 1 : filtered.length),
              separatorBuilder: (_, __) => const Divider(height: 1, indent: 16),
              itemBuilder: (context, i) {
                if (q.isEmpty) {
                  if (i == 0) {
                    return ListTile(
                      title: Text(l10n.tasksNobody, style: TextStyle(color: AppColors.mediumOf(context))),
                      trailing: _selected.isEmpty ? Icon(AppIcons.check, color: AppColors.primary) : null,
                      onTap: () => Navigator.of(context).pop(const <int>[]),
                    );
                  }
                  i -= 1;
                }
                if (filtered.isEmpty) {
                  return ListTile(title: Text(l10n.tasksNoPersonFound, style: TextStyle(color: AppColors.mediumOf(context))));
                }
                final p = filtered[i];
                final selected = p.id != null && _selected.contains(p.id);
                return ListTile(
                  leading: _Initials(text: p.initials),
                  title: Text(p.fullName),
                  selected: selected,
                  trailing: selected ? Icon(AppIcons.check, color: AppColors.primary) : null,
                  onTap: p.id == null ? null : () => _toggle(p.id!),
                );
              },
            );
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.75,
      child: Column(
        children: [
          AppBar(
            toolbarHeight: ionModalToolbarHeight(context),
            automaticallyImplyLeading: false,
            primary: false,
            title: Text(l10n.tasksResponsible),
            actions: [
              TextButton(
                key: const ValueKey('rd-task-assignees-done'),
                onPressed: () => Navigator.of(context).pop(_selected),
                child: IonButtonLabel(l10n.personDone),
              ),
            ],
          ),
          if (_selected.length > 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  l10n.tasksAssigneesSelected(_selected.length),
                  style: TextStyle(fontSize: 13, color: AppColors.mediumOf(context)),
                ),
              ),
            ),
          IonSearchbar(
            placeholder: l10n.tasksSearchPerson,
            onChanged: (v) => setState(() => _search = v),
          ),
          Expanded(child: list),
        ],
      ),
    );
  }
}

/// Ionic `.task-initials`: 30px circle in primary shade with white initials.
class _Initials extends StatelessWidget {
  const _Initials({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        width: 30,
        height: 30,
        alignment: Alignment.center,
        decoration: const BoxDecoration(color: AppColors.primaryDark, shape: BoxShape.circle),
        child: Text(text, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white)),
      );
}
