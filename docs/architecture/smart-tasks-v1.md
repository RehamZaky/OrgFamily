# Smart Tasks V1

Status (2026-10-21): **Phase 1 implemented on `feature/smart-tasks-v1`,
not committed, awaiting review.** Phases 2–4 are designed below but not
approved for implementation. Branch base: `family-activity` (`d28476c`),
independent of Release A and the Money Lock.

Type or say a task in English or Arabic (including common Egyptian
expressions), check what was understood in an editable confirmation, and
save it as an ordinary task. **Offline and rule-based: no AI, LLM, cloud
NLP or paid API.** Manual task creation is unchanged.

## Decisions (2026-10-20)

| Topic | Decision |
|-------|----------|
| Call metadata | Separate `taskMeta` record per task (Phase 2), never extra fields on task documents |
| Appointments with a time | The existing calendar, as one event (Phase 3); in Phase 1 they're saved as tasks, and the confirmation says so |
| Dialer | `url_launcher`, `ACTION_DIAL` on tap only, no call permission (Phase 2) |
| Recurrence | Fixed first (Phase 4); **recurring Smart Tasks stay disabled until Phase 4's multi-device tests pass** |

## 1. Existing architecture this builds on (inspected)

- **Tasks** (`tasks_table.dart`):
  - date + optional time (`dueTimeMinutes`, null = date only);
  - recurrence none/daily/weekly/monthly;
  - reminder type, offset or custom time;
  - categories including shopping, finance and appointments.
- **`TaskRepository.addTask`**: one transaction with insert, outbox and
  `task.created` activity, then the reminder. Smart Tasks saves only
  through it, so sync, activity and notifications are reused unchanged.
- **Reminders** are keyed by task id and cancelled and rescheduled on every
  change.
- **Task sync** writes whole documents and decodes enums by name. So **no
  new task fields and no new enum values**: older apps would erase or fail
  on them.
- **The Calendar shows events only.** Events have no recurrence and use a
  phone-wide reminder.
- **No input normalisation** existed (`date_format_x.dart` formats
  output only); the parser brings its own.
- **Voice:** `speech_to_text` already fills the quick-add field; Smart add
  reads that same text.
- **Existing recurrence issues** (Phase 4):
  - a random id for each next occurrence, so two phones completing the
    same occurrence offline create two;
  - month-end overflow (Jan 31 → Mar 3).
- **Synced tasks** don't schedule reminders when they arrive (Phase 3 gate).

## 2. Phase 1 — what is implemented

### Parser (`lib/features/smart_tasks/parser/`, pure Dart)

`SmartTaskParser.parse(text, ParseContext)` → `SmartTaskDraft`.

- **Deterministic.** `ParseContext` carries the current moment and its
  time zone (`TZDateTime`). The parser never reads the device clock or
  zone; tests inject Tue 20 Oct 2026, 10:00, Africa/Cairo.
- **Normalisation** (`normalizer.dart`):
  - Arabic-Indic and Persian digits;
  - `أإآ→ا`, `ة→ه`, `ى→ي`; tatweel and diacritics removed;
  - every token keeps its span in the original text.
  - `و/ب/ل/ف` are split off only before a known word (`وفكرني` →
    `و فكرني`, but `بماما` and `بكرة` stay whole).
- **Lexicons** (`lexicon_en.dart`, `lexicon_ar.dart`) are data only.
- **Extractors** run in a fixed order (repeat → reminder → date → time →
  phone → kind). Each claims words, and the title is the original text
  minus the claimed date, time, reminder and repeat words.
- **Arabic words that are also everyday words** count as weekdays only
  after `يوم` or `كل`: `اتنين` two, `تلات` three, `أربع` four, `سبت`
  basket, `حد` someone. So `اشتري اتنين لبن` and `كلم حد` aren't dates.
- A bare number is a time only with a lead word ("at", `الساعة`), a
  marker, `H:MM` or a fraction (`ونص`), so "buy 5 apples" stays a quantity.

**Defined behaviour (never guessed):**

