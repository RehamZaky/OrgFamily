# Smart Tasks Phase 2 — Call actions

Status (2026-10-22): **approved and implemented on `feature/smart-tasks-v1`,
not committed — awaiting review.** Automated tests pass; not yet tested on
a real phone (needs separate approval). Builds on Phase 1 (`c341f46`).

**Hard limits:** no Drift migration, no Firestore rules change, no
`taskMeta` collection, no change to sync, family permissions, or existing
Tasks / Home / reminder behaviour except as listed here. One new
dependency: `url_launcher`. Calendar improvements stay a separate
enhancement.

## Goal

A **call task** — "Call Ahmed tomorrow at 5", `كلم ماما بكرة الساعة ٦` —
gets a **Call** button on its reminder notification. Tapping Call opens
the phone's dialer, filled in with the saved number if there is one,
empty otherwise (the person types a number or picks a contact in the
phone's own dialer). Tapping the notification body still opens the task.
**The app never places a call** and asks for no call or contacts
permission. A Call button on the task's detail screen is a convenience.

## 1. What counts as a call task

A task is a call task when **either**:

- **its notes contain a call line** (section 2) — the explicit marker,
  written by Smart add for call tasks, by the "Call task" switch, or kept
  when a call task is renamed (section 3); **or**
- **its title's action word is a call verb**, using the parser's existing
  call words (`call`, `phone`, `ring`, `dial`, `اتصل`, `كلم`, `رن`,
  `اتكلم`…). The earliest action word wins, as in Phase 1, so "pay the
  bill and call the bank" is a payment.

**A phone number alone never makes a call task.** "Pay the plumber
01001234567" stays a payment; "buy 2 bottles 01001234567" stays shopping.
(This differs from Phase 1's preview, where a number with no action word
suggested "call"; Phase 2 drops that fallback.)

Worked out whenever it's needed (when the task is shown, when its
reminder is scheduled, when Call is tapped), so nothing new is stored.

## 2. The call line in the task's notes

The existing `description` (notes) field holds one recognisable line:

```
📞 Call: 0100 123 4567
📞 Call: 0100 123 4567, 0122 765 4321
📞 Call
```

- Recognised by the **📞 at the start of a line**, whatever language
  follows (Arabic interface writes `📞 اتصال: …`). Only the first such line
  counts.
- **Never overwrites notes:** the line is added on its own line after any
  existing notes. Other notes are never changed or reordered.
- **No duplicates:** a number already on the call line (compared after
  normalising — Arabic digits, spaces, dashes, `+20` vs `0`) isn't added
  again. A second number is appended to the same line.
- **Without a number** the line is just `📞 Call` — it still marks the
  task as a call task (explicit selection, section 3).
- Older app versions show it as ordinary note text. If someone deletes
  the line by hand, that's an explicit "not a call any more".

## 3. Explicit Call selection and title edits (no schema)

The call line **is** the explicit selection; it lives in notes, so it
survives any title edit.

- **Smart add:** a task recognised as a call (or switched to Call in the
  ⋮ menu — new item **Call task** ✓) is saved with a call line. A typed
  number moves from the title into that line, so "Call Ahmed
  01001234567" becomes title "Call Ahmed" + notes `📞 Call: 0100 123 4567`.
- **Task detail screen:** a **Call task** switch adds or removes the call
  line (removing it never touches other notes).
- **Renaming safely:** when a task that is a call task *only because of
  its title* (no call line yet — e.g. one typed before Phase 2) is saved
  with a new title that no longer reads as a call, the save adds `📞 Call`
  so the call behaviour isn't silently lost. A task that was never a call
  task gains nothing.
- **Quick add "Add task"** (not Smart add): unchanged; the title rule
  still makes "Call mom" a call task, and the rename rule above protects
  it later.

## 4. Numbers used for dialling

