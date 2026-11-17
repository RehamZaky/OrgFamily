import 'dart:convert';

import 'package:drift/drift.dart';

import '../local/database.dart';
import '../local/tables/sync_outbox_table.dart';
import '../local/tables/tasks_table.dart';

/// A refused change as the person sees it — see `SyncRejections`.
class RejectedChange {
  RejectedChange(this.row)
      : fields = row.fieldsJson == null
            ? const {}
            : (jsonDecode(row.fieldsJson!) as Map).cast<String, Object?>();

  final SyncRejection row;

  /// The values this phone tried to upload.
  final Map<String, Object?> fields;

  int get id => row.id;
  SyncEntityType get type => row.entityType;

  /// A name to show: the item's title or name, when it has one.
  String? get label => (fields['title'] ?? fields['name']) as String?;

  /// Whether "Save as my own task" applies: a task with a title.
  bool get canSaveAsTask => type == SyncEntityType.task && (label?.trim().isNotEmpty ?? false);
}

/// The values of a refused task, ready for `TaskRepository.addTask` — a new
/// task owned by whoever saves it (so the cloud accepts it). Done/deleted
/// state and the original creator are deliberately not carried over.
class RejectedTaskDraft {
  RejectedTaskDraft.from(Map<String, Object?> f)
      : title = (f['title'] as String).trim(),
        description = f['description'] as String?,
        dueDate = _date(f['dueDate']),
        dueTimeMinutes = f['dueTimeMinutes'] as int?,
        priority = _enum(TaskPriority.values, f['priority'], TaskPriority.normal),
        category = _enum(TaskCategory.values, f['category'], TaskCategory.other),
        assigneeId = f['assigneeId'] as String?,
        recurrence = _enum(TaskRecurrence.values, f['recurrence'], TaskRecurrence.none),
        reminderType = _enum(TaskReminderType.values, f['reminderType'], TaskReminderType.dueTime),
        reminderOffsetMinutes = f['reminderOffsetMinutes'] as int?,
        reminderAt = _date(f['reminderAt']);

  final String title;
  final String? description;
  final DateTime? dueDate;
  final int? dueTimeMinutes;
  final TaskPriority priority;
  final TaskCategory category;
  final String? assigneeId;
  final TaskRecurrence recurrence;
  final TaskReminderType reminderType;
  final int? reminderOffsetMinutes;
  final DateTime? reminderAt;

  static DateTime? _date(Object? v) => v is String ? DateTime.tryParse(v)?.toLocal() : null;
  static T _enum<T extends Enum>(List<T> values, Object? name, T fallback) =>
      values.asNameMap()[name] ?? fallback;
}

/// Reads and resolves the "not accepted" list. Nothing here ever deletes a
/// record: resolving only marks it, so a refused change is never lost by
/// accident.
class SyncRejectionsRepository {
  SyncRejectionsRepository(this._db);

  final AppDatabase _db;

  Stream<List<RejectedChange>> watchOpen(String familyId) {
    return (_db.select(_db.syncRejections)
          ..where((r) => r.familyId.equals(familyId) & r.resolvedAt.isNull())
          ..orderBy([(r) => OrderingTerm.desc(r.rejectedAt)]))
        .watch()
        .map((rows) => rows.map(RejectedChange.new).toList());
  }

  Future<void> resolve(int id) {
    return (_db.update(_db.syncRejections)..where((r) => r.id.equals(id)))
        .write(SyncRejectionsCompanion(resolvedAt: Value(DateTime.now())));
  }
}
