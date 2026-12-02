/// The id of the Call button on call-task reminders (Smart Tasks Phase 2).
const callNotificationActionId = 'call';

/// Decides what a notification tap means, so the rules are unit-testable
/// without the plugin: a tap on the body opens the item (`type:id`
/// payload); a tap on the Call action of a task reminder starts a call for
/// that task.
///
/// The same Call response is handled once: the plugin can deliver it both
/// through the live callback and as the app's launch details, and a person
/// can tap twice before the notification goes away.
///
/// A Call that arrives before [onCall] is set — on a cold start the plugin
/// delivers it while `main()` is still initialising, before the app shell
/// exists — is kept and handed over as soon as [onCall] is set, rather than
/// being counted as handled and lost. It's kept in memory only (gone with
/// the process) and for at most [pendingTtl], so a stale Call can never fire
/// on some unrelated later hand-over.
class NotificationRouter {
  NotificationRouter({
    DateTime Function()? clock,
    this.window = const Duration(seconds: 5),
    this.pendingTtl = const Duration(seconds: 30),
  }) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final Duration window;

  /// How long an early Call waits for the app shell before it's dropped.
  final Duration pendingTtl;
  final _handled = <String, DateTime>{};

  void Function(String type, String id)? onOpen;

  void Function(String taskId)? _onCall;
  String? _pendingCall;
  DateTime? _pendingSince;

  void Function(String taskId)? get onCall => _onCall;

  /// Setting the handler delivers a Call that arrived before it (if it's
  /// still fresh).
  set onCall(void Function(String taskId)? handler) {
    _onCall = handler;
    final pending = _pendingCall;
    final since = _pendingSince;
    if (handler != null && pending != null && since != null) {
      _pendingCall = null;
      _pendingSince = null;
      if (_clock().difference(since) <= pendingTtl) handler(pending);
    }
  }

  void route({required int? notificationId, required String? payload, required String? actionId}) {
    if (payload == null) return;
    final i = payload.indexOf(':');
    if (i < 0) return;
    final type = payload.substring(0, i);
    final id = payload.substring(i + 1);
    if (actionId == callNotificationActionId) {
      if (type != 'task') return;
      final key = '${notificationId ?? id}:$actionId';
      final now = _clock();
      final last = _handled[key];
      if (last != null && now.difference(last) < window) return;
      _handled[key] = now;
      final handler = _onCall;
      if (handler == null) {
        // Too early (cold start): keep it for when the app shell is ready.
        _pendingCall = id;
        _pendingSince = now;
        return;
      }
      handler(id);
      return;
    }
    onOpen?.call(type, id);
  }
}