From the call line first, then the title (for tasks like "Call Ahmed
01001234567" typed by hand). One shared detector (the parser's rules):
8–15 digits, `+20`, Egyptian mobiles split by spaces or dashes, Arabic
digits. Never dates (`21/10/2026`), times, amounts (`1500 جنيه`) or codes
under 8 digits. Normalised for dialling: digits `0–9`, `+` kept,
separators removed. Two or more numbers: the detail screen offers a
short picker. The notification Call action shows the same picker when
there are several — it never silently picks the first.

## 5. Notification Call action (the priority)

**How (Android):** call-task reminders get one action button, **Call**,
defined with `flutter_local_notifications` 22.3.0 as
`AndroidNotificationAction('call', <localised "Call">,
showsUserInterface: true, cancelNotification: true)`.

- **Title:** a call task's reminder reads **"📞 Call Ahmed"**, so it is
  recognisable even collapsed or grouped (never a second 📞; only the
  notification text — the stored task title is unchanged). Other reminders
  are unchanged.
- **Body tap:** unchanged — opens the task (`task:<id>` payload). Only the
  separate **Call** action opens the dialer; calling is deliberately not
  one-tap from the collapsed notification.
- **Call tap:** the plugin opens OrgFamily's activity with action id
  `call`. Before anything else the app **reloads the task from its local
  database** and checks (`decideCallAction`):
  - deleted or not on this phone → "This task no longer exists";
  - the signed-in account refused by the family (`CloudAccess.notMember`)
    → "This reminder is from a family this account can't open", nothing
    opened;
  - no longer a call task → the task opens instead;
  - otherwise → the dialer: `tel:<number>`, an empty `tel:`, or the
    picker first when there are several. The task screen isn't opened.
  A number added later (even on another phone and synced) is used.
- **App in the background:** handled by the plugin's
  `onDidReceiveNotificationResponse` (`actionId == 'call'`).
- **App terminated:** the tap cold-starts the app;
  `getNotificationAppLaunchDetails()` returns the response with
  `actionId == 'call'`, and the dialer opens right after the first frame
  (the existing `handlePendingLaunch` path, extended).
- **Duplicates:** `cancelNotification: true` removes the notification
  after the tap; in addition, one handled response per notification id
  within 5 seconds (covers the launch-details and live-callback paths
  both firing, and double taps).
- **Which reminders:** a task's due reminder and its "still not done"
  follow-up get the Call action when the task is a call task **at
  scheduling time**. Every local edit already reschedules, so adding or
  removing the call line updates it. Event and responsibility reminders
  are unchanged.
- **Label language:** the interface language when the reminder was
  scheduled.

### Android checks and limitations

- **No new permissions.** Reminders already use `POST_NOTIFICATIONS`
  (asked when scheduling, as today); action buttons need nothing more.
  `ACTION_DIAL` needs no `CALL_PHONE`. No contacts permission.
- **The app shows briefly before the dialer.** Android 12+ forbids
  starting an activity from a notification's broadcast receiver
  ("notification trampoline"), so a background-only action can't open the
  dialer. The supported route, `showsUserInterface: true`, brings
  OrgFamily to the front, then the dialer opens on top (about a second
  on a cold start, with the splash). Pressing back from the dialer returns
  to OrgFamily. Opening the dialer with no app in between would need the
  reminders posted natively instead of through the plugin — a large,
  separate change, not proposed.
- **PendingIntents:** the plugin creates them with `FLAG_IMMUTABLE` and
  `FLAG_UPDATE_CURRENT`, request codes per notification id × action — no
  clash with the body tap. `MainActivity` is `singleTop`, so a background
  tap reuses the running app.
- **Reminders scheduled before this update** have no Call button until
  they're rescheduled (any edit, a phone restart, or the app's existing
  reboot resync).
- **Changes synced from another phone** don't reschedule this phone's
  reminders (existing behaviour, Phase 3 topic). A task marked as a call
  elsewhere gets its Call button here after the next local reschedule;
  the Call button on the task screen works immediately.
- **Android 11+:** a `<queries>` entry for the `tel` scheme is added to
  the manifest so the dialer can be found. With no dialer app (some
  tablets), the app shows "Can't open the phone app".
- **iOS:** this app ships for Android; notification actions on iOS would
  need categories registered at start-up and aren't included. iOS keeps
  today's behaviour (tap opens the task).
- **Force stop** (Settings → Force stop) still cancels all reminders until
  they're rescheduled, as today.

## 6. Task screen Call button (convenience)

