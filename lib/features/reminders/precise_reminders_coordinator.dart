import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/preferences/app_preferences.dart';
import '../../data/providers.dart';
import '../family/daily_responsibility_reminders.dart';
import '../tasks/domain/precise_reminders.dart';

/// Keeps reminders in step with the phone's precise-alarm access
/// (docs/architecture/exact-alarm-reminders.md). Called by the app shell at
/// start-up, on resume, and when Android refuses a precise alarm. Only
/// reads the capability — it never asks for it (that's the *My reminders*
/// card's button alone).
class PreciseRemindersCoordinator {
  PreciseRemindersCoordinator(this._ref);

  final Ref _ref;
  bool _busy = false;
  bool _again = false;
  bool _reread = false;

  /// Re-schedules future task, event and daily reminders in the current
  /// mode — only when the capability actually changed (the first reading
  /// on an install is just recorded). [reread]: ask the phone again (on
  /// resume); at start-up `main()` has, and after a refused precise alarm
  /// `NotificationService` has already recorded "off". One at a time: a
  /// call while one runs is folded into one more round.
  Future<void> apply({required bool reread}) async {
    _reread |= reread;
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    try {
      do {
        _again = false;
        final rereadNow = _reread;
        _reread = false;
        final notifications = _ref.read(notificationServiceProvider);
        if (rereadNow) await notifications.refreshExactAlarmCapability();
        final prefs = _ref.read(appPreferencesProvider);
        await applyPreciseReminderChanges(
          now: notifications.exactAlarmsAllowed,
          lastKnown: prefs.preciseRemindersLastKnown,
          remember: (v) => prefs.preciseRemindersLastKnown = v,
          rescheduleAll: rescheduleAll,
        );
      } while (_again);
    } finally {
      _busy = false;
    }
  }

  /// Every future reminder this phone keeps, scheduled again with the same
  /// ids (so each replaces itself — no duplicates) in the current mode.
  Future<void> rescheduleAll() async {
    await _ref.read(reminderReconcilerProvider).reconcileAll();
    await _ref.read(eventRepositoryProvider).resyncReminders();
    await _ref.read(dailyResponsibilityRemindersProvider).replan();
  }
}

final preciseRemindersProvider = Provider<PreciseRemindersCoordinator>(PreciseRemindersCoordinator.new);
