import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:timezone/timezone.dart' as tz;
import 'package:uuid/uuid.dart';

import '../../../core/permissions/active_profile_provider.dart';
import '../../../core/permissions/family_permissions.dart';
import '../../../core/permissions/permission_ui.dart';
import '../../../core/theme/app_color_scheme.dart';
import '../../../core/utils/date_format_x.dart';
import '../../../data/local/tables/tasks_table.dart';
import '../../../data/providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../family/providers/family_providers.dart';
import '../../settings/providers/reminder_providers.dart';
import '../../tasks/domain/default_reminder.dart';
import '../../tasks/domain/task_status_calculator.dart';
import '../call/call_task.dart';
import '../domain/smart_task_form.dart';
import '../parser/parse_context.dart';
import '../parser/smart_task_draft.dart';

/// "Now" for Smart Tasks, in the zone reminders are scheduled in — a
/// provider so tests can fix it.
final smartTaskClockProvider = Provider<tz.TZDateTime Function()>((ref) {
  return () => tz.TZDateTime.now(tz.local);
});

sealed class SmartPreviewResult {
  const SmartPreviewResult();
}

/// A task or an event was saved (from the recognised fields or as text only).
class SmartPreviewSaved extends SmartPreviewResult {
  const SmartPreviewSaved();
}

/// The person wants the full task (or event) form, pre-filled from [form].
class SmartPreviewEditDetails extends SmartPreviewResult {
  const SmartPreviewEditDetails(this.form);
  final SmartTaskForm form;
}

/// Shows the confirmation for [draft]. Nothing is saved until the person
/// confirms; cancelling (null) leaves the quick-add text untouched.
Future<SmartPreviewResult?> showSmartTaskPreview(
  BuildContext context, {
  required SmartTaskDraft draft,
  required ParseContext parseContext,
  String? assigneeId,
}) {
  return showModalBottomSheet<SmartPreviewResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => SmartTaskPreviewSheet(
      draft: draft,
      parseContext: parseContext,
      assigneeId: assigneeId,
    ),
  );
}

/// Right-to-left for Arabic text, whatever the interface language — the
/// sheet's own layout keeps following the interface.
TextDirection smartTextDirection(String text) =>
    Bidi.detectRtlDirectionality(text) ? TextDirection.rtl : TextDirection.ltr;

class SmartTaskPreviewSheet extends ConsumerStatefulWidget {
  const SmartTaskPreviewSheet({
    super.key,
    required this.draft,
    required this.parseContext,
    this.assigneeId,
  });

  final SmartTaskDraft draft;
  final ParseContext parseContext;
  final String? assigneeId;

  @override
  ConsumerState<SmartTaskPreviewSheet> createState() => _SmartTaskPreviewSheetState();
}

class _SmartTaskPreviewSheetState extends ConsumerState<SmartTaskPreviewSheet> {
  late final SmartTaskForm _form;
  late final TextEditingController _title;

  /// Whether this profile may add calendar events. Without it, "event" is
  /// never offered.
  late final bool _eventsAllowed;

  /// "Save text only" gets its own id, also generated once.
  final String _plainId = const Uuid().v4();
  bool _saving = false;
  bool _failed = false;

  ParseContext get _ctx => widget.parseContext;

  @override
  void initState() {
    super.initState();
    _eventsAllowed = canPerform(ref.read(activeRoleProvider), FamilyAction.manageCalendar);
    _form = SmartTaskForm.fromDraft(widget.draft,
        id: const Uuid().v4(), assigneeId: widget.assigneeId, eventsAllowed: _eventsAllowed);
    _title = TextEditingController(text: _form.title);
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _edit(void Function() change) => setState(() {
        change();
        _failed = false;
      });

  /// Saves [id] once: if an item with that id already exists (an earlier
  /// attempt landed but its result was lost), it isn't added again.
  Future<void> _persist({
    required String id,
    required FamilyAction action,
    required Future<bool> Function(String id) exists,
    required Future<void> Function() add,
  }) async {
    if (_saving) return;
    if (!checkPermission(context, ref, action)) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      if (!await exists(id)) await add();
      if (mounted) Navigator.of(context).pop(const SmartPreviewSaved());
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
    }
  }

