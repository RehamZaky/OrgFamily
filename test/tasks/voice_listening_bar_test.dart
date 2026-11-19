import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/core/utils/date_format_x.dart';
import 'package:org_family/features/tasks/widgets/quick_add_task_sheet.dart';
import 'package:org_family/features/tasks/widgets/voice_listening_bar.dart';
import 'package:org_family/l10n/app_localizations.dart';

void main() {
  test('time reads like a voice note: m:ss', () {
    expect(formatListeningTime(Duration.zero), '0:00');
    expect(formatListeningTime(const Duration(seconds: 7)), '0:07');
    expect(
      formatListeningTime(const Duration(seconds: 59, milliseconds: 900)),
      '0:59',
    );
    expect(
      formatListeningTime(const Duration(minutes: 1, seconds: 23)),
      '1:23',
    );
    expect(
      formatListeningTime(const Duration(minutes: 12, seconds: 5)),
      '12:05',
    );
  });

  Future<void> pumpBar(
    WidgetTester tester, {
    required Locale locale,
    Duration elapsed = Duration.zero,
    VoidCallback? onStop,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: VoiceListeningBar(
              elapsed: elapsed,
              level: 0.6,
              onStop: onStop ?? () {},
            ),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'shows the time, says "Listening…" to screen readers only, stop calls back',
    (tester) async {
      var stopped = 0;
      await pumpBar(
        tester,
        locale: const Locale('en'),
        elapsed: const Duration(seconds: 7),
        onStop: () => stopped++,
      );
      expect(find.text('0:07'), findsOneWidget);
      expect(
        find.text('Listening…'),
        findsNothing,
        reason: 'no room for it on screen',
      );
      expect(find.bySemanticsLabel(RegExp('Listening…')), findsOneWidget);
      await tester.tap(find.byKey(const Key('voiceListeningStop')));
      expect(stopped, 1);
    },
  );

  testWidgets(
    'Arabic: label translated, time still 0:07, fits on a narrow phone',
    (tester) async {
      await pumpBar(
        tester,
        locale: const Locale('ar'),
        elapsed: const Duration(seconds: 7),
      );
      expect(find.bySemanticsLabel(RegExp('جارٍ الاستماع…')), findsOneWidget);
      expect(find.text('0:07'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  group('voice language follows the app language', () {
    test('Arabic: Egyptian Arabic when the phone lists it', () {
      expect(matchSpeechLocale(['en-US', 'ar-SA', 'ar-EG'], 'ar'), 'ar-EG');
    });

    test('Arabic: another Arabic when Egyptian is not listed', () {
      expect(matchSpeechLocale(['en_US', 'ar_SA'], 'ar'), 'ar_SA');
    });

    test(
      'Arabic: still asks for Arabic when the phone lists none (offline packs only)',
      () {
        // Found on Kareem's phone: Arabic speech came out as English words.
        expect(matchSpeechLocale(['en-US'], 'ar'), 'ar-EG');
        expect(matchSpeechLocale([], 'ar'), 'ar-EG');
      },
    );

    test('English stays English', () {
      expect(matchSpeechLocale(['ar-EG', 'en-GB', 'en-US'], 'en'), 'en-US');
      expect(matchSpeechLocale(['ar-EG', 'en-GB'], 'en'), 'en-GB');
    });

    test(
      '"ar" never matches a language that merely starts with the letters',
      () {
        expect(matchSpeechLocale(['arn-CL'], 'ar'), 'ar-EG');
      },
    );
  });

  group('the date chip says Today / Tomorrow in the app language', () {
    tearDown(() => TimeFormatting.locale = null);

    test('Arabic', () {
      TimeFormatting.locale = 'ar';
      final now = DateTime.now();
      expect(now.relativeDay, 'اليوم');
      expect(now.add(const Duration(days: 1)).relativeDay, 'غدًا');
    });

    test('English, and English before the app has set a language', () {
      final now = DateTime.now();
      expect(now.relativeDay, 'Today');
      TimeFormatting.locale = 'en';
      expect(now.add(const Duration(days: 1)).relativeDay, 'Tomorrow');
    });
  });
}
