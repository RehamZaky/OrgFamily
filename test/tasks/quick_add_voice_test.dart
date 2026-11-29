import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/core/preferences/app_preferences.dart';
import 'package:org_family/data/local/database.dart';
import 'package:org_family/data/providers.dart';
import 'package:org_family/data/sync/sync_engine.dart';
import 'package:org_family/features/tasks/widgets/quick_add_task_sheet.dart';
import 'package:org_family/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
// The recognizer's platform side, replaced by a fake.
// ignore: depend_on_referenced_packages
import 'package:speech_to_text_platform_interface/speech_to_text_platform_interface.dart';

import '../fakes/fake_auth_repository.dart';
import '../fakes/fake_notification_service.dart';

class _FakeSpeech extends SpeechToTextPlatform {
  int sessions = 0;

  @override
  Future<bool> initialize({debugLogging = false, List<SpeechConfigOption>? options}) async => true;

  @override
  Future<bool> listen(
      {String? localeId,
      partialResults = true,
      onDevice = false,
      int listenMode = 0,
      sampleRate = 0,
      SpeechListenOptions? options}) async {
    sessions++;
    return true;
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> cancel() async {}

  @override
  Future<List<dynamic>> locales() async => const [];

  /// The recognizer's settled words for the running session.
  void say(String words) => onTextRecognition!(jsonEncode({
        'alternates': [
          {'recognizedWords': words, 'confidence': 0.9}
        ],
        'resultType': 2,
      }));
}

/// The plugin's shared object keeps the platform callbacks of its first
/// initialisation, so every test uses the same fake.
final speech = _FakeSpeech();

/// A screen with an "open" button that shows the quick add sheet.
Future<void> _pumpHome(WidgetTester tester) async {
    SpeechToTextPlatform.instance = speech;
    speech.sessions = 0;
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = await tester.runAsync(AppPreferences.load);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appPreferencesProvider.overrideWithValue(prefs!),
        databaseProvider.overrideWithValue(db),
        syncEngineProvider.overrideWithValue(SyncEngine.inert(db)),
        notificationServiceProvider.overrideWithValue(FakeNotificationService()),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showQuickAddTaskSheet(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
}

/// Unmounts and lets the database streams' closing timers run.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('speaking again after stop adds to the text instead of replacing it', (tester) async {
    await _pumpHome(tester);
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final title = find.byType(TextField).first;
    String text() => tester.widget<TextField>(title).controller!.text;
    await tester.enterText(title, 'Call mum');
    await tester.pump();

    Future<void> dictate(String words) async {
      await tester.tap(find.byKey(const Key('quickAddVoice')));
      await tester.pump(const Duration(milliseconds: 100));
      speech.onStatus!('listening');
      speech.say(words);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(const Key('voiceListeningStop')));
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
    }

    await dictate('buy milk');
    expect(text(), 'Call mum buy milk');
    await dictate('and bread');
    expect(text(), 'Call mum buy milk and bread');
    await _close(tester);
  });

  testWidgets('the x removes only the spoken words and ends voice input', (tester) async {
    await _pumpHome(tester);
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final title = find.byType(TextField).first;
    String text() => tester.widget<TextField>(title).controller!.text;
    final clear = find.byKey(const Key('quickAddClear'));

    await tester.enterText(title, 'Call mum');
    await tester.pump();
    expect(clear, findsNothing, reason: 'typed words only');

    Future<void> speak(String words) async {
      await tester.tap(find.byKey(const Key('quickAddVoice')));
      await tester.pump(const Duration(milliseconds: 100));
      speech.onStatus!('listening');
      speech.say(words);
      await tester.pump(const Duration(milliseconds: 100));
    }

    Future<void> stop() async {
      await tester.tap(find.byKey(const Key('voiceListeningStop')));
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
    }

    // Removed while still listening: listening ends, nothing comes back.
    await speak('buy milk');
    expect(text(), 'Call mum buy milk');
    await tester.tap(clear);
    await tester.pump(const Duration(milliseconds: 100));
    expect(text(), 'Call mum');
    expect(clear, findsNothing);
    expect(find.byKey(const Key('quickAddVoice')), findsOneWidget, reason: 'listening ended');
    final sessions = speech.sessions;
    speech.say('buy milk');
    await tester.pump(const Duration(seconds: 3));
    expect(text(), 'Call mum', reason: 'late words are ignored');
    expect(speech.sessions, sessions, reason: 'no new session');

    // Two voice inputs, then typing: only the spoken words go.
    await speak('buy milk');
    await stop();
    await speak('and bread');
    await stop();
    await tester.enterText(title, '${text()} tomorrow');
    await tester.pump();
    await tester.tap(clear);
    await tester.pumpAndSettle();
    expect(text(), 'Call mum tomorrow');
    expect(clear, findsNothing);
    await _close(tester);
  });

  testWidgets('voice input still hears the recognizer when quick add is opened again', (tester) async {
    await _pumpHome(tester);

    // First sheet: opened and closed again.
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('quickAddVoice')), findsNothing);

    // Second sheet: dictate. (No pumpAndSettle: the listening bar blinks.)
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quickAddVoice')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(speech.sessions, 1);
    expect(find.byKey(const Key('quickAddSmart')), findsNothing, reason: 'hidden while listening');

    // The recognizer ends its session without words: dictation must hear it
    // and start the next one.
    speech.onStatus!('listening');
    await tester.pump();
    speech.onStatus!('doneNoResult');
    await tester.pump(const Duration(milliseconds: 700));
    expect(speech.sessions, 2);

    await tester.tap(find.byKey(const Key('voiceListeningStop')));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('quickAddSmart')), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(speech.sessions, 2, reason: 'nothing restarts after stop');
    await _close(tester);
  });
}