| Input | Rule |
|-------|------|
| Hour 1–12 without am/pm or part of day (`الساعة ٦`) | Blocking: choose 06:00 or 18:00. A part of the day said elsewhere settles it ("tomorrow morning at 8") |
| `12` without noon/midnight words | Blocking: 00:00 or 12:00 |
| Night hours (`٢ بالليل`) | Egyptian usage: 1–5 → early morning, 6–11 → evening |
| Part of day only (`الصبح`, "in the morning") | Blocking: pick a time |
| Bare weekday (`Friday`, `يوم الجمعة`) | Nearest one; today only if a stated time is still ahead, else next week |
| `next Friday`, `الجمعة الجاية` | First Friday strictly after today |
| Time with no date | Today if still ahead, else tomorrow (shown explicitly) |
| Numeric date `5/11` | Day/month |
| Day/month already past this year | Blocking; "use next year's date" offered, never applied silently |
| `yesterday`, `امبارح`, a past date | Blocking |
| `31/11` | Blocking (no such date) |
| "next week", `الأسبوع الجاي` | Blocking: pick a day |
| Two dates, or two times | Blocking: pick one |
| "15 minutes before" without a time | Blocking |
| Time inside the spring DST gap (Cairo: 24 Apr 2026, 00:00–00:59) | Blocking: pick another time |
| Time repeated at the autumn DST change (Cairo: 29 Oct 2026, 23:00–23:59) | Blocking: choose the first or second occurrence; the chosen instant is saved |
| Any repeat ("every Monday", `كل شهر يوم ٥`, "yearly") | Blocking until "Save once, without repeating" is ticked; Phase 1 never saves recurrence |
| Priority words ("urgent", "asap", "important", `ضروري`, `مستعجل`, `عاجل`, `مهم`; low: "not urgent", "whenever", `مش مستعجل`, `على مهلك`) | Taken out of the title and saved as the task's priority; the highest one said wins (`ضروري ومستعجل` → urgent); "low" only when nothing higher is said. `مهمة` is ignored (it also means "task") |
| Phone number | Warning: stays in the title (Call button in Phase 2) |
| Event wording with a time (`تمرين السباحة الساعة ٥`, "meeting at 3pm") | Suggested as a calendar event; an action (`حجز السباحة`, "book the dentist", "call about the meeting") stays a task |

### Confirmation (`lib/features/smart_tasks/ui/smart_task_preview_sheet.dart`)

- **Layout:** the editable title, then **You said** (the text as typed,
  recognised parts highlighted), then one wrapping line of chips: **date,
  time, reminder, priority** for a task; **date, start, end, reminder**
  for an event. Tapping a chip opens a short menu or a picker, and a chip
  that still needs an answer is shown in red. There's no separate Type
  control: task or event is chosen in the ⋮ menu, and the kind (call,
  shopping…) comes from the words and sets the category.
- **Actions:** a full-width **Save task** / **Save event** button, then
  **Edit details** and a ⋮ menu with **Save as event / Save as task** and
  **Save text only**. Action labels wrap instead of being cut off (tested
  at 360dp with text ×1.3 and ×2, English and Arabic).
- **Arabic text** (title and You said) is laid out right to left in any
  interface language; the sheet itself follows the interface.
- **Reminder row** shows the resolved moment, not "usual reminder". It uses
  the scheduler's own rules: `defaultTaskReminder` (Settings → Reminders
  → New tasks), then `taskNotificationAt`. For example "At 6:00 PM",
  "At 5:45 PM" with a 15-minute setting, "At 9:00 AM" for a date-only
  task, or "No reminder". For an event it shows the phone's event
  reminder setting (not editable here, as in the Calendar's own form).
- **Destination note:** "This will be saved in Tasks" or "This will be
  saved in the Calendar".
- **Task or event:** the parser suggests an event when the text names
  something that happens at a time (`تمرين`, `اجتماع`, meeting, class…)
  with a time or part of the day, and has no action word: booking or
  cancelling (`حجز`, `احجز`, book, reserve…), call, buy or pay. So `حجز
  السباحة اليوم` stays a task, while `تمرين السباحة اليوم الساعة ٥` is
  suggested as an event. The person can switch in the ⋮ menu. **Exactly one item is saved**: a task, or one event through
  `EventRepository.addEvent`, the Calendar's own path. Events aren't
  offered to profiles without the calendar permission.
- **Events:** a start time is required (there's no all-day event in the
  data model). The end time is optional, on the same day, and must be
  after the start.
- **Save is disabled while any blocking issue remains**; warnings never
  block.
- **Double submission:** Save is disabled while saving. The item id is
  generated once per confirmation, and every attempt checks for that id
  first, so a retry after a lost result never creates a second item. A
  failed save keeps the draft and the text and shows an error.
- **Save text only** (⋮ menu, never blocked): saves the words as typed
  as the title of a task due today, with the "New tasks" reminder. The
  menu says it drops the detected type, date, time, reminder, priority
  and repeat. **Edit details** opens the full task form (title, date,
  priority, person) or, for an event, the Calendar's event form (title,
  start, category).
