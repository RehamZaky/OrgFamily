import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/notifications/notification_service.dart';
import '../core/permissions/active_profile_provider.dart';
import '../core/permissions/family_permissions.dart';
import '../core/preferences/app_preferences.dart';
import '../core/theme/app_color_scheme.dart';
import '../core/widgets/banner_ad_widget.dart';
import '../data/backup/money_backup_providers.dart';
import '../data/providers.dart';
import '../features/budget/screens/money_overview_screen.dart';
import '../features/budget/widgets/add_transaction_sheet.dart';
import '../features/calendar/screens/calendar_screen.dart';
import '../features/dashboard/screens/home_screen.dart';
import '../features/family/providers/family_providers.dart';
import '../features/family/daily_responsibility_reminders.dart';
import '../features/family/screens/family_screen.dart';
import '../features/onboarding/screens/onboarding_screen.dart';
import '../features/quick_add/quick_add_sheet.dart';
import '../features/reminders/precise_reminders_coordinator.dart';
import '../features/settings/providers/reminder_providers.dart';
import '../features/shopping/screens/shopping_screen.dart';
import '../data/local/tables/sync_outbox_table.dart';
import '../features/tasks/domain/notification_prompt.dart';
import '../features/tasks/domain/reminder_recipient.dart';
import '../features/tasks/screens/tasks_screen.dart';
import '../features/tasks/widgets/quick_add_task_sheet.dart';
import '../l10n/app_localizations.dart';

class RootScaffold extends ConsumerStatefulWidget {
  const RootScaffold({super.key});

  @override
  ConsumerState<RootScaffold> createState() => _RootScaffoldState();
}

