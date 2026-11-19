import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/features/tasks/widgets/continuous_dictation.dart';

/// A stand-in for Google's recognizer. Time is driven by `tester.pump`.
/// Every stand-in made in a test, closed when it ends (as the sheet does).
final _made = <_Recognizer>[];

/// A widget test that closes its voice inputs at the end, so no timer is
/// left behind.
void _test(String name, Future<void> Function(WidgetTester) body) =>
    testWidgets(name, (tester) async {
      try {
        await body(tester);
      } finally {
        for (final r in _made) {
          r.dictation.dispose();
        }
        _made.clear();
      }
    });

class _Recognizer {
  _Recognizer([this.limits = kDictationLimits, this.reportsListening = true]) {
    _made.add(this);
  }

  final DictationLimits limits;

  /// Reports "listening" as soon as a session starts, like the plugin.
  final bool reportsListening;
  final sessions = <void Function(String words, bool isFinal)>[];
  int stops = 0;
  final ends = <(DictationEnd, bool)>[];
  String text = '';

  late final ContinuousDictation dictation = ContinuousDictation(
    startSession: (onResult) async {
      sessions.add(onResult);
      if (reportsListening) dictation.sessionListening();
    },
    stopSession: () async => stops++,
    onText: (t) => text = t,
    onEnd: (end, {required heardWords}) => ends.add((end, heardWords)),
    limits: limits,
  );

  void say(String words, {bool isFinal = false}) =>
      sessions.last(words, isFinal);
}

const _ms = Duration(milliseconds: 1);