  Future<bool> _taskExists(String id) async => await ref.read(taskRepositoryProvider).getById(id) != null;

  Future<void> _save() => _form.isEvent ? _saveEvent() : _saveTask();

  Future<void> _saveTask() {
    final save = _form.toSave(_ctx,
        defaultReminderSetting: ref.read(phoneReminderPreferencesProvider).taskDefault,
        callLabel: AppLocalizations.of(context)!.callTaskLineLabel);
    return _persist(
      id: _form.id,
      action: FamilyAction.createTask,
      exists: _taskExists,
      add: () => ref.read(taskRepositoryProvider).addTask(
            id: _form.id,
            title: save.title,
            description: save.description,
            dueDate: save.dueDate,
            dueTimeMinutes: save.dueTimeMinutes,
            category: save.category,
            priority: save.priority,
            assigneeId: _form.assigneeId,
            reminderType: save.reminderType,
            reminderOffsetMinutes: save.reminderOffsetMinutes,
            reminderAt: save.reminderAt,
            actingRole: ref.read(activeRoleProvider),
            actingMemberId: ref.read(actingMemberIdProvider),
          ),
    );
  }

  /// One calendar event, through the same path as the Calendar's own form
  /// (its reminder is the phone's event reminder setting).
  Future<void> _saveEvent() {
    final save = _form.toEvent(_ctx);
    final repo = ref.read(eventRepositoryProvider);
    return _persist(
      id: _form.id,
      action: FamilyAction.manageCalendar,
      exists: (id) async => await repo.getById(id) != null,
      add: () => repo.addEvent(
        id: _form.id,
        title: save.title,
        startAt: save.startAt,
        endAt: save.endAt,
        category: save.category,
        memberIds: [?_form.assigneeId],
        actingRole: ref.read(activeRoleProvider),
      ),
    );
  }

  /// The fallback: the text exactly as typed, as a task due today with the
  /// usual "New tasks" reminder. Never blocked by recognition issues.
  Future<void> _saveTextOnly() {
    final today = _ctx.today;
    final d = defaultTaskReminder(ref.read(phoneReminderPreferencesProvider).taskDefault,
        dueTimeMinutes: null);
    return _persist(
      id: _plainId,
      action: FamilyAction.createTask,
      exists: _taskExists,
      add: () => ref.read(taskRepositoryProvider).addTask(
            id: _plainId,
            title: widget.draft.originalText.trim(),
            dueDate: DateTime(today.year, today.month, today.day),
            assigneeId: _form.assigneeId,
            reminderType: d.type,
            reminderOffsetMinutes: d.offsetMinutes,
            actingRole: ref.read(activeRoleProvider),
            actingMemberId: ref.read(actingMemberIdProvider),
          ),
    );
  }

