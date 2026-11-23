import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/database.dart';
import '../../data/providers.dart';
import '../../features/calendar/domain/event_access.dart';
import '../../features/family/providers/family_providers.dart';
import '../../features/tasks/domain/task_access.dart';
import '../../features/tasks/domain/task_status_calculator.dart';
import '../../l10n/app_localizations.dart';
import '../utils/enum_display.dart';
import 'active_profile_provider.dart';
import 'family_permissions.dart';

/// Checks [action] against whoever the app is currently "acting as" and,
/// if denied, shows a snackbar and returns false — for use as a guard
/// (`confirmDismiss`, before a save/delete `onTap`) so the UI stops before
/// anything happens, rather than letting the repository throw after an
/// optimistic UI change (like a swipe-to-dismiss animation) already ran.
bool checkPermission(BuildContext context, WidgetRef ref, FamilyAction action) {
  if (_readOnly(context, ref)) return false;
  final role = ref.read(activeRoleProvider);
  if (canPerform(role, action)) return true;
  final l10n = AppLocalizations.of(context)!;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(l10n.permissionDenied(role.labelIn(context)))),
  );
  return false;
}

/// Whether the acting profile and the signed-in account may change
/// [task]'s content — the same rule TaskRepository and firestore.rules
/// enforce (see [canEditTask]).
bool taskEditAllowed(WidgetRef ref, Task task) {
  final members = ref.read(familyMembersProvider).valueOrNull ?? const <FamilyMember>[];
  return canEditTask(
    task,
    role: ref.read(activeRoleProvider),
    actingMemberId: ref.read(actingMemberIdProvider),
    account: ref.read(taskAccountProvider),
    assigneeLinkedUid: members.where((m) => m.id == task.assigneeId).firstOrNull?.linkedUid,
  );
}

/// [taskEditAllowed] as a guard: shows why and returns false when denied.
bool checkTaskEdit(BuildContext context, WidgetRef ref, Task task) {
  if (_readOnly(context, ref)) return false;
  if (taskEditAllowed(ref, task)) return true;
  _deny(context, AppLocalizations.of(context)!.taskEditNotAllowed);
  return false;
}

/// Delete (or restore): the creator or the Owner, by profile and by
/// account (see [canDeleteTask], [accountMayDeleteTask]).
bool checkTaskDelete(BuildContext context, WidgetRef ref, Task task) {
  if (_readOnly(context, ref)) return false;
  final ok = canDeleteTask(task, ref.read(activeRoleProvider), ref.read(actingMemberIdProvider)) &&
      accountMayDeleteTask(task, ref.read(taskAccountProvider));
  if (ok) return true;
  _deny(context, AppLocalizations.of(context)!.taskDeleteNotAllowed);
  return false;
}

/// Whether the signed-in account may change or delete [event]: its
/// creator or the Owner — the rule EventRepository and firestore.rules
/// enforce (see [accountMayChangeEvent]).
bool eventChangeAllowed(WidgetRef ref, Event event) =>
    accountMayChangeEvent(event, ref.read(taskAccountProvider));

/// [eventChangeAllowed] as a guard (save, delete, swipe): shows why and
/// returns false when denied.
bool checkEventChange(BuildContext context, WidgetRef ref, Event event) {
  if (_readOnly(context, ref)) return false;
  if (eventChangeAllowed(ref, event)) return true;
  _deny(context, AppLocalizations.of(context)!.eventChangeNotAllowed);
  return false;
}

void _deny(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

/// A removed member's phone keeps a read-only copy: refuse and say why.
bool _readOnly(BuildContext context, WidgetRef ref) {
  if (!ref.read(familyReadOnlyProvider)) return false;
  _deny(context, AppLocalizations.of(context)!.familyReadOnlyCopy);
  return true;
}

/// For actions with no permission of their own (e.g. the overdue bulk
/// actions, which check each task): refuses on a removed member's
/// read-only copy, saying why.
bool checkFamilyWritable(BuildContext context, WidgetRef ref) => !_readOnly(context, ref);