Decided: **only on the task screen** (the edit screen a task opens to) —
no icons in the Tasks list or on Home. Under the title: a **Call task**
switch (fixed on while the title starts with a call word) and, for call
tasks, **Call** / **Call 0100 123 4567**. Number present → dialer filled
in; none → empty dialer; two or more → a "Which number?" picker first
(never a silent first choice; dismissing it opens nothing).

## 7. Unchanged

Task fields, sync, Firestore rules, family permissions (anyone who can
see a task can use Call; nothing new is shared — notes were already
visible to them), Tasks and Home layouts,
reminder timing, event and responsibility reminders.

## 8. Verification

### Automated (done — `flutter test`, no device)

- `test/smart_tasks/call_task_test.dart` (26): English/Arabic call verbs;
  payment, shopping, general and number-only tasks are not calls; phone
  extraction (Arabic/Persian digits, `+20`, spaces/dashes, two numbers;
  no dates, times, amounts, short codes); taking numbers out of titles;
  the call line appended / extended / not duplicated / removed with other
  notes intact.
- `test/smart_tasks/call_notification_test.dart` (17): body tap vs Call
  action; event and responsibility taps unchanged; the same Call twice
  within 5 s (launch details + live callback, double tap) handled once;
  the Android action definition (`showsUserInterface`,
  `cancelNotification`); which reminders get Call (verb, line, not a
  number alone; rescheduled on edit and on restart resync); stale
  reminders (deleted task, no longer a call, refused account, local-only
  family).
- `test/smart_tasks/call_widgets_test.dart` (16): task screen Call with
  one number / none / two (picker; dismissed picker opens nothing) / no
  dialer; the switch; title edits (rename keeps call, existing line kept,
  non-call gains nothing, switched off really stops); Smart add saves
  `📞 Call` / `📞 اتصال: …`, and the ⋮ **Call task** toggle moves numbers
  out of and back into the title.
- Five deliberate breakages are each caught: a number alone counting as a
  call, no duplicate guard, silently dialling the first number, no account
  check, no rename protection.

Automated tests **cannot** show a real Android notification, press its
button, or open a real dialer: the plugin and the dialer are replaced by
fakes. Those need the device checks below.

### On a real Android phone (not done — needs separate approval)

Guarded against calls in progress; nothing is ever dialled.

1. A call task with a number, reminder two minutes ahead. **App in the
   background:** tap **Call** → OrgFamily shows briefly, then the dialer
   with the number; close it without calling. Tap the body of a second
   reminder → the task opens.
2. Same, **app closed** (swiped away / process ended): **Call** cold-starts
   the app and the dialer opens once (not twice).
3. **Locked screen:** tap **Call** on the lock screen → Android asks to
   unlock first (the action opens an activity), then the dialer opens.
   Expected limitation: no dialer over the lock screen.
4. A call task **without a number** → the dialer opens **empty** (the
   empty `tel:` link is only verified on a device).
5. **Two numbers** → the picker, then the dialer with the chosen one.
6. A non-call task with a number → its reminder has **no** Call button.
7. Delete a call task, then tap Call on its old notification → "This task
   no longer exists".
8. Delete all test tasks.

### Device results (Kareem's phone, OPPO CPH2687, ColorOS / Android 16, 2026-10-22)

In-place update (same id, certificate, version code); data, session and
sync intact before and after. No call was ever placed.

| Check | Result |
|---|---|
| Call — app in background, one number | ✅ dialer opened in about 1 s with the number; the task screen was not opened; the notification was removed |
| Call — app in background, two numbers | ✅ "Which number?" picker, then the dialer with the **chosen** (second) number |
| Call — app in background, no number | ✅ empty dialer |
| **Call — app closed (one number, and two numbers)** | ❌ **FAIL**: the app starts on Home; no picker, no dialer, no message, no error in the log, no dialer start attempted. Reproduced 3 times |
| Body tap — app closed | ✅ the task opened |
| Non-call task with a number | ✅ no Call action (no expand arrow) |
| Deleted task | ✅ deleting the task removes its notification immediately. A task deleted on *another* phone while its reminder shows here can't be produced on one device — automated only |
| Locked screen | ⚠️ not testable: ColorOS doesn't show OrgFamily reminders on the lock screen |
| Account switching | ⏭ skipped on Kareem's phone by decision (no sign-out, no credentials); automated only (`decideCallAction` refuses `CloudAccess.notMember`) |

