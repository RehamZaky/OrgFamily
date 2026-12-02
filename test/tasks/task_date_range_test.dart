import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/features/tasks/domain/task_date_range.dart';

void main() {
  final now = DateTime(2026, 11, 19, 14, 30);
  final today = DateTime(2026, 11, 19);

  group('a new task', () {
    test('cannot be dated before today', () {
      final r = taskDateRange(isNewTask: true, now: now);
      expect(r.first, today);
      expect(r.initial, today);
    });

    test('a date already in the past (e.g. Smart add) starts at today', () {
      final r = taskDateRange(isNewTask: true, current: DateTime(2026, 11, 18), now: now);
      expect(r.first, today);
      expect(r.initial, today, reason: 'the picker needs it within range');
    });

    test('a future date is kept', () {
      final r = taskDateRange(isNewTask: true, current: DateTime(2026, 12, 1), now: now);
      expect(r.initial, DateTime(2026, 12, 1));
    });
  });

  group('an existing task', () {
    test('can be moved up to a year back', () {
      final r = taskDateRange(isNewTask: false, current: DateTime(2026, 11, 18), now: now);
      expect(r.first, DateTime(2025, 11, 19));
      expect(r.initial, DateTime(2026, 11, 18), reason: 'its own past date is kept');
    });

    test('dated more than a year ago: still opens on its own date', () {
      final old = DateTime(2024, 5, 3);
      final r = taskDateRange(isNewTask: false, current: old, now: now);
      expect(r.first, old);
      expect(r.initial, old);
    });

    test('without a date: opens on today', () {
      final r = taskDateRange(isNewTask: false, now: now);
      expect(r.initial, today);
    });
  });

  test('up to three years ahead', () {
    final r = taskDateRange(isNewTask: true, current: DateTime(2035), now: now);
    expect(r.last, DateTime(2029, 11, 19));
    expect(r.initial, r.last);
  });
}
