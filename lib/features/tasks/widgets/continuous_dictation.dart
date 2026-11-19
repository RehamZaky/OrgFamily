// Bounded continuous listening for voice input. Google's recognizer is
// one-shot: it ends the session at the first pause (seen on Kareem's phone,
// 2026-11-18: Arabic stopped after about 4 s). So while the member is
// still talking, a new session is started each time one ends and the words
// of all sessions are joined — within the limits below.

import 'dart:async';

/// The limits of one voice input. Adjust [kDictationLimits] after testing
/// on the family phones.
class DictationLimits {
  const DictationLimits({
    this.silence = const Duration(seconds: 5),
    this.maxDuration = const Duration(seconds: 60),
    this.restartDelay = const Duration(milliseconds: 500),
    this.maxRestarts = 5,
    this.doneGrace = const Duration(milliseconds: 1500),
    this.finalGrace = const Duration(seconds: 1),
    this.speechLevelDb = 2.0,
  });

  /// Stops after this long without speech (from the start, too). Speech is
  /// a microphone level of at least [speechLevelDb] or new words — Google
  /// sends a new session's first words only after 2–3 s, so words alone
  /// would cut the member off mid-sentence (seen on Kareem's phone,
  /// 2026-11-19).
  final Duration silence;

  /// The microphone level (Android reports about -2 when quiet to 10 when
  /// loud) that counts as someone speaking.
  final double speechLevelDb;

  /// After voice input ends, how long the current session's final words
  /// are still accepted — they arrive just after the stop (seen on the
  /// phone: 0.15 s later) and would otherwise be lost.
  final Duration finalGrace;

  /// Stops after this long in total, however much is being said.
  final Duration maxDuration;

  /// The pause between one recognizer session ending and the next starting.
  final Duration restartDelay;

  /// At most this many sessions after the first.
  final int maxRestarts;

  /// After the recognizer stops listening, how long to wait for its final
  /// words ("done") before treating the session as ended anyway.
  final Duration doneGrace;
}

const kDictationLimits = DictationLimits();

/// Why a voice input ended.
enum DictationEnd {
  /// The member tapped stop.
  stopped,
  silence,
  maxDuration,
  maxRestarts,

  /// A session failed and couldn't be restarted.
  error,
  languageUnavailable,
  permissionDenied,
}

/// Starts one recognizer session; it reports words to [onResult]
/// (`isFinal` once its words are settled).
typedef StartDictationSession =
    Future<void> Function(void Function(String words, bool isFinal) onResult);

/// Runs one voice input across several recognizer sessions. The sheet
/// forwards the recognizer's status and errors to [sessionDone],
/// [sessionStoppedListening] and [sessionError]; this decides when to
/// restart and when to stop. Nothing restarts after [stop] or [dispose].
class ContinuousDictation {
  ContinuousDictation({
    required StartDictationSession startSession,
    required Future<void> Function() stopSession,
    required void Function(String text) onText,
    required void Function(DictationEnd end, {required bool heardWords}) onEnd,
    this.limits = kDictationLimits,
    void Function(String message)? log,
  }) : _log = log ?? _noLog,
       _startSession = startSession,
       _stopSession = stopSession,
       _onText = onText,
       _onEnd = onEnd;

  final DictationLimits limits;
  final void Function(String message) _log;
  static void _noLog(String _) {}
  final StartDictationSession _startSession;
  final Future<void> Function() _stopSession;
  final void Function(String text) _onText;
  final void Function(DictationEnd end, {required bool heardWords}) _onEnd;

  bool _active = false;
  bool _disposed = false;
  int _session = 0;
  int _restarts = 0;
  bool _sessionEnded = true;

  /// The recognizer has reported "listening" for the current session.
  /// Until then, "done"/"notListening" and passing errors belong to the
  /// previous session's reset and are ignored.
  bool _sessionListening = false;
  bool _sessionCommitted = true;
  String _partial = '';
  String _committed = '';

  Timer? _silenceTimer;
  Timer? _maxTimer;
  Timer? _restartTimer;
  Timer? _graceTimer;

  /// After the end: the session whose final words are still accepted,
  /// until [_closeTimer] (see [DictationLimits.finalGrace]).
  int? _closingSession;
  Timer? _closeTimer;

  bool get isActive => _active;

  /// Everything heard so far.
  String get text => _join(_committed, _sessionCommitted ? '' : _partial);

  Future<void> start() async {
    if (_active || _disposed) return;
    _active = true;
    _restarts = 0;
    _committed = '';
    _closeTimer?.cancel();
    _closingSession = null;
    _maxTimer = Timer(
      limits.maxDuration,
      () => _finish(DictationEnd.maxDuration),
    );
    _resetSilence();
    await _begin();
  }

  /// The member tapped stop: ends now, keeping the words heard so far.
  Future<void> stop() async => _finish(DictationEnd.stopped);

