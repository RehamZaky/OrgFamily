import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/permissions/active_profile_provider.dart';
import '../../../core/permissions/family_permissions.dart';
import '../../../core/permissions/permission_ui.dart';
import '../../../core/theme/app_color_scheme.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format_x.dart';
import '../../../core/utils/enum_display.dart';
import '../../../core/widgets/detail_row.dart';
import '../../../core/widgets/member_avatar.dart';
import '../../../core/widgets/option_picker_sheet.dart';
import '../../../data/local/database.dart';
import '../../../data/local/tables/tasks_table.dart';
import '../../../data/providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../family/providers/family_providers.dart';
import '../domain/task_status_calculator.dart';
import '../widgets/reminder_picker_sheet.dart';
import '../../settings/providers/reminder_providers.dart';
import '../domain/default_reminder.dart';
import '../../smart_tasks/call/call_task.dart';
import '../../smart_tasks/call/dialer.dart';
import '../domain/task_date_range.dart';

class TaskFormScreen extends ConsumerStatefulWidget {
  const TaskFormScreen({
    super.key,
    this.existing,
    this.initialTitle,
    this.initialDueDate,
    this.initialDueTimeMinutes,
    this.initialPriority,
    this.initialAssigneeId,
    this.initialReminderType,
    this.initialReminderOffsetMinutes,
    this.initialReminderAt,
    this.initialReminderIsDefault = false,
    this.initialNotes,
  });

  final Task? existing;

  /// Carried over from the Quick Add sheet's "More options" link, so
  /// nothing the user already entered there is lost. Ignored when
  /// [existing] is set.
  final String? initialTitle;
  final DateTime? initialDueDate;

  /// The due time, minutes after midnight (Smart add's "Edit details"
  /// passes the time it understood). Ignored when [existing] is set.
  final int? initialDueTimeMinutes;
  final TaskPriority? initialPriority;
  final String? initialAssigneeId;
  final TaskReminderType? initialReminderType;
  final int? initialReminderOffsetMinutes;
  final DateTime? initialReminderAt;

  /// The initial reminder came from the "default task reminder" setting
  /// (e.g. passed on from the quick-add sheet untouched) — treat it as the
  /// default here too, so it follows a due time picked in this form.
  final bool initialReminderIsDefault;

  /// Pre-filled notes (Smart add's "Edit details" passes a call line).
  final String? initialNotes;

