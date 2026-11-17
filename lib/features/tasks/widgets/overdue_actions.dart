import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/permissions/active_profile_provider.dart';
import '../../../core/permissions/permission_ui.dart';
import '../../../core/theme/app_color_scheme.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format_x.dart';
import '../../family/providers/family_providers.dart';
import '../../../data/local/database.dart';
import '../../../data/providers.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/overdue_bulk.dart';

/// The Overdue section's header (docs/architecture/overdue-tasks.md): tap
/// to show or hide the overdue tasks, and *Manage* for the bulk actions
/// over [tasks] — the overdue tasks in view (current tab, search and
/// filters). [count] is how many are in view; each action shows how many
/// it would change for the acting member.
class OverdueSectionHeader extends ConsumerStatefulWidget {
  const OverdueSectionHeader({
    super.key,
    required this.tasks,
    required this.expanded,
    required this.onToggle,
  });

  final List<Task> tasks;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  ConsumerState<OverdueSectionHeader> createState() => _OverdueSectionHeaderState();
}

class _OverdueSectionHeaderState extends ConsumerState<OverdueSectionHeader> {
  bool _busy = false;

  OverdueBulkCounts _counts() => OverdueBulkCounts.of(
        widget.tasks,
        role: ref.read(activeRoleProvider),
        memberId: ref.read(actingMemberIdProvider),
        now: DateTime.now(),
        account: ref.read(taskAccountProvider),
        linkedUids: {
          for (final m in ref.read(familyMembersProvider).valueOrNull ?? const <FamilyMember>[])
            if (m.linkedUid != null) m.id: m.linkedUid!,
        },
      );