  Future<void> _pickDate() async {
    final initial = _form.effectiveDate(_ctx);
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(initial.year, initial.month, initial.day),
      firstDate: DateTime(_ctx.today.year, _ctx.today.month, _ctx.today.day),
      lastDate: DateTime(_ctx.today.year + 5),
    );
    if (picked != null) _edit(() => _form.setDate(LocalDate.of(picked)));
  }

  Future<int?> _askTime(int initialMinutes) async {
    final picked = await showTimePicker(
        context: context, initialTime: TimeOfDay(hour: initialMinutes ~/ 60, minute: initialMinutes % 60));
    return picked == null ? null : picked.hour * 60 + picked.minute;
  }

  Future<void> _pickTime() async {
    final m = await _askTime(_form.timeMinutes ?? (_form.timeCandidates.isEmpty ? 9 * 60 : _form.timeCandidates.last));
    if (m != null) _edit(() => _form.setTime(m));
  }

  Future<void> _pickEnd() async {
    final m = await _askTime(_form.endMinutes ?? ((_form.timeMinutes ?? 9 * 60) + 60).clamp(0, 23 * 60 + 59));
    if (m != null) _edit(() => _form.endMinutes = m);
  }

  String _dateLabel(LocalDate d) => DateTime(d.year, d.month, d.day).fullDate;

  /// "Today · Wed 21 Oct", "Tomorrow · Thu 22 Oct" (by the parse clock, not
  /// the device's), else "Fri 23 Oct".
  String _shortDateLabel(AppLocalizations l10n, LocalDate d) {
    final today = _ctx.today;
    final dt = DateTime(d.year, d.month, d.day);
    final diff = dt.difference(DateTime(today.year, today.month, today.day)).inDays;
    final day = DateFormat('EEE d MMM', TimeFormatting.locale).format(dt);
    if (diff == 0) return '${l10n.today} · $day';
    if (diff == 1) return '${l10n.tomorrow} · $day';
    return day;
  }

  /// A reminder moment: just the time on the task's own day, else with
  /// its day ("Tue 20 Oct, 6:00 PM" for "1 day before").
  String _momentLabel(AppLocalizations l10n, DateTime at) {
    final eff = _form.effectiveDate(_ctx);
    final time = (at.hour * 60 + at.minute).timeOfDayLabel;
    final sameDay = at.year == eff.year && at.month == eff.month && at.day == eff.day;
    return l10n.smartReminderAt(
        sameDay ? time : '${DateFormat('EEE d MMM', TimeFormatting.locale).format(at)}, $time');
  }

  String _priorityLabel(AppLocalizations l10n, TaskPriority p) => switch (p) {
        TaskPriority.low => l10n.taskPriorityLow,
        TaskPriority.normal => l10n.taskPriorityNormal,
        TaskPriority.high => l10n.taskPriorityHigh,
        TaskPriority.urgent => l10n.taskPriorityUrgent,
      };

  String _offsetLabel(AppLocalizations l10n, int? minutes) => switch (minutes) {
        60 => l10n.smartReminderHourBefore,
        1440 => l10n.smartReminderDayBefore,
        final m => l10n.smartReminderMinutesBefore(m ?? 0),
      };

  String _repeatLabel(AppLocalizations l10n, RecognizedRecurrence r) {
    switch (r.kind) {
      case RecurrenceKind.daily:
        return l10n.smartRepeatDaily;
      case RecurrenceKind.weekly:
        if (r.weekday == null) return l10n.smartRepeatWeekly;
        // 2026-10-19 was a Monday: weekday n is 18 + n.
        final day = DateFormat('EEEE', Localizations.localeOf(context).toLanguageTag())
            .format(DateTime(2026, 10, 18 + r.weekday!));
        return l10n.smartRepeatWeeklyOn(day);
      case RecurrenceKind.monthly:
        return r.dayOfMonth == null ? l10n.smartRepeatMonthly : l10n.smartRepeatMonthlyOn(r.dayOfMonth!);
      case RecurrenceKind.unsupported:
        return '“${r.phrase}”';
    }
  }

  String _issueText(AppLocalizations l10n, SmartIssueType t) => switch (t) {
        SmartIssueType.ambiguousTime => l10n.smartIssueAmbiguousTime,
        SmartIssueType.ambiguousReminderTime => l10n.smartIssueAmbiguousReminderTime,
        SmartIssueType.partOfDayOnly => l10n.smartIssuePartOfDayOnly,
        SmartIssueType.vagueDate => l10n.smartIssueVagueDate,
        SmartIssueType.pastDate => l10n.smartIssuePastDate,
        SmartIssueType.invalidDate => l10n.smartIssueInvalidDate,
        SmartIssueType.conflictingDates => l10n.smartIssueConflictingDates,
        SmartIssueType.conflictingTimes => l10n.smartIssueConflictingTimes,
        SmartIssueType.reminderWithoutTime => l10n.smartIssueReminderWithoutTime,
        SmartIssueType.nonexistentLocalTime => l10n.smartIssueNonexistentTime,
        SmartIssueType.repeatedLocalTime => l10n.smartIssueRepeatedTime,
        SmartIssueType.recurrenceNotSaved =>
          l10n.smartIssueRecurrence(_repeatLabel(l10n, _form.recurrence!)),
        SmartIssueType.eventNeedsStartTime => l10n.smartIssueEventNeedsTime,
        SmartIssueType.endBeforeStart => l10n.smartIssueEndBeforeStart,
      };

  /// The task's time still has to be chosen (AM/PM, or only a part of the day).
  bool get _timePending =>
      _form.timeMinutes == null && (_form.timeCandidates.isNotEmpty || _form.partOfDay != null);

  /// What the phone's "New tasks" reminder setting gives this task, as the
  /// moment it fires — through the same rules the scheduler uses
  /// ([defaultTaskReminder], then [taskNotificationAt]; a date-only task is
  /// reminded on its day at the scheduler's on-the-day hour).
  String _taskReminderValue(AppLocalizations l10n, {bool forceDefault = false}) {
    final mode = forceDefault ? ReminderMode.asDefault : _form.reminderMode;
    final setting = ref.watch(phoneReminderPreferencesProvider).taskDefault;
    switch (mode) {
      case ReminderMode.none:
        return l10n.smartReminderNone;
      case ReminderMode.at when _form.reminderAt == null:
        return l10n.smartPickTime;
      case ReminderMode.before when _form.timeMinutes == null:
        return _offsetLabel(l10n, _form.reminderBefore);
      case ReminderMode.asDefault when _timePending:
        // The moment depends on the time still to be chosen.
        final d = defaultTaskReminder(setting, dueTimeMinutes: 0);
        return switch (d.type) {
          TaskReminderType.none => l10n.smartReminderNone,
          TaskReminderType.offset => _offsetLabel(l10n, d.offsetMinutes),
          _ => l10n.smartReminderAtDueTime,
        };
      default:
        break;
    }
    final saved = _form.toSave(_ctx, defaultReminderSetting: setting, reminderMode: mode);
    final at = taskNotificationAt(TaskReminderInput(
      deadline: TaskDeadlineInput(dueDate: saved.dueDate, dueTimeMinutes: saved.dueTimeMinutes, isCompleted: false),
      reminderType: saved.reminderType,
      reminderOffsetMinutes: saved.reminderOffsetMinutes,
      reminderAt: saved.reminderAt,
    ));
    return at == null ? l10n.smartReminderNone : _momentLabel(l10n, at);
  }

  /// An event's reminder: the phone's event reminder setting, minutes
  /// before the start (the same value `EventRepository` schedules with).
  String _eventReminderValue(AppLocalizations l10n) {
    final minutes = ref.watch(phoneReminderPreferencesProvider).eventMinutes;
    if (minutes == null) return l10n.smartReminderNone;
    if (_form.timeMinutes == null) return _offsetLabel(l10n, minutes);
    final eff = _form.effectiveDate(_ctx);
    final start = DateTime(eff.year, eff.month, eff.day, _form.timeMinutes! ~/ 60, _form.timeMinutes! % 60);
    return _momentLabel(l10n, start.subtract(Duration(minutes: minutes)));
  }

  PopupMenuItem<T> _item<T>(String key, T value, String label, {bool selected = false, String? hint}) =>
      PopupMenuItem<T>(
        key: Key(key),
        value: value,
        child: Row(children: [
          SizedBox(width: 28, child: selected ? const Icon(Icons.check, size: 18) : null),
          Flexible(
            child: hint == null
                ? Text(label)
                : Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(label),
                    Text(hint, style: TextStyle(fontSize: 12, color: context.colors.textSecondary)),
                  ]),
          ),
        ]),
      );

  /// One compact chip: an icon and the value. A chip with [items] opens a
  /// menu, one with [onTap] a picker; neither = info only. [label] names
  /// it for screen readers. [attention] marks a value that still needs an
  /// answer. Values wrap rather than being cut off.
  Widget _chip<T>({
    required Key key,
    required IconData icon,
    required String label,
    required String value,
    List<PopupMenuEntry<T>>? items,
    void Function(T)? onSelected,
    VoidCallback? onTap,
    bool attention = false,
  }) {
    final error = Theme.of(context).colorScheme.error;
    final interactive = items != null || onTap != null;
    final color = attention ? error : (interactive ? context.colors.accent : context.colors.textSecondary);
    final content = Semantics(
      label: label,
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(10, 7, 8, 7),
        decoration: BoxDecoration(
          color: (attention ? error : context.colors.accent).withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: attention ? error : context.colors.accent.withValues(alpha: 0.25)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(value, style: TextStyle(fontWeight: FontWeight.w600, color: attention ? error : null)),
          ),
          if (interactive) Icon(Icons.arrow_drop_down, size: 18, color: color),
        ]),
      ),
    );
    if (items != null) {
      return PopupMenuButton<T>(
        key: key,
        tooltip: label,
        onSelected: onSelected,
        itemBuilder: (_) => items,
        child: content,
      );
    }
    if (onTap != null) return InkWell(key: key, onTap: onTap, child: content);
    return KeyedSubtree(key: key, child: content);
  }

  static const _pickValue = -1;
  static const _clearValue = -2;
  static const _dstBase = 1000000;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final issues = _form.validate(_ctx);
    final canSave = !_saving && _form.canSave(_ctx);
    final eff = _form.effectiveDate(_ctx);
    final repeated = _form.repeatedInstants(_ctx);
    final isEvent = _form.isEvent;
    bool has(SmartIssueType t) => issues.any((i) => i.type == t);
    final dateNeedsAnswer = has(SmartIssueType.vagueDate) ||
        has(SmartIssueType.conflictingDates) ||
        has(SmartIssueType.invalidDate) ||
        has(SmartIssueType.pastDate);
    final timeNeedsAnswer = has(SmartIssueType.ambiguousTime) ||
        has(SmartIssueType.partOfDayOnly) ||
        has(SmartIssueType.conflictingTimes) ||
        has(SmartIssueType.nonexistentLocalTime) ||
        has(SmartIssueType.repeatedLocalTime) ||
        has(SmartIssueType.eventNeedsStartTime);
    final reminderNeedsAnswer =
        has(SmartIssueType.reminderWithoutTime) || has(SmartIssueType.ambiguousReminderTime);

    final String timeValue;
    if (_form.timeMinutes == null) {
      timeValue = _form.timeCandidates.isNotEmpty || _form.partOfDay != null || isEvent
          ? l10n.smartPickTime
          : l10n.smartNoTime;
    } else if (repeated.length == 2 && _form.dstInstantMs == null) {
      timeValue = l10n.smartWhichTime(_form.timeMinutes!.timeOfDayLabel);
    } else {
      timeValue = _form.timeMinutes!.timeOfDayLabel;
    }

    final dateRow = _chip<String>(
      key: const Key('smartDateChip'),
      icon: Icons.event,
      label: l10n.smartFieldDate,
      value: dateNeedsAnswer ? l10n.smartPickDay : _shortDateLabel(l10n, eff),
      attention: dateNeedsAnswer,
      items: [
        if (_form.suggestedDateIfPast != null && has(SmartIssueType.pastDate))
          _item('smartNextYear', 'nextYear', l10n.smartIssueSuggestNextYear(_dateLabel(_form.suggestedDateIfPast!))),
        _item('smartPickDate', 'pick', l10n.smartPickDay),
      ],
      onSelected: (v) =>
          v == 'nextYear' ? _edit(() => _form.setDate(_form.suggestedDateIfPast!)) : _pickDate(),
    );

    final timeRow = _chip<int>(
      key: const Key('smartTimeChip'),
      icon: Icons.schedule,
      label: isEvent ? l10n.smartFieldStart : l10n.smartFieldTime,
      value: timeValue,
      attention: timeNeedsAnswer,
      items: [
        if (_form.timeMinutes == null)
          for (final c in _form.timeCandidates) _item('smartTime_$c', c, c.timeOfDayLabel),
        if (repeated.length == 2)
          for (final (i, instant) in repeated.indexed)
            _item(
              'smartDst_$i',
              _dstBase + i,
              i == 0
                  ? l10n.smartRepeatedFirst(_form.timeMinutes!.timeOfDayLabel)
                  : l10n.smartRepeatedSecond(_form.timeMinutes!.timeOfDayLabel),
              selected: _form.dstInstantMs == instant.millisecondsSinceEpoch,
            ),
        _item('smartPickTime', _pickValue,
            _form.timeCandidates.isEmpty && _form.timeMinutes == null ? l10n.smartPickTime : l10n.smartOtherTime),
        if (_form.timeMinutes != null && !isEvent) _item('smartClearTime', _clearValue, l10n.smartNoTime),
      ],
      onSelected: (v) {
        if (v == _pickValue) {
          _pickTime();
        } else if (v == _clearValue) {
          _edit(() => _form.setTime(null));
        } else if (v >= _dstBase) {
          _edit(() => _form.dstInstantMs = repeated[v - _dstBase].millisecondsSinceEpoch);
        } else {
          _edit(() => _form.setTime(v));
        }
      },
    );

    final start = _form.timeMinutes;
    final endRow = _chip<int>(
      key: const Key('smartEndChip'),
      icon: Icons.timer_outlined,
      label: l10n.smartFieldEnd,
      value: _form.endMinutes == null
          ? l10n.smartNoEnd
          : '${l10n.smartFieldEnd} ${_form.endMinutes!.timeOfDayLabel}',
      attention: has(SmartIssueType.endBeforeStart),
      items: [
        _item('smartEnd_none', _clearValue, l10n.smartNoEnd, selected: _form.endMinutes == null),
        if (start != null)
          for (final add in const [30, 60, 120])
            if (start + add < 24 * 60)
              _item('smartEnd_$add', start + add, (start + add).timeOfDayLabel,
                  selected: _form.endMinutes == start + add),
        _item('smartEndPick', _pickValue, l10n.smartOtherTime),
      ],
      onSelected: (v) {
        if (v == _pickValue) {
          _pickEnd();
        } else {
          _edit(() => _form.endMinutes = v == _clearValue ? null : v);
        }
      },
    );

    final reminderRow = isEvent
        ? _chip<Object>(
            key: const Key('smartReminderChip'),
            icon: Icons.notifications_none,
            label: l10n.smartFieldReminder,
            value: _eventReminderValue(l10n),
          )
        : _chip<String>(
            key: const Key('smartReminderChip'),
            icon: Icons.notifications_none,
            label: l10n.smartFieldReminder,
            value: _taskReminderValue(l10n),
            attention: reminderNeedsAnswer,
            items: [
              _item('smartReminderDefault', 'default',
                  l10n.smartReminderFromSettings(_taskReminderValue(l10n, forceDefault: true)),
                  selected: _form.reminderMode == ReminderMode.asDefault),
              _item('smartReminderNone', 'none', l10n.smartReminderNone,
                  selected: _form.reminderMode == ReminderMode.none),
              for (final m in {15, 30, 60, 1440, ?_form.reminderBefore})
                _item('smartReminderBefore_$m', 'before:$m', _offsetLabel(l10n, m),
                    selected: _form.reminderMode == ReminderMode.before && _form.reminderBefore == m),
              if (_form.reminderAt != null)
                _item('smartReminderAt', 'at:${_form.reminderAt}',
                    l10n.smartReminderAt(_form.reminderAt!.timeOfDayLabel),
                    selected: _form.reminderMode == ReminderMode.at),
              for (final c in _form.reminderAtCandidates)
                _item('smartReminderAt_$c', 'at:$c', l10n.smartReminderAt(c.timeOfDayLabel)),
            ],
            onSelected: (v) => _edit(() {
              if (v == 'default') {
                _form.setReminderMode(ReminderMode.asDefault);
              } else if (v == 'none') {
                _form.setReminderMode(ReminderMode.none);
              } else if (v.startsWith('before:')) {
                _form.setReminderBefore(int.parse(v.substring(7)));
              } else {
                _form.setReminderAt(int.parse(v.substring(3)));
              }
            }),
          );

    final priorityRow = _chip<TaskPriority>(
      key: const Key('smartPriorityChip'),
      icon: _form.priority.index > TaskPriority.normal.index ? Icons.flag : Icons.outlined_flag,
      label: l10n.smartFieldPriority,
      value: _priorityLabel(l10n, _form.priority),
      items: [
        for (final p in TaskPriority.values.reversed)
          _item('smartPriority_${p.name}', p, _priorityLabel(l10n, p), selected: _form.priority == p),
      ],
      onSelected: (p) => _edit(() => _form.priority = p),
    );

    // Info only: the call line a call task is saved with.
    final callChip = _chip<Object>(
      key: const Key('smartCallChip'),
      icon: Icons.call_outlined,
      label: l10n.callTaskSwitch,
      value: _form.callNumbers.isEmpty ? l10n.callAction : _form.callNumbers.map(CallTask.display).join(', '),
    );

    final chips = [
      if (_form.isCall && !isEvent) callChip,
      dateRow,
      timeRow,
      if (isEvent) endRow,
      reminderRow,
      if (!isEvent) priorityRow,
    ];

    final messages = [
      for (final i in issues.where((i) => i.type != SmartIssueType.recurrenceNotSaved))
        _IssueLine(text: _issueText(l10n, i.type), blocking: i.blocking, key: Key('smartIssue_${i.type.name}')),
      if (_failed) _IssueLine(text: l10n.smartSaveFailed, blocking: true, key: const Key('smartSaveFailed')),
    ];

    final titleDir = smartTextDirection(_title.text);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: Container(
          margin: const EdgeInsets.all(12),
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
          decoration: BoxDecoration(color: context.colors.surface, borderRadius: BorderRadius.circular(24)),
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(isEvent ? l10n.smartPreviewTitleEvent : l10n.smartPreviewTitle,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
                  ),
                  IconButton(
                    key: const Key('smartCancel'),
                    tooltip: l10n.cancel,
                    icon: const Icon(Icons.close),
                    onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  ),
                ]),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        key: const Key('smartTitle'),
                        controller: _title,
                        textDirection: titleDir,
                        textAlign: TextAlign.start,
                        maxLines: null,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                        decoration: const InputDecoration(isDense: true),
                        onChanged: (v) => _edit(() => _form.title = v),
                      ),
                      const SizedBox(height: 10),
                      _YouSaid(label: l10n.smartYouSaid, text: widget.draft.originalText, spans: widget.draft.spans),
                      const SizedBox(height: 6),
                      const SizedBox(height: 4),
                      Wrap(spacing: 8, runSpacing: 8, children: chips),
                      const SizedBox(height: 4),
                      if (_form.recurrence != null)
                        CheckboxListTile(
                          key: const Key('smartRecurrenceAck'),
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          value: _form.recurrenceAcknowledged,
                          title: Text(l10n.smartRecurrenceAck),
                          subtitle: Text(l10n.smartIssueRecurrence(_repeatLabel(l10n, _form.recurrence!))),
                          onChanged: (v) => _edit(() => _form.recurrenceAcknowledged = v ?? false),
                        ),
                      ...messages,
                      const SizedBox(height: 12),
                      Row(
                        key: const Key('smartDestinationNote'),
                        children: [
                          Icon(isEvent ? Icons.event_outlined : Icons.check_circle_outline,
                              size: 16, color: context.colors.textSecondary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(isEvent ? l10n.smartSavedInCalendar : l10n.smartSavedInTasks,
                                style: TextStyle(fontSize: 13, color: context.colors.textSecondary)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      FilledButton(
                        key: const Key('smartSave'),
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                        onPressed: canSave ? _save : null,
                        child: _saving
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(isEvent ? l10n.smartSaveEvent : l10n.smartSave, textAlign: TextAlign.center),
                      ),
                      const SizedBox(height: 6),
                      Row(children: [
                        Expanded(
                          child: OutlinedButton(
                            key: const Key('smartEditDetails'),
                            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                            onPressed: _saving ? null : () => Navigator.of(context).pop(SmartPreviewEditDetails(_form)),
                            child: Text(l10n.smartEditDetails, textAlign: TextAlign.center),
                          ),
                        ),
                        PopupMenuButton<String>(
                          key: const Key('smartMore'),
                          tooltip: l10n.smartMoreOptions,
                          enabled: !_saving,
                          icon: const Icon(Icons.more_vert),
                          onSelected: (v) {
                            switch (v) {
                              case 'event':
                                _edit(() {
                                  // Events don't carry a call line: numbers go back into the title.
                                  _form
                                    ..setCall(false)
                                    ..destination = SmartDestination.event;
                                  _title.text = _form.title;
                                });
                              case 'call':
                                _edit(() {
                                  _form.setCall(!_form.isCall);
                                  _title.text = _form.title;
                                });
                              case 'task':
                                _edit(() => _form.destination = SmartDestination.task);
                              case 'text':
                                _saveTextOnly();
                            }
                          },
                          itemBuilder: (_) => [
                            if (!isEvent)
                              _item('smartCallTask', 'call', l10n.callTaskSwitch, selected: _form.isCall),
                            if (_eventsAllowed)
                              isEvent
                                  ? _item('smartSaveAsTask', 'task', l10n.smartSaveAsTask)
                                  : _item('smartSaveAsEvent', 'event', l10n.smartSaveAsEvent),
                            _item('smartSaveTextOnly', 'text', l10n.smartSaveTextOnly,
                                hint: l10n.smartSaveTextOnlyHint),
                          ],
                        ),
                      ]),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "You said", then the text as typed with the recognised parts
/// highlighted — so it's clear what was understood and what became the
/// title. Arabic text reads right to left whatever the interface language.
class _YouSaid extends StatelessWidget {
  const _YouSaid({required this.label, required this.text, required this.spans});
  final String label;
  final String text;
  final List<RecognizedSpan> spans;

  @override
  Widget build(BuildContext context) {
    final children = <TextSpan>[];
    var pos = 0;
    for (final s in spans) {
      if (s.start < pos || s.end > text.length) continue;
      if (s.start > pos) children.add(TextSpan(text: text.substring(pos, s.start)));
      children.add(TextSpan(
        text: text.substring(s.start, s.end),
        style: TextStyle(color: context.colors.accent, fontWeight: FontWeight.w600),
      ));
      pos = s.end;
    }
    if (pos < text.length) children.add(TextSpan(text: text.substring(pos)));
    return Column(
      key: const Key('smartOriginalText'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: context.colors.textSecondary)),
        const SizedBox(height: 2),
        Text.rich(
          TextSpan(
            style: DefaultTextStyle.of(context).style.copyWith(color: context.colors.textPrimary, fontSize: 14),
            children: children,
          ),
          textDirection: smartTextDirection(text),
          textAlign: TextAlign.start,
        ),
      ],
    );
  }
}

class _IssueLine extends StatelessWidget {
  const _IssueLine({super.key, required this.text, required this.blocking});
  final String text;
  final bool blocking;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(blocking ? Icons.error_outline : Icons.info_outline,
              size: 18, color: blocking ? Theme.of(context).colorScheme.error : context.colors.textSecondary),
          const SizedBox(width: 6),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