class _RootScaffoldState extends ConsumerState<RootScaffold>
    with WidgetsBindingObserver {
  int _index = 0;
  StreamSubscription<void>? _rejectionsSub;

  @override
  void initState() {
    super.initState();
    // The saved start tab is applied once, here — never on a rebuild, so
    // navigating elsewhere sticks. (StartTab's order matches the tabs. If
    // it's Money and this profile can't see finances, build() falls back
    // to Home without touching the saved choice.)
    _index = ref.read(startTabProvider).index;
    WidgetsBinding.instance.addObserver(this);
    // Starts/stops SyncEngine as sign-in/link state changes — fireImmediately
    // so a fresh app boot that's already linked resumes syncing right away,
    // not just at the moment recordLink itself runs. See
    // docs/architecture.md "Firestore sync".
    ref.listenManual(activeSyncProvider, (previous, next) {
      final sync = ref.read(syncEngineProvider);
      if (next != null) {
        sync.start(next.familyId, next.uid);
        _maybeBackUpMoney();
      } else {
        sync.stop();
      }
    }, fireImmediately: true);
    // P0 phase E: a change the cloud refused was kept and the family's
    // version restored — say so right away (details in Settings).
    _rejectionsSub = ref.read(syncEngineProvider).rejectionsRecorded.listen((_) {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.syncRejectedSnack)),
      );
    });
    // P0 security, a removed member's phone (FamilyProfile.removedAt):
    // - every time it's in that state (start-up included): cancel this
    //   family's event reminders — task reminders and the daily chores
    //   reminder follow their own providers, which then say "nobody";
    // - once, when an already-loaded family changes to removed: the notice.
    ref.listenManual(familyProfileStreamProvider, (previous, next) {
      final was = previous?.valueOrNull;
      final now = next.valueOrNull;
      if (!removedCleanupDue(was, now)) return;
      unawaited(ref.read(eventRepositoryProvider).resyncReminders());
      if (!removedNoticeDue(was, now) || !mounted) return;
      final l10n = AppLocalizations.of(context)!;
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.familyRemovedTitle),
          content: Text(l10n.familyRemovedBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(MaterialLocalizations.of(dialogContext).okButtonLabel),
            ),
          ],
        ),
      );
    }, fireImmediately: true);
    // P0 security: the Owner's phone fills in the creating account on
    // older tasks (TaskRepository.backfillCreators) whenever it starts
    // syncing as the Owner. A no-op once every task has one.
    ref.listenManual(taskAccountProvider, (previous, next) {
      if (next != null && next.isOwner && previous?.isOwner != true) {
        ref.read(taskRepositoryProvider).backfillCreators().catchError((Object e) {
          debugPrint('Task creator backfill failed: $e');
          return 0;
        });
      }
    }, fireImmediately: true);
    // Changes made while not syncing are still queued (held for review),
    // tagged with whoever was signed in — see SyncEngine.enqueueUpsert.
    ref.listenManual(authStateProvider, (previous, next) {
      ref.read(syncEngineProvider).setSignedInUid(next.valueOrNull?.uid);
      _updateActivityActor();
    }, fireImmediately: true);
    // The daily responsibilities reminder follows the acting profile, its
    // setting, its chores and the family's school days — any change (an
    // account or profile switch included) re-plans it from scratch.
    ref.listenManual(
      dailyReminderInputsProvider,
      (_, _) => ref.read(dailyResponsibilityRemindersProvider).replan(),
      fireImmediately: true,
    );
    // Event reminders on this phone follow whoever is acting's setting.
    ref.listenManual(
      phoneReminderPreferencesProvider.select((p) => p.eventMinutes),
      (previous, next) {
        if (previous != next) ref.read(eventRepositoryProvider).resyncReminders();
      },
    );
    // Task and event reminders follow changes pulled from other phones.
    // Task reminders also follow the person they're for (family assigned
    // reminders): changes pulled from other phones are reconciled one by
    // one; a full pass runs once this phone's person is known (start-up,
    // after a reboot) and whenever it changes (sign-in/out, another
    // account) — which also clears reminders that belonged to someone else.
    ref.read(syncEngineProvider).onRemoteApplied = (type, id) {
      if (type == SyncEntityType.event) {
        unawaited(ref.read(eventRepositoryProvider).reconcileReminder(id));
      }
      if (type != SyncEntityType.task) return;
      unawaited(ref
          .read(reminderReconcilerProvider)
          .reconcileTask(id)
          .then((_) => _maybePromptNotifications()));
    };
    ref.listenManual(taskReminderPersonProvider, (previous, next) {
      if (next is PersonUnknown || next == previous) return;
      // Event reminders too, now that this person's setting is known.
      unawaited(ref.read(eventRepositoryProvider).resyncReminders());
      unawaited(ref
          .read(reminderReconcilerProvider)
          .reconcileAll()
          .then((_) => _maybePromptNotifications()));
    }, fireImmediately: true);
    // Precise reminders: if access changed since reminders were last
    // scheduled (e.g. revoked while the app was closed — Android cancelled
    // its exact alarms), rebuild the future ones in the current mode.
    unawaited(_applyPreciseReminderChanges(reread: false));
    // Android refused a precise alarm (access turned off while running):
    // remember "off" and rebuild the rest inexact. Never asks for access.
    final notifications = ref.read(notificationServiceProvider);
    notifications.onExactAlarmsLost = () {
      if (mounted) unawaited(_applyPreciseReminderChanges(reread: false));
    };
    _notificationsForLoss = notifications;
    // Who family activity entries are credited to (see ActivityLog).
    ref.listenManual(actingMemberIdProvider, (_, _) => _updateActivityActor(),
        fireImmediately: true);
  }

  NotificationService? _notificationsForLoss;

  /// See [PreciseRemindersCoordinator.apply].
  Future<void> _applyPreciseReminderChanges({required bool reread}) =>
      ref.read(preciseRemindersProvider).apply(reread: reread);

  bool _prompting = false;

  /// The one-time "notifications are off" prompt (family assigned
  /// reminders): only in the foreground, only when this phone's person has
  /// task reminders that should ring here, and once per person per phone.
  Future<void> _maybePromptNotifications() async {
    if (_prompting || !mounted) return;
    final person = ref.read(taskReminderPersonProvider);
    final prefs = ref.read(appPreferencesProvider);
    final notifications = ref.read(notificationServiceProvider);
    _prompting = true;
    try {
      final show = await shouldPromptForNotifications(
        inForeground: WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed,
        person: person,
        alreadyShown: prefs.notificationPromptShown,
        ownUpcomingCount: ref.read(reminderReconcilerProvider).countOwnUpcoming,
        notificationsEnabled: notifications.notificationsEnabled,
      );
      if (!show || !mounted || person is! PersonMember) return;
      if (prefs.notificationPromptShown(person.memberId)) return;
      prefs.markNotificationPromptShown(person.memberId);
      final l10n = AppLocalizations.of(context)!;
      final open = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          key: const Key('notificationPrompt'),
          icon: const Icon(Icons.notifications_off_outlined),
          title: Text(l10n.notificationPromptTitle),
          content: Text(l10n.notificationPromptBody),
          actions: [
            TextButton(
              key: const Key('notificationPromptNotNow'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.notificationPromptNotNow),
            ),
            FilledButton(
              key: const Key('notificationPromptOpenSettings'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.notificationPromptOpenSettings),
            ),
          ],
        ),
      );
      if (open == true) await notifications.openNotificationSettings();
    } finally {
      _prompting = false;
    }
  }

  void _updateActivityActor() {
    ref.read(activityLogProvider).setActor(
          uid: ref.read(authStateProvider).valueOrNull?.uid,
          memberId: ref.read(actingMemberIdProvider),
        );
  }

  @override
  void dispose() {
    _notificationsForLoss?.onExactAlarmsLost = null;
    _rejectionsSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // A proxy for "reconnect" without a dedicated connectivity dependency —
    // Firestore's own listeners resume on their own, but a queued outbox
    // row's retry backoff can be sitting well past due if the app was
    // backgrounded for a while, so give it an immediate nudge on resume
    // rather than waiting for its scheduled retry.
    if (state == AppLifecycleState.resumed) {
      unawaited(_maybePromptNotifications());
      // Back from Settings: precise access may have been switched on or off.
      unawaited(_applyPreciseReminderChanges(reread: true));
      // A new day may have started — today's reminder text and the
      // 7-day plan move on with it.
      ref.read(dailyResponsibilityRemindersProvider).replan();
      final sync = ref.read(syncEngineProvider);
      unawaited(sync.drainNow());
      sync.reconnectNow();
      _maybeBackUpMoney();
    }
  }

  /// The automatic daily Money backup — the Owner's phone only, and only
  /// while syncing as them (see MoneyAutoBackup).
  void _maybeBackUpMoney() {
    final active = ref.read(activeSyncProvider);
    final ownerUid = ref
        .read(familyProfileStreamProvider)
        .valueOrNull
        ?.ownerUid;
    if (active == null || ownerUid != active.uid) return;
    unawaited(
      ref
          .read(moneyAutoBackupProvider)
          .runIfDue(familyId: active.familyId, uid: active.uid),
    );
  }

  Widget _buildScreen(int index) {
    return switch (index) {
      0 => HomeScreen(
        onViewTasks: () => setState(() => _index = 1),
        onViewEvents: () => setState(() => _index = 2),
        onViewLists: () => setState(() => _index = 3),
      ),
      1 => const TasksScreen(),
      2 => const CalendarScreen(),
      3 => const ShoppingScreen(),
      4 => const FamilyScreen(),
      _ => const MoneyOverviewScreen(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final membersAsync = ref.watch(familyMembersProvider);

    // While there's no family yet, show the onboarding flow full-screen —
    // it must not sit inside this Scaffold, or its own bottom nav bar and
    // "+" FAB bleed through underneath the onboarding UI.
    if (membersAsync.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if ((membersAsync.valueOrNull ?? []).isEmpty &&
        ref.watch(familyProfileStreamProvider).valueOrNull?.familyId != null) {
      // A restored cloud family (a member's new phone, see SignInScreen)
      // whose members haven't downloaded yet — not a fresh install, so
      // don't offer to create a new family while it arrives.
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(l10n.restoreFamilyChecking),
            ],
          ),
        ),
      );
    }
    if ((membersAsync.valueOrNull ?? []).isEmpty) {
      // Fresh install, no local family at all: show the intro slides
      // first. Sign-in (on a platform that supports it) and creating the
      // first Owner both happen at the end of that flow — see
      // OnboardingScreen's `_addYourself`.
      return const OnboardingScreen();
    }

    // Finances are Owner/Adult only — Child profiles never see the Money
    // tab. If the active profile switches to Child while it's open, fall
    // back to Home rather than leaving a Child looking at a screen it can
    // no longer navigate to.
    final canViewFinances = canPerform(
      ref.watch(activeRoleProvider),
      FamilyAction.viewFinances,
    );
    if (_index == 5 && !canViewFinances) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _index = 0);
      });
    }

    // Ads sit above the bottom nav on the browsing-heavy tabs — not on
    // Tasks/Lists, which are already dense with actionable content. Home
    // shows its own banner inline (just below Family Activity)
    // instead of pinned here.
    final showBanner = _index == 2 || _index == 4 || _index == 5;

    final navLabels = [
      l10n.navHome,
      l10n.navTasks,
      l10n.navCalendar,
      l10n.navLists,
      l10n.navFamily,
      if (canViewFinances) l10n.navBudget,
    ];

    List<Widget> navItems(double labelSize) {
      Widget item(int index, IconData icon, String label) => Expanded(
        child: _NavItem(
          icon: icon,
          label: label,
          selected: _index == index,
          fontSize: labelSize,
          onTap: () => setState(() => _index = index),
        ),
      );
      return [
        item(0, Icons.home_rounded, l10n.navHome),
        item(1, Icons.check_circle_outline, l10n.navTasks),
        item(2, Icons.calendar_today_outlined, l10n.navCalendar),
        item(3, Icons.checklist_rounded, l10n.navLists),
        item(4, Icons.people_alt_outlined, l10n.navFamily),
        if (canViewFinances)
          item(5, Icons.account_balance_wallet_outlined, l10n.navBudget),
      ];
    }

    return Scaffold(
      body: Column(
        children: [
          Expanded(child: _buildScreen(_index)),
          if (showBanner) const BannerAdWidget(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'root_quick_add',
        // On the Tasks tab, the global "+" jumps straight to Quick Task,
        // and on the Money tab it jumps straight to Add Transaction,
        // instead of the generic type-picker sheet, since that's the only
        // thing worth quick-adding from a screen already about that type.
        onPressed: () => switch (_index) {
          1 => showQuickAddTaskSheet(context),
          5 => showAddTransactionSheet(context),
          _ => showQuickAddSheet(context),
        },
        shape: const CircleBorder(),
        child: const Icon(Icons.add, size: 28),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: DecoratedBox(
        // Transparent in light; a hairline in dark, where the bar shares the
        // page background instead of standing out as its own surface.
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: context.colors.navDivider)),
        ),
        child: BottomAppBar(
          shape: const CircularNotchedRectangle(),
          notchMargin: 8,
          color: context.colors.navBackground,
          surfaceTintColor: Colors.transparent,
          // Tabs split into two equal-width halves around a gap the size of
          // the docked FAB, so the gap — and the FAB's notch — stays centered
          // whether Money is shown (3 + 3) or not (2 + 3). A single row with
          // a gap after the second tab put the FAB on top of Calendar.
          // Measured here, inside the bar: its real width and the text style
          // it actually applies, so the uniform label size really fits.
          child: LayoutBuilder(
            builder: (context, constraints) {
              final items = navItems(
                _NavItem.uniformLabelSize(
                  context,
                  navLabels,
                  itemWidth:
                      (constraints.maxWidth - _fabGapWidth) / navLabels.length,
                ),
              );
              final split = items.length ~/ 2;
              return Row(
                children: [
                  Expanded(child: Row(children: items.sublist(0, split))),
                  const SizedBox(width: _fabGapWidth),
                  Expanded(child: Row(children: items.sublist(split))),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Docked FAB diameter (56) plus `notchMargin` (8) on each side.
const double _fabGapWidth = 72;

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.fontSize,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final double fontSize;
  final VoidCallback onTap;

  static const _maxLabelSize = 11.0;
  static const _minLabelSize = 8.0;
  static const _horizontalPadding = 4.0;

  /// One label size for every tab: the largest that fits the longest
  /// label in [itemWidth]. Scaling each label separately (FittedBox) made
  /// a long one like "Calendar" visibly smaller than its neighbours.
  static double uniformLabelSize(
    BuildContext context,
    List<String> labels, {
    required double itemWidth,
  }) {
    // A little slack for rounding and the selected tab's bolder weight.
    final available = (itemWidth - _horizontalPadding) * 0.95;
    // Measure with the style the label actually renders in — the bottom
    // bar is a Material, which applies the theme's bodyMedium (letter
    // spacing included). Measuring a bare style here, outside that
    // Material, came out narrower than the real label, which then clipped.
    final style = (Theme.of(context).textTheme.bodyMedium ?? const TextStyle())
        .merge(
          const TextStyle(fontSize: _maxLabelSize, fontWeight: FontWeight.w600),
        );
    var widest = 0.0;
    for (final label in labels) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      if (painter.width > widest) widest = painter.width;
    }
    if (widest <= available) return _maxLabelSize;
    return (_maxLabelSize * available / widest).clamp(
      _minLabelSize,
      _maxLabelSize,
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? context.colors.accent
        : context.colors.textSecondary;
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: 4,
          horizontal: _horizontalPadding / 2,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.fade,
              style: TextStyle(
                color: color,
                fontSize: fontSize,
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