  /// The sheet closed: ends without reporting, and nothing can restart.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _closeTimer?.cancel();
    _closingSession = null;
    _finish(null);
  }

  /// The microphone level, in the recognizer's dB: speech keeps it going.
  void soundLevel(double db) {
    if (_active && db >= limits.speechLevelDb) _resetSilence();
  }

  /// The recognizer's "listening": the current session has started.
  void sessionListening() {
    _log('status listening (session $_session)');
    if (_active && !_sessionEnded) _sessionListening = true;
  }

  /// The recognizer's "done": the session's final words are in.
  void sessionDone() {
    _log(
      'status done (session $_session, active $_active, ended $_sessionEnded)',
    );
    if (_sessionListening) _endSession();
  }

  /// The recognizer's "notListening": "done" normally follows; if it
  /// doesn't within [DictationLimits.doneGrace], end the session anyway.
  void sessionStoppedListening() {
    _log(
      'status notListening (session $_session, active $_active, ended $_sessionEnded)',
    );
    if (!_active || _sessionEnded || !_sessionListening) return;
    final session = _session;
    _graceTimer?.cancel();
    _graceTimer = Timer(limits.doneGrace, () {
      if (session == _session) _endSession();
    });
  }

  void sessionError(String errorMsg) {
    _log('error $errorMsg (session $_session, active $_active)');
    if (!_active) return;
    if (errorMsg.startsWith('error_language')) {
      _finish(DictationEnd.languageUnavailable);
    } else if (errorMsg.contains('permission')) {
      _finish(DictationEnd.permissionDenied);
    } else if (_sessionListening) {
      _endSession(error: true);
    }
  }

  Future<void> _begin() async {
    final session = ++_session;
    _sessionEnded = false;
    _sessionListening = false;
    _sessionCommitted = false;
    _partial = '';
    _log('start session $session (restart $_restarts)');
    try {
      await _startSession((words, isFinal) => _result(session, words, isFinal));
      _log('session $session started');
    } catch (e) {
      _log('session $session failed to start: $e');
      if (session == _session) _finish(DictationEnd.error);
    }
  }

  void _result(int session, String words, bool isFinal) {
    _log(
      'result session $session/$_session final $isFinal words ${words.length}',
    );
    // Just after the end, the last session's words are still taken (see
    // [DictationLimits.finalGrace]); nothing else restarts or continues.
    final closing = !_active && session == _closingSession;
    // Late words from an earlier session, or after close: ignored, so
    // nothing is added twice.
    if ((!_active && !closing) || session != _session || _sessionCommitted) {
      return;
    }
    if (!closing && words.trim().isNotEmpty && words != _partial) {
      _resetSilence();
    }
    // A session's results each repeat all its words so far: replace, never
    // append.
    _partial = words;
    if (isFinal) _commit();
    _onText(text);
    if (closing) {
      if (isFinal) _endClosing();
      return;
    }
    // Final words end Google's session. Don't wait for "done": the plugin
    // sends it only after its own end-of-speech timer, which is cancelled
    // when speech resumes — seen on Kareem's phone (2026-11-18): the final
    // words came, "done" never did, and the silence limit stopped it.
    if (isFinal) _endSession();
  }

  void _endSession({bool error = false}) {
    if (!_active || _sessionEnded) return;
    _sessionEnded = true;
    _graceTimer?.cancel();
    _commit();
    if (_restarts >= limits.maxRestarts) {
      _finish(error && !_heard ? DictationEnd.error : DictationEnd.maxRestarts);
      return;
    }
    // Reset the recognizer now — after final words without "done" the
    // plugin still thinks it is listening and would refuse the next start.
    // Doing it here, not at the restart, lets its late status and error
    // callbacks arrive while no session is running, so they're ignored.
    unawaited(_stopSession().catchError((_) {}));
    _log(
      'session $_session ended${error ? ' (error)' : ''}; restart in ${limits.restartDelay.inMilliseconds} ms',
    );
    _restartTimer = Timer(limits.restartDelay, () {
      if (!_active) return;
      _restarts++;
      _begin();
    });
  }

  /// Keeps the session's words when it ends, even without final words.
  void _commit() {
    if (_sessionCommitted) return;
    _sessionCommitted = true;
    _committed = _join(_committed, _partial);
    _partial = '';
  }

  bool get _heard => text.isNotEmpty;

  void _resetSilence() {
    _silenceTimer?.cancel();
    _silenceTimer = Timer(limits.silence, () => _finish(DictationEnd.silence));
  }

  /// Ends the voice input; [end] null means closed without reporting.
  void _finish(DictationEnd? end) {
    if (!_active) return;
    _log(
      'finish ${end?.name ?? 'disposed'} (session $_session, restarts $_restarts)',
    );
    _active = false;
    for (final t in [_silenceTimer, _maxTimer, _restartTimer, _graceTimer]) {
      t?.cancel();
    }
    _sessionEnded = true;
    if (end == null || _sessionCommitted) {
      _commit();
      _session++; // Any result still on its way is from an old session now.
    } else {
      // Keep taking this session's final words for a moment.
      _closingSession = _session;
      _closeTimer?.cancel();
      _closeTimer = Timer(limits.finalGrace, _endClosing);
    }
    unawaited(_stopSession().catchError((_) {}));
    if (end != null) _onEnd(end, heardWords: _heard);
  }

  /// No more words for the ended session: keep what it had.
  void _endClosing() {
    _closeTimer?.cancel();
    if (_closingSession == null) return;
    _closingSession = null;
    _commit();
    _session++;
  }

  static String _join(String a, String b) {
    final x = a.trim(), y = b.trim();
    if (x.isEmpty) return y;
    if (y.isEmpty) return x;
    return '$x $y';
  }
}
