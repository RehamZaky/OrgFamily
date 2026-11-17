import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'app/app.dart';
import 'core/ads/ad_config.dart';
import 'core/auth/auth_config.dart';
import 'core/notifications/boot_detector.dart';
import 'core/preferences/app_preferences.dart';
import 'data/providers.dart';
import 'features/family/providers/family_providers.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (isFirebaseAuthSupportedPlatform) {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  }
  if (isMobileAdsSupportedPlatform) await MobileAds.instance.initialize();
  // Saved preferences are read before the first frame, so the app opens
  // straight in the chosen theme and language.
  final preferences = await AppPreferences.load();
  final container = ProviderContainer(
    overrides: [appPreferencesProvider.overrideWithValue(preferences)],
  );
  final pick = await loadPersistedActiveMember();
  container.read(activeMemberIdProvider.notifier).state = pick.memberId;
  container.read(activeMemberPickUidProvider.notifier).state = pick.uid;
  await container.read(notificationServiceProvider).init();
  // Precise reminders: read before anything is scheduled this run.
  await container.read(notificationServiceProvider).refreshExactAlarmCapability();
  // Task reminders are reconciled by RootScaffold on every start, once
  // this phone's person is known (family assigned reminders).
  if (await hasRebootedSinceLastCheck()) {
    await container.read(eventRepositoryProvider).resyncReminders();
  }
  await container.read(shoppingRepositoryProvider).seedDefaultCategoriesIfEmpty();
  runApp(UncontrolledProviderScope(container: container, child: const OrgFamilyApp()));
}