void main() {
  _test(
    'partial results are replaced, not appended; final words are kept once',
    (tester) async {
      final r = _Recognizer();
      await r.dictation.start();
      r.say('اشتري');
      r.say('اشتري خبز');
      r.say('اشتري خبز', isFinal: true);
      r.say('اشتري خبز', isFinal: true); // Android sometimes repeats it.
      expect(r.text, 'اشتري خبز');

      r.dictation.sessionDone(); // Google ended the session at a pause.
      await tester.pump(const Duration(milliseconds: 499));
      expect(r.sessions, hasLength(1), reason: 'waits the restart delay');
      await tester.pump(_ms);
      expect(r.sessions, hasLength(2));

      final first = r.sessions.first;
      r.say('بكرة');
      first('اشتري خبز اشتري خبز', true); // Late words from the old session.
      expect(r.text, 'اشتري خبز بكرة');
      r.say('بكرة الصبح', isFinal: true);
      expect(r.text, 'اشتري خبز بكرة الصبح');
      await r.dictation.stop();
    },
  );

  _test(
    'final words alone end the session: the recognizer is reset and the next '
    'session starts (no "done" needed — seen on the phone)',
    (tester) async {
      final r = _Recognizer();
      await r.dictation.start();
      r.say('اشتري خبز');
      r.say('اشتري خبز وبعدين لبن', isFinal: true); // ...and no status at all.
      expect(
        r.stops,
        1,
        reason: 'reset at once, so the plugin accepts a new start',
      );
      // The reset's own callbacks arrive during the gap: ignored.
      r.dictation.sessionStoppedListening();
      r.dictation.sessionDone();
      r.dictation.sessionError('error_client');
      await tester.pump(r.limits.restartDelay);
      expect(r.sessions, hasLength(2));
      expect(r.ends, isEmpty);
      r.say('بكرة');
      expect(r.text, 'اشتري خبز وبعدين لبن بكرة');
      await tester.pump(r.limits.doneGrace);
      expect(
        r.sessions,
        hasLength(2),
        reason: 'still in session 2, no extra restart',
      );
      await r.dictation.stop();
    },
  );

  _test('a late "done" before the new session reports listening is ignored', (
    tester,
  ) async {
    final r = _Recognizer(kDictationLimits, false);
    await r.dictation.start();
    r.dictation.sessionListening();
    r.say('buy', isFinal: true);
    await tester.pump(r.limits.restartDelay);
    expect(r.sessions, hasLength(2));
    r.dictation.sessionStoppedListening(); // The reset's, arriving late.
    r.dictation.sessionDone();
    r.dictation.sessionError('error_client');
    await tester.pump(r.limits.doneGrace + r.limits.restartDelay);
    expect(r.sessions, hasLength(2), reason: 'session 2 was not ended by them');
    r.dictation.sessionListening();
    r.say('bread');
    expect(r.text, 'buy bread');
    r.dictation.sessionDone(); // Now it is session 2's own "done".
    await tester.pump(r.limits.restartDelay);
    expect(r.sessions, hasLength(3));
    await r.dictation.stop();
  });

  _test('a session that ends without final words keeps what it heard', (
    tester,
  ) async {
    final r = _Recognizer();
    await r.dictation.start();
    r.say('buy bread');
    r.dictation.sessionStoppedListening(); // ...and "done" never comes.
    await tester.pump(r.limits.doneGrace + r.limits.restartDelay);
    expect(r.sessions, hasLength(2), reason: 'the next session started');
    r.say('tomorrow');
    expect(r.text, 'buy bread tomorrow');
    await r.dictation.stop();
  });

  group('silence', () {
    _test('nothing said: stops after the silence limit, nothing heard', (
      tester,
    ) async {
      final r = _Recognizer();
      await r.dictation.start();
      await tester.pump(r.limits.silence - _ms);
      expect(r.ends, isEmpty);
      await tester.pump(_ms);
      expect(r.ends, [(DictationEnd.silence, false)]);
      expect(r.stops, 1, reason: 'the microphone is released');
    });

    _test('new words keep it going; stops once they stop', (tester) async {
      final r = _Recognizer();
      await r.dictation.start();
      await tester.pump(const Duration(seconds: 2));
      r.say('buy');
      await tester.pump(const Duration(seconds: 2));
      r.say('buy bread');
      await tester.pump(r.limits.silence - _ms);
      expect(r.ends, isEmpty);
      r.say('buy bread'); // The same words again are not new speech.
      await tester.pump(_ms);
      expect(r.ends, [(DictationEnd.silence, true)]);
      expect(r.text, 'buy bread');
    });

    _test('silence counts across a restart gap too', (tester) async {
      final r = _Recognizer();
      await r.dictation.start();
      r.say('buy bread', isFinal: true);
      r.dictation.sessionDone();
      await tester.pump(r.limits.silence);
      expect(r.ends.single.$1, DictationEnd.silence);
      expect(
        r.sessions,
        hasLength(2),
        reason: 'restarted once, then the silence limit hit',
      );
    });
  });

  _test('stops at the maximum duration even while talking', (tester) async {
    final r = _Recognizer(const DictationLimits(maxRestarts: 1000));
    await r.dictation.start();
    var words = '';
    for (var s = 0; s < 58; s += 2) {
      words = '$words w$s'.trim();
      r.say(words);
      await tester.pump(const Duration(seconds: 2));
    }
    r.say('$words end');
    await tester.pump(const Duration(seconds: 1));
    expect(r.ends, isEmpty);
    await tester.pump(const Duration(seconds: 1));
    expect(r.ends, [(DictationEnd.maxDuration, true)]);
    expect(r.text, endsWith('end'), reason: 'keeps everything heard');
  });

  _test('at most 5 automatic restarts', (tester) async {
    final r = _Recognizer();
    await r.dictation.start();
    for (var i = 0; i < 5; i++) {
      r.say('part$i', isFinal: true);
      r.dictation.sessionDone();
      await tester.pump(r.limits.restartDelay);
    }
    expect(
      r.sessions,
      hasLength(6),
      reason: 'the first session and 5 restarts',
    );
    r.say('part5', isFinal: true);
    r.dictation.sessionDone();
    await tester.pump(const Duration(seconds: 5));
    expect(r.sessions, hasLength(6), reason: 'no 6th restart');
    expect(r.ends, [(DictationEnd.maxRestarts, true)]);
    expect(r.text, 'part0 part1 part2 part3 part4 part5');
  });

  _test('stop: ends at once, keeps the words, never restarts', (tester) async {
    final r = _Recognizer();
    await r.dictation.start();
    r.say('buy');
    await r.dictation.stop();
    expect(r.ends, [(DictationEnd.stopped, true)]);
    expect(r.stops, 1);
    expect(r.text, 'buy');

    // The recognizer's last callbacks arrive after the stop: its final
    // words replace the partial ones (kept, not added twice)...
    r.say('buy bread', isFinal: true);
    r.dictation.sessionDone();
    r.dictation.sessionError('error_no_match');
    r.dictation.soundLevel(9);
    expect(r.text, 'buy bread');
    // ...and nothing after that is taken, nothing restarts.
    r.say('buy bread buy bread', isFinal: true);
    await tester.pump(const Duration(seconds: 70));
    expect(r.sessions, hasLength(1));
    expect(r.ends, hasLength(1));
    expect(r.text, 'buy bread');
  });

  _test('after the end, final words are taken only for a moment', (
    tester,
  ) async {
    final r = _Recognizer();
    await r.dictation.start();
    r.say('buy');
    await r.dictation.stop();
    await tester.pump(r.limits.finalGrace);
    r.say('buy bread', isFinal: true); // Too late.
    expect(r.text, 'buy');
  });

  group('silence is measured by the voice, not only by words', () {
    _test('speaking while a new session has no words yet keeps it going '
        '(seen on the phone: it stopped mid-sentence at 12 s)', (tester) async {
      final r = _Recognizer();
      await r.dictation.start();
      r.say('اشتري خبز', isFinal: true);
      await tester.pump(r.limits.restartDelay);
      expect(r.sessions, hasLength(2));
      // Talking for 8 s; Google has sent no words for session 2 yet.
      for (var i = 0; i < 16; i++) {
        r.dictation.soundLevel(6);
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(r.ends, isEmpty);
      r.say('وبعدين لبن');
      expect(r.text, 'اشتري خبز وبعدين لبن');
      // Quiet now: background noise below the speech level.
      for (var i = 0; i < 10; i++) {
        r.dictation.soundLevel(r.limits.speechLevelDb - 0.5);
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(r.ends.single.$1, DictationEnd.silence);
    });

    _test("the last session's final words after the silence stop are kept", (
      tester,
    ) async {
      final r = _Recognizer();
      await r.dictation.start();
      r.say('اشتري خبز', isFinal: true);
      await tester.pump(r.limits.restartDelay);
      r.say('وبعدين');
      await tester.pump(r.limits.silence);
      expect(r.ends.single.$1, DictationEnd.silence);
      r.say('وبعدين لبن', isFinal: true); // 0.15 s later on the phone.
      expect(r.text, 'اشتري خبز وبعدين لبن');
      expect(r.sessions, hasLength(2));
    });
  });

  _test('a session ending at the same moment as stop does not restart', (
    tester,
  ) async {
    final r = _Recognizer();
    await r.dictation.start();
    r.say('buy', isFinal: true);
    r.dictation.sessionDone(); // Restart scheduled...
    await r.dictation.stop(); // ...then stop before it fires.
    await tester.pump(const Duration(seconds: 5));
    expect(r.sessions, hasLength(1));
    expect(r.ends, [(DictationEnd.stopped, true)]);
  });

  _test('sheet closed: nothing restarts or reports afterwards', (tester) async {
    final r = _Recognizer();
    await r.dictation.start();
    r.say('buy', isFinal: true);
    r.dictation.sessionDone(); // Restart scheduled...
    r.dictation.dispose(); // ...then the sheet closes.
    r.dictation.sessionStoppedListening();
    r.say('more');
    await tester.pump(const Duration(seconds: 70));
    expect(r.sessions, hasLength(1));
    expect(r.ends, isEmpty);
    expect(
      r.stops,
      greaterThanOrEqualTo(1),
      reason: 'the microphone is released',
    );
    await r.dictation.start();
    expect(r.sessions, hasLength(1), reason: 'cannot be started again either');
  });

  group('errors that retrying will not fix stop at once', () {
    for (final (msg, end) in [
      ('error_language_unavailable', DictationEnd.languageUnavailable),
      ('error_language_not_supported', DictationEnd.languageUnavailable),
      ('error_permission', DictationEnd.permissionDenied),
      ('error_insufficient_permissions', DictationEnd.permissionDenied),
    ]) {
      _test(msg, (tester) async {
        final r = _Recognizer();
        await r.dictation.start();
        r.dictation.sessionError(msg);
        r.dictation.sessionDone();
        await tester.pump(const Duration(seconds: 5));
        expect(r.ends, [(end, false)]);
        expect(r.sessions, hasLength(1));
      });
    }
  });

  _test('a passing error (no match) restarts within the limits', (
    tester,
  ) async {
    final r = _Recognizer();
    await r.dictation.start();
    r.say('buy');
    r.dictation.sessionError('error_no_match');
    await tester.pump(r.limits.restartDelay);
    expect(r.sessions, hasLength(2));
    expect(r.text, 'buy');
    await r.dictation.stop();
  });
}