**Closed-app defect — found and fixed (2026-10-25).** A diagnostic build
(2002, sanitised trace) showed the cause: on a cold start the plugin
delivers the Call tap through the live callback while `main()` is still
initialising, before the app shell registers its handler. The router
counted it as handled with no handler, so the launch-details copy 250 ms
later was dropped as a duplicate. **Fix:** `NotificationRouter` keeps an
early Call pending (in memory, at most 30 s) and delivers it once when the
handler is registered; the later copy is the real duplicate. Regression
tests reproduce the exact sequence (and fail on the old code).

Verified on the phone with build 2003 (fix + trace):

| Check | Result |
|---|---|
| Call — app closed, one number | ✅ trace: `pending` → `pendingDelivered` → `CallDial` → dialer `ok=true`; launch copy `duplicateDropped`; dialer opened once with the number |
| Body tap — app closed | ✅ the task opened; no Call routed |
| Ordinary launch | ✅ no notification response; nothing routed; no dialer |
| Call — app in background | ✅ dialer with the number in under 1 s |

Diagnostics removed afterwards; clean build 2004 built, not installed.
**Known limit:** on a cold start the family-membership check with
Firestore hasn't finished when the Call is handled (`access` reads "not
yet confirmed"), so only an already-known refusal blocks it — the same
point at which the app already shows the task list.

### Call button visibility (investigated 2026-10-25)

Android shows notification actions only when a notification is expanded;
apps can't make one start expanded. OrgFamily sets no group key — the
grouping seen is Android/ColorOS auto-grouping (`addAutoGroup` in the
system log; on Android 16 / ColorOS as few as two reminders were
grouped). Banners would show the button but need a high-importance channel
(excluded). Phase 2 therefore adds the 📞 title only; grouping, channels,
priority and timing are unchanged. Complete/Snooze actions are a possible
later enhancement.

### Existing Android / ColorOS behaviour (not changed in Phase 2)

- Reminders are inexact alarms: delivered up to about 10–15 minutes late,
  in batches (14:27 + 14:30 both at 14:30:23).
- Android auto-groups several OrgFamily reminders into one collapsed
  group; each reminder's Call button appears only after expanding it.
- The reminder channel has banners off on this phone (no pop-up).
- OrgFamily reminders aren't shown on the ColorOS lock screen.
- Google Phone needs two Back presses to close after opening with a number.

### Version code

Every build so far is `1.0.0+1` → arm64 version code **2001** (Flutter
split-per-ABI: ABI code × 1000 + build number). `adb install -r` accepts
the same version code, so testing works, but: builds can't be told apart
on the phone (`dumpsys`, crash reports, Firebase); app stores and device
managers refuse or ignore an "update" with the same code; and a later
release must stay above every code already installed. **Proposal** (not
applied): increase the build number for every build that goes onto a
phone — `flutter build apk --build-number=<n>` or `version: 1.0.0+<n>` —
starting at 2. Keep it below 1000 while using split-per-ABI APKs (codes
from 1000 up overlap other ABIs' ranges); before a Play Store release,
switch to app bundles or a `buildNumber × 10 + ABI` scheme.

## Changed files (uncommitted)

New: `lib/features/smart_tasks/call/{call_task,call_action,dialer}.dart`,
`lib/core/notifications/notification_router.dart`, three test files.
Changed: `notification_service.dart` (Call action, routing),
`task_repository.dart` (reminders carry Call for call tasks),
`app/app.dart` (handles Call), `task_form_screen.dart` (switch, button,
rename protection, `initialNotes`), Smart add (parser fallback removed,
call line, ⋮ toggle), `quick_add_task_sheet.dart` (passes the call line
to Edit details), `pubspec.yaml` (`url_launcher: 6.3.1`; resolves
`url_launcher_android` 6.3.30), `AndroidManifest.xml` (`<queries>` for
`tel`), strings (`call*` keys). The APK's permission list is identical to
the Phase 1 build — no `CALL_PHONE`, no contacts.

## Approval

Implemented after approval on 2026-10-22. No commit, push, merge or deploy
until the results are reviewed. No device testing without separate
approval.