  Future<void> _run(OverdueBulkAction action) async {
    if (_busy) return;
    // A removed member's read-only copy changes nothing (P0 security).
    if (!checkFamilyWritable(context, ref)) return;
    final l10n = AppLocalizations.of(context)!;
    final counts = _counts();
    if (counts.count(action) == 0) return;
    final ids = [for (final t in counts.eligible(action)) t.id];
    final role = ref.read(activeRoleProvider);
    final memberId = ref.read(actingMemberIdProvider);
    final repo = ref.read(taskRepositoryProvider);

    Future<OverdueBulkResult> Function()? job;
    switch (action) {
      case OverdueBulkAction.reschedule:
        final to = await showDialog<OverdueReschedule>(
          context: context,
          builder: (_) => _RescheduleOverdueDialog(counts: counts),
        );
        if (to != null) {
          job = () => repo.rescheduleOverdue(ids, to, actingRole: role, actingMemberId: memberId);
        }
      case OverdueBulkAction.removeDueDates:
        if (await _confirm(
          title: l10n.overdueRemoveDatesTitle,
          body: l10n.overdueRemoveDatesBody(ids.length),
          notes: _keptNotes(l10n, counts, action),
          action: l10n.overdueRemoveDatesAction,
          destructive: false,
        )) {
          job = () => repo.clearOverdueDueDates(ids, actingRole: role, actingMemberId: memberId);
        }
      case OverdueBulkAction.delete:
        if (await _confirm(
          title: l10n.overdueDeleteTitle,
          body: l10n.overdueDeleteBody(ids.length),
          notes: _keptNotes(l10n, counts, action),
          action: l10n.delete,
          destructive: true,
        )) {
          job = () => repo.deleteOverdue(ids, actingRole: role, actingMemberId: memberId);
        }
    }
    if (job == null || !mounted) return;

    setState(() => _busy = true);
    OverdueBulkResult? result;
    var stillOverdue = false;
    try {
      result = await job();
    } on ArgumentError {
      stillOverdue = true; // time moved on since the dialog; nothing saved
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    final message = stillOverdue ? l10n.overdueStillOverdue : _resultMessage(l10n, action, result!);
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  static List<String> _keptNotes(AppLocalizations l10n, OverdueBulkCounts c, OverdueBulkAction a) => [
        if (c.skipped(a, OverdueSkip.recurring) > 0) l10n.overdueKeptRecurring(c.skipped(a, OverdueSkip.recurring)),
        if (c.skipped(a, OverdueSkip.notAllowed) > 0) l10n.overdueKeptNotAllowed(c.skipped(a, OverdueSkip.notAllowed)),
      ];

  static String? _resultMessage(AppLocalizations l10n, OverdueBulkAction a, OverdueBulkResult r) {
    if (r.alreadyRunning) return null;
    final n = r.changed.length;
    final parts = [
      if (n == 0)
        l10n.overdueNothingChanged
      else
        switch (a) {
          OverdueBulkAction.reschedule => l10n.overdueDoneRescheduled(n),
          OverdueBulkAction.removeDueDates => l10n.overdueDoneUndated(n),
          OverdueBulkAction.delete => l10n.overdueDoneDeleted(n),
        },
      if (n > 0 && r.skippedTotal > 0) l10n.overdueDoneSkipped(r.skippedTotal),
      if (r.remindersKept > 0) l10n.overdueDoneRemindersKept(r.remindersKept),
      if (r.remindersFailed) l10n.overdueDoneRemindersFailed,
    ];
    return parts.join(' · ');
  }

  Future<bool> _confirm({
    required String title,
    required String body,
    required List<String> notes,
    required String action,
    required bool destructive,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(body),
            for (final n in notes) ...[
              const SizedBox(height: 8),
              Text(n, style: TextStyle(fontSize: 13, color: context.colors.textSecondary)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          FilledButton(
            key: const Key('overdueConfirm'),
            onPressed: () => Navigator.of(context).pop(true),
            style: destructive ? FilledButton.styleFrom(backgroundColor: AppColors.priorityHigh) : null,
            child: Text(action),
          ),
        ],
      ),
    );
    return ok == true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final danger = context.colors.danger;
    final counts = _counts();

    PopupMenuItem<OverdueBulkAction> item(OverdueBulkAction a, IconData icon, String label, Key key,
        {Color? color}) {
      final n = counts.count(a);
      final enabled = n > 0 && !_busy;
      final c = enabled ? color : context.colors.textSecondary.withValues(alpha: 0.5);
      return PopupMenuItem(
        key: key,
        value: a,
        enabled: enabled,
        child: Row(
          children: [
            Icon(icon, size: 20, color: c),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: TextStyle(color: c))),
            const SizedBox(width: 12),
            Text('$n', style: TextStyle(fontWeight: FontWeight.w700, color: c)),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 4),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              expanded: widget.expanded,
              label: widget.expanded ? l10n.overdueHide : l10n.overdueShow,
              excludeSemantics: true,
              child: InkWell(
                key: const Key('overdueHeader'),
                borderRadius: BorderRadius.circular(8),
                onTap: widget.onToggle,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
                  child: Row(
                    children: [
                      AnimatedRotation(
                        turns: widget.expanded ? 0 : -0.25 * Directionality.of(context).sign,
                        duration: const Duration(milliseconds: 150),
                        child: Icon(Icons.expand_more, size: 20, color: danger),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        l10n.overdue.toUpperCase(),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: danger,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        key: const Key('overdueCount'),
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                        decoration: BoxDecoration(
                          color: danger.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text('${widget.tasks.length}',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: danger)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else
            PopupMenuButton<OverdueBulkAction>(
              key: const Key('overdueManage'),
              tooltip: l10n.overdueManage,
              icon: Icon(Icons.more_horiz, color: danger),
              onSelected: _run,
              itemBuilder: (_) => [
                item(OverdueBulkAction.reschedule, Icons.event_repeat, l10n.overdueRescheduleAll,
                    const Key('overdueRescheduleAll')),
                item(OverdueBulkAction.removeDueDates, Icons.event_busy_outlined, l10n.overdueRemoveDueDates,
                    const Key('overdueRemoveDueDates')),
                // Last and set apart: it's the one that loses tasks.
                const PopupMenuDivider(),
                item(OverdueBulkAction.delete, Icons.delete_outline, l10n.overdueDeleteAll,
                    const Key('overdueDeleteAll'),
                    color: danger),
              ],
            ),
        ],
      ),
    );
  }
}

extension on TextDirection {
  /// The collapsed chevron points along the reading direction.
  double get sign => this == TextDirection.rtl ? -1 : 1;
}

/// *Reschedule all*: a day, then each task's own time or one time for all.
/// A passed fixed-time reminder is only switched to the due time if the
/// person ticks it (and is allowed to). Can't confirm a moment at which
/// some task would still be overdue.
class _RescheduleOverdueDialog extends StatefulWidget {
  const _RescheduleOverdueDialog({required this.counts});

  final OverdueBulkCounts counts;

  @override
  State<_RescheduleOverdueDialog> createState() => _RescheduleOverdueDialogState();
}

class _RescheduleOverdueDialogState extends State<_RescheduleOverdueDialog> {
  late DateTime _date;
  int? _timeMinutes;
  bool _switchReminders = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _date = DateTime(now.year, now.month, now.day + 1);
  }

  OverdueReschedule get _to => OverdueReschedule(
        date: _date,
        timeMinutes: _timeMinutes,
        switchPassedFixedReminders: _switchReminders,
      );

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final m = _timeMinutes ?? 9 * 60;
    final picked = await showTimePicker(context: context, initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60));
    if (picked != null) setState(() => _timeMinutes = picked.hour * 60 + picked.minute);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final c = widget.counts;
    final tasks = c.eligible(OverdueBulkAction.reschedule);
    final now = DateTime.now();
    final stillOverdue = tasks.any((t) => !rescheduledDeadline(t, _to).isAfter(now));
    final notAllowed = c.skipped(OverdueBulkAction.reschedule, OverdueSkip.notAllowed);
    final note = TextStyle(fontSize: 13, color: context.colors.textSecondary);

    return AlertDialog(
      title: Text(l10n.overdueRescheduleTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.overdueRescheduleBody(tasks.length)),
            const SizedBox(height: 8),
            ListTile(
              key: const Key('overdueRescheduleDate'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today_outlined),
              title: Text(l10n.labelDueDate),
              subtitle: Text(_date.fullDate),
              onTap: _pickDate,
            ),
            RadioGroup<bool>(
              groupValue: _timeMinutes != null,
              onChanged: (set) {
                if (set == true) {
                  _pickTime();
                } else {
                  setState(() => _timeMinutes = null);
                }
              },
              child: Column(
                children: [
                  RadioListTile<bool>(
                    key: const Key('overdueKeepTimes'),
                    contentPadding: EdgeInsets.zero,
                    value: false,
                    title: Text(l10n.overdueKeepEachTime),
                  ),
                  RadioListTile<bool>(
                    key: const Key('overdueSetTime'),
                    contentPadding: EdgeInsets.zero,
                    value: true,
                    title: Text(l10n.overdueSetTime),
                    subtitle: _timeMinutes == null ? null : Text(_timeMinutes!.timeOfDayLabel),
                    secondary: _timeMinutes == null
                        ? null
                        : IconButton(
                            key: const Key('overdueEditTime'),
                            icon: const Icon(Icons.schedule),
                            tooltip: l10n.overdueSetTime,
                            onPressed: _pickTime,
                          ),
                  ),
                ],
              ),
            ),
            if (c.passedFixedReminders > 0)
              CheckboxListTile(
                key: const Key('overdueSwitchReminders'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _switchReminders,
                onChanged: (v) => setState(() => _switchReminders = v ?? false),
                title: Text(l10n.overdueSwitchFixedReminders(c.passedFixedReminders), style: note),
              ),
            if (c.passedFixedReminderLocked > 0) ...[
              const SizedBox(height: 4),
              Text(l10n.overdueFixedRemindersLocked(c.passedFixedReminderLocked), style: note),
            ],
            if (notAllowed > 0) ...[
              const SizedBox(height: 4),
              Text(l10n.overdueKeptNotAllowed(notAllowed), style: note),
            ],
            if (stillOverdue) ...[
              const SizedBox(height: 8),
              Text(l10n.overdueStillOverdue,
                  key: const Key('overdueStillOverdue'),
                  style: TextStyle(fontSize: 13, color: context.colors.danger)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('overdueConfirm'),
          onPressed: stillOverdue ? null : () => Navigator.of(context).pop(_to),
          child: Text(l10n.overdueRescheduleAction),
        ),
      ],
    );
  }
}