  @override
  ConsumerState<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends ConsumerState<TaskFormScreen> {
  late final _titleController = TextEditingController(
      text: widget.existing?.title ?? widget.initialTitle);
  late final _descController =
      TextEditingController(text: widget.existing?.description ?? widget.initialNotes);

  /// The "Call task" switch, once the person has touched it.
  bool? _callChoice;

  /// The task was a call task only because of its title (no call line):
  /// if a rename drops the call word, saving adds the call line so the
  /// Call behaviour isn't silently lost (Smart Tasks Phase 2).
  late final bool _wasCallByTitle = widget.existing != null &&
      CallTask.isCallTitle(widget.existing!.title) &&
      !CallTask.hasCallLine(widget.existing!.description);

  bool get _titleIsCall => CallTask.isCallTitle(_titleController.text);

  bool get _callOn =>
      _titleIsCall ||
      (_callChoice ?? (CallTask.hasCallLine(_descController.text) || _wasCallByTitle));

  void _onTextChanged() => setState(() {});

  void _setCall(bool on) {
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _callChoice = on;
      _descController.text = on
          ? CallTask.withCallLine(_descController.text, label: l10n.callTaskLineLabel)
          : (CallTask.withoutCallLine(_descController.text) ?? '');
    });
  }

  /// The notes to save: the call line added when the task should stay a
  /// call task but nothing else marks it, removed when switched off.
  String? _notesToSave(AppLocalizations l10n) {
    final text = _descController.text.trim();
    String? notes = text.isEmpty ? null : text;
    if (_callOn && !_titleIsCall && !CallTask.hasCallLine(notes)) {
      notes = CallTask.withCallLine(notes, label: l10n.callTaskLineLabel);
    } else if (!_callOn && CallTask.hasCallLine(notes)) {
      notes = CallTask.withoutCallLine(notes);
    }
    return notes;
  }
  DateTime? _dueDate;
  int? _dueTimeMinutes;
  late TaskPriority _priority;
  late TaskCategory _category;
  late TaskRecurrence _recurrence;
  String? _assigneeId;
  late TaskReminderType _reminderType;
  int? _reminderOffsetMinutes;
  DateTime? _reminderAt;

  /// The reminder is still the setting's default (new task, not changed in
  /// the reminder picker) — re-derived on save from the final due time.
  late bool _reminderIsDefault;

  @override
  void initState() {
    super.initState();
    _titleController.addListener(_onTextChanged);
    _descController.addListener(_onTextChanged);
    final e = widget.existing;
    final initialDue = e?.dueDate ?? widget.initialDueDate;
    _dueDate = initialDue == null
        ? null
        : DateTime(initialDue.year, initialDue.month, initialDue.day);
    _dueTimeMinutes = e != null ? e.dueTimeMinutes : (_dueDate == null ? null : widget.initialDueTimeMinutes);
    _priority = e?.priority ?? widget.initialPriority ?? TaskPriority.normal;
    _category = e?.category ?? TaskCategory.other;
    _recurrence = e?.recurrence ?? TaskRecurrence.none;
    _assigneeId = e?.assigneeId ?? widget.initialAssigneeId;
    _reminderIsDefault =
        e == null && (widget.initialReminderType == null || widget.initialReminderIsDefault);
    if (_reminderIsDefault) {
      final d = _defaultReminder();
      _reminderType = d.type;
      _reminderOffsetMinutes = d.offsetMinutes;
      _reminderAt = null;
    } else {
      _reminderType =
          e?.reminderType ?? widget.initialReminderType ?? TaskReminderType.dueTime;
      _reminderOffsetMinutes = e?.reminderOffsetMinutes ?? widget.initialReminderOffsetMinutes;
      _reminderAt = e?.reminderAt ?? widget.initialReminderAt;
    }
  }

  ({TaskReminderType type, int? offsetMinutes}) _defaultReminder() => defaultTaskReminder(
    ref.read(phoneReminderPreferencesProvider).taskDefault,
    dueTimeMinutes: _dueTimeMinutes,
  );

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  /// Bottom sheets (unlike Material dialogs) can restore focus to whatever
  /// text field was focused before they opened once they close, popping the
  /// keyboard back up even though we unfocused before opening — so we
  /// unfocus both before AND after, using the app-wide primary focus rather
  /// than just this scope's, which is the only combination that reliably
  /// keeps the keyboard down across all of showDatePicker/showTimePicker/
  /// showModalBottomSheet.
  void _unfocus() => FocusManager.instance.primaryFocus?.unfocus();

  Future<void> _pickDate() async {
    _unfocus();
    final range = taskDateRange(isNewTask: widget.existing == null, current: _dueDate);
    final date = await showDatePicker(
      context: context,
      initialDate: range.initial,
      firstDate: range.first,
      lastDate: range.last,
    );
    _unfocus();
    if (date == null) return;
    setState(() {
      _dueDate = DateTime(date.year, date.month, date.day);
    });
  }

  Future<void> _pickTime() async {
    if (_dueDate == null) return;
    _unfocus();
    final time = await showTimePicker(
      context: context,
      initialTime: _dueTimeMinutes != null
          ? TimeOfDay(hour: _dueTimeMinutes! ~/ 60, minute: _dueTimeMinutes! % 60)
          : const TimeOfDay(hour: 9, minute: 0),
    );
    _unfocus();
    if (time == null) return;
    setState(() => _dueTimeMinutes = time.hour * 60 + time.minute);
  }

  Future<void> _pickCategory() async {
    _unfocus();
    final l10n = AppLocalizations.of(context)!;
    final category = await showOptionPickerSheet<TaskCategory>(
      context: context,
      title: l10n.labelCategory,
      options: TaskCategory.values,
      labelBuilder: (c) => c.label(l10n),
      iconBuilder: (c) => c.icon,
      selected: _category,
    );
    _unfocus();
    if (category != null) setState(() => _category = category);
  }

  Future<void> _pickRecurrence() async {
    _unfocus();
    final l10n = AppLocalizations.of(context)!;
    final recurrence = await showOptionPickerSheet<TaskRecurrence>(
      context: context,
      title: l10n.labelRepeat,
      options: TaskRecurrence.values,
      labelBuilder: (r) => r.label(l10n),
      selected: _recurrence,
    );
    _unfocus();
    if (recurrence != null) setState(() => _recurrence = recurrence);
  }

  Future<void> _pickAssignee() async {
    _unfocus();
    final l10n = AppLocalizations.of(context)!;
    final members = ref.read(familyMembersProvider).valueOrNull ?? [];
    const unassignedSentinel = '';
    final result = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: context.colors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(l10n.taskFormAssignTo,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ),
            ListTile(
              leading: const MemberAvatar(),
              title: Text(l10n.unassigned),
              trailing: _assigneeId == null
                  ? Icon(Icons.check, color: context.colors.accent)
                  : null,
              onTap: () => Navigator.of(sheetContext).pop(unassignedSentinel),
            ),
            ...members.map((m) => ListTile(
                  leading: MemberAvatar(member: m),
                  title: Text(m.name),
                  trailing: m.id == _assigneeId
                      ? Icon(Icons.check, color: context.colors.accent)
                      : null,
                  onTap: () => Navigator.of(sheetContext).pop(m.id),
                )),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    _unfocus();
    if (result == null) return;
    setState(() => _assigneeId = result == unassignedSentinel ? null : result);
  }

  Future<void> _pickReminder() async {
    final dueDate = _dueDate;
    if (dueDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.reminderSelectDueDateFirst)),
      );
      return;
    }
    _unfocus();
    final result = await showReminderPickerSheet(
      context: context,
      dueDate: dueDate,
      dueTimeMinutes: _dueTimeMinutes,
      currentType: _reminderType,
      currentOffsetMinutes: _reminderOffsetMinutes,
      currentReminderAt: _reminderAt,
    );
    _unfocus();
    if (result == null) return;
    setState(() {
      _reminderIsDefault = false;
      _reminderType = result.type;
      _reminderOffsetMinutes = result.offsetMinutes;
      _reminderAt = result.reminderAt;
    });
  }

  void _comingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context)!.taskFormComingSoon(feature))),
    );
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;
    final notes = _notesToSave(AppLocalizations.of(context)!);
    final actingRole = ref.read(activeRoleProvider);
    final actingMemberId = ref.read(actingMemberIdProvider);
    final repo = ref.read(taskRepositoryProvider);
    if (widget.existing == null) {
      if (!checkPermission(context, ref, FamilyAction.createTask)) return;
      if (_reminderIsDefault) {
        // The due time may have been set after the form opened.
        final d = _defaultReminder();
        _reminderType = d.type;
        _reminderOffsetMinutes = d.offsetMinutes;
      }
      await repo.addTask(
        id: const Uuid().v4(),
        title: title,
        description: notes,
        dueDate: _dueDate,
        dueTimeMinutes: _dueTimeMinutes,
        priority: _priority,
        category: _category,
        assigneeId: _assigneeId,
        recurrence: _recurrence,
        reminderType: _reminderType,
        reminderOffsetMinutes: _reminderOffsetMinutes,
        reminderAt: _reminderAt,
        actingRole: actingRole,
        actingMemberId: actingMemberId,
      );
    } else {
      final updated = widget.existing!.copyWith(
        title: title,
        description: Value(notes),
        dueDate: Value(_dueDate),
        dueTimeMinutes: Value(_dueTimeMinutes),
        priority: _priority,
        category: _category,
        assigneeId: Value(_assigneeId),
        recurrence: _recurrence,
        reminderType: _reminderType,
        reminderOffsetMinutes: Value(_reminderOffsetMinutes),
        reminderAt: Value(_reminderAt),
      );
      final requiredAction =
          taskUpdateAction(widget.existing!, updated, actingMemberId);
      if (!checkPermission(context, ref, requiredAction)) return;
      if (!checkTaskEdit(context, ref, widget.existing!)) return;
      await repo.updateTask(
        updated,
        actingRole: actingRole,
        actingMemberId: actingMemberId,
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final members = ref.watch(familyMembersProvider).valueOrNull ?? [];
    final assignee = members.where((m) => m.id == _assigneeId).firstOrNull;
    final isEditing = widget.existing != null;
    // Someone who may not change this task can still open and read it.
    final locked = isEditing && !taskEditAllowed(ref, widget.existing!);

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? l10n.taskFormEditTitle : l10n.taskFormNewTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: _save,
            tooltip: l10n.save,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          if (locked) ...[
            Row(
              children: [
                Icon(Icons.lock_outline, size: 18, color: context.colors.textSecondary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(l10n.taskEditNotAllowed,
                      style: TextStyle(color: context.colors.textSecondary)),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          Text(l10n.taskFormQuestion,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 8),
          TextField(
            controller: _titleController,
            decoration: InputDecoration(
              hintText: l10n.taskFormTitleHint,
              filled: true,
              fillColor: context.colors.surface,
            ),
            textCapitalization: TextCapitalization.sentences,
            autofocus: !isEditing,
            maxLength: 100,
          ),
          _CallSection(
            callOn: _callOn,
            canSwitch: !_titleIsCall,
            numbers: CallTask.numbersToDial(_titleController.text, _descController.text),
            onSwitch: _setCall,
            onCall: (numbers) => startCall(context, ref, numbers),
          ),
          const SizedBox(height: 8),
          DetailRowCard(
            children: [
              DetailRow(
                icon: Icons.people_alt_outlined,
                iconColor: context.colors.accent,
                label: l10n.taskFormAssignTo,
                valueText: assignee?.name ?? l10n.unassigned,
                onTap: _pickAssignee,
              ),
              const Divider(height: 1),
              DetailRow(
                icon: _category.icon,
                iconColor: _category.color,
                label: l10n.labelCategory,
                valueText: _category.label(l10n),
                onTap: _pickCategory,
              ),
              const Divider(height: 1),
              DetailRow(
                icon: Icons.repeat_rounded,
                iconColor: AppColors.info,
                label: l10n.labelRepeat,
                valueText: _recurrence.label(l10n),
                onTap: _pickRecurrence,
              ),
            ],
          ),
          const SizedBox(height: 16),
          DetailRowCard(
            children: [
              DetailRow(
                icon: Icons.calendar_today_outlined,
                iconColor: context.colors.success,
                label: l10n.labelDueDate,
                onTap: _pickDate,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _dueDate == null
                          ? l10n.notSet
                          : '${_dueDate!.relativeDay}, ${_dueDate!.shortDate}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    if (_dueDate != null)
                      IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => setState(() {
                          _dueDate = null;
                          _dueTimeMinutes = null;
                          // A reminder only ever makes sense relative to
                          // (or alongside) a due date — see _pickReminder.
                          _reminderType = TaskReminderType.dueTime;
                          _reminderOffsetMinutes = null;
                          _reminderAt = null;
                        }),
                      ),
                  ],
                ),
              ),
              const Divider(height: 1),
              DetailRow(
                icon: Icons.access_time_rounded,
                iconColor: AppColors.priorityNormal,
                label: l10n.taskFormTimeLabel,
                onTap: _dueDate == null ? null : _pickTime,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _dueTimeMinutes == null
                          ? l10n.taskTimeOptional
                          : _dueTimeMinutes!.timeOfDayLabel,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    if (_dueTimeMinutes != null)
                      IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => setState(() => _dueTimeMinutes = null),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: context.colors.danger.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.flag_rounded,
                      size: 16, color: context.colors.danger),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.labelPriority,
                          style: TextStyle(
                              fontSize: 12, color: context.colors.textSecondary)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final p in TaskPriority.values) ...[
                            if (p != TaskPriority.values.first)
                              const SizedBox(width: 6),
                            Expanded(
                              child: _PriorityChip(
                                priority: p,
                                selected: p == _priority,
                                onTap: () => setState(() => _priority = p),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: context.colors.accent.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.notes_rounded,
                      size: 16, color: context.colors.accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.taskFormNotesLabel,
                          style: TextStyle(
                              fontSize: 12, color: context.colors.textSecondary)),
                      const SizedBox(height: 4),
                      TextField(
                        controller: _descController,
                        decoration: InputDecoration(
                          hintText: l10n.taskFormNoteHint,
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                        textCapitalization: TextCapitalization.sentences,
                        maxLines: 3,
                        minLines: 1,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _QuickActionButton(
                  icon: Icons.notifications_outlined,
                  label: l10n.taskFormReminder,
                  onTap: _pickReminder,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickActionButton(
                  icon: Icons.checklist_rounded,
                  label: l10n.taskFormChecklist,
                  onTap: () => _comingSoon(l10n.taskFormChecklist),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickActionButton(
                  icon: Icons.attach_file_rounded,
                  label: l10n.taskFormAttachment,
                  onTap: () => _comingSoon(l10n.taskFormAttachment),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickActionButton(
                  icon: Icons.account_tree_outlined,
                  label: l10n.taskFormSubtask,
                  onTap: () => _comingSoon(l10n.taskFormSubtask),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              l10n.reminderSummary(reminderSummaryLabel(
                l10n,
                type: _reminderType,
                offsetMinutes: _reminderOffsetMinutes,
                reminderAt: _reminderAt,
              )),
              style: TextStyle(fontSize: 12, color: context.colors.textSecondary),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _save,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            child: Text(isEditing ? l10n.saveChanges : l10n.taskFormCreateButton),
          ),
        ],
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        side: BorderSide(color: context.colors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: context.colors.accent),
          const SizedBox(height: 4),
          Text(label,
              style: const TextStyle(fontSize: 11),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

class _PriorityChip extends StatelessWidget {
  const _PriorityChip({
    required this.priority,
    required this.selected,
    required this.onTap,
  });

  final TaskPriority priority;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final color = priority.color;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.15) : Colors.transparent,
          border: Border.all(color: selected ? color : context.colors.border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(priority.icon, size: 16, color: color),
            const SizedBox(height: 2),
            Text(
              priority.label(l10n),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: selected ? color : context.colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Call tasks (Smart Tasks Phase 2): a **Call** button that opens the
/// phone's dialer (with the number, empty, or after picking one of
/// several), and a "Call task" switch that adds or removes the call line
/// in the notes. The switch is fixed on while the title itself starts with
/// a call word.
class _CallSection extends StatelessWidget {
  const _CallSection({
    required this.callOn,
    required this.canSwitch,
    required this.numbers,
    required this.onSwitch,
    required this.onCall,
  });

  final bool callOn;
  final bool canSwitch;
  final List<String> numbers;
  final void Function(bool) onSwitch;
  final void Function(List<String>) onCall;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          key: const Key('taskCallSwitch'),
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.call_outlined),
          title: Text(l10n.callTaskSwitch),
          subtitle: Text(l10n.callTaskSwitchHint),
          value: callOn,
          onChanged: canSwitch ? onSwitch : null,
        ),
        if (callOn)
          OutlinedButton.icon(
            key: const Key('taskCallButton'),
            icon: const Icon(Icons.call),
            label: Text(
              numbers.length == 1 ? l10n.callActionWithNumber(CallTask.display(numbers.single)) : l10n.callAction,
              textAlign: TextAlign.center,
            ),
            onPressed: () => onCall(numbers),
          ),
      ],
    );
  }
}