- Kind → existing category: shopping→shopping, payment→finance,
  appointment→appointments, call and general→other. For events,
  appointment→appointment, otherwise other.

**Needs separate work (not built):**
- **All-day events:** no field exists. It needs a schema and sync field
  (or an agreed convention), all-day reminder behaviour and calendar
  display.
- **End time display:** `endAt` is stored and synced, but the Calendar
  doesn't show it, and its event form has no end field. Edit details on
  an event therefore drops the end time.
- **Per-event reminders:** events use the phone-wide event reminder.

### Entry

**Smart add** in the quick-add task sheet parses the field's text,
whether typed or dictated through the existing microphone. Cancelling
returns with the text intact. Saving closes quick-add.

### Recognised examples (reference: Tue 20 Oct 2026, 10:00, Cairo)

| Input | Result |
|-------|--------|
| `اشتري لبن بكرة الساعة ٦ مساءً` | Shopping · "اشتري لبن" · Wed 21 Oct · 18:00 |
| `اتصل بماما يوم الجمعة الساعة ٨ وفكرني قبلها بربع ساعة` | Call · "اتصل بماما" · Fri 23 Oct · **08:00 or 20:00 (must choose)** · 15 min before |
| `Pay electricity bill every month on the 5th` | Payment · Thu 5 Nov · monthly recognised, **saved once after acknowledgement** |
| `Call Ahmed 01001234567 tomorrow 17:30, remind me 1 hour before` | Call · number kept in title · Wed 21 Oct · 17:30 · 60 min before |
| `ادفع الإيجار يوم ٥ الشهر الجاي` | Payment · Thu 5 Nov |
| `الساعة ٥ ونص المغرب اتصل بخالتي` | Call · 17:30 |
| `مقابلة يوم الاتنين الصبح` | Appointment · Mon 26 Oct · **time needed** |
| `اشتري اتنين لبن` | Shopping · no date (two, not Monday) |
| `call dad at 23:30 on 29/10` | **Which 23:30?** (clocks go back that night) |

## 3. Phases 2–4 (not approved yet; gates before each)

- **Phase 2 — structured call actions:** `taskMeta` (local
  `task_smart_meta` + `families/{fid}/taskMeta/{taskId}`), its sync
  adapter, additive rules, and the dialer via `url_launcher`. **Before
  starting**, a revised design must cover:
  - safe Drift schema merging with Release A (schema 21/22 with
    idempotent ensure steps);
  - compatibility of an appended `SyncEntityType` with older databases
    and apps;
  - metadata ownership, orphan cleanup and deletion permissions.
- **Phase 3 — calendar and reminders:** appointments as one calendar
  event, never a task and an event together. **Before starting**: how
  synced tasks schedule, update and cancel reminders without duplicates.
- **Phase 4 — recurrence:**
  - a monthly anchor day with clamping (Jan 31 → Feb 28/29, keeping
    31 for March);
  - deterministic occurrence ids, idempotent create and conflict
    handling;
  - only then are recurring Smart Tasks enabled.
  **Before starting**: multi-device tests proving the occurrence sync and
  offline conflict behaviour.

## 4. Limitations of Phase 1

- Rule-based coverage: unusual phrasing simply stays in the title as a
  general task. The confirmation always shows what was understood.
- No recurrence saved, no Call button, no calendar events (Phases 2–4).
- Voice uses the phone's speech recognizer through `speech_to_text`.
  Depending on the phone and language it may need a network connection;
  the recognition of the text itself is always offline.
- Restore detection, Money and Firestore are untouched; no schema, rules,
  sync or dependency changes.

## 5. Tests

`test/smart_tasks/`:
- golden EN (187) and AR/Egyptian (157) cases against the fixed clock;
- normaliser;
- DST (Cairo 2026 gap and overlap);
- determinism;
- confirmation rules (form);
- 10 widget tests: AM/PM choice, double tap, failed save, lost result,
  recurrence acknowledgement, warnings, plain fallback, cancel, quick-add
  path with dictated text, Arabic UI.

Mutation checks (each makes tests fail): guessing AM, dropping the
recurrence acknowledgement, skipping the id check, removing the saving
guard, not blocking a repeated DST time.
