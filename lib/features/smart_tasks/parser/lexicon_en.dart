// English vocabulary for the Smart Tasks parser. Data only — written in
// natural spelling; `Lexicon` normalises every entry once at load.

const enWeekdays = <String, int>{
  'monday': 1, 'mon': 1,
  'tuesday': 2, 'tue': 2, 'tues': 2,
  'wednesday': 3, 'wed': 3,
  'thursday': 4, 'thu': 4, 'thur': 4, 'thurs': 4,
  'friday': 5, 'fri': 5,
  'saturday': 6, 'sat': 6,
  'sunday': 7, 'sun': 7,
};

/// Only counted next to a day number ("5 May", "May 5"), so the verb "may"
/// and the like never turn into dates.
const enMonths = <String, int>{
  'january': 1, 'jan': 1, 'february': 2, 'feb': 2, 'march': 3, 'mar': 3,
  'april': 4, 'apr': 4, 'may': 5, 'june': 6, 'jun': 6, 'july': 7, 'jul': 7,
  'august': 8, 'aug': 8, 'september': 9, 'sep': 9, 'sept': 9,
  'october': 10, 'oct': 10, 'november': 11, 'nov': 11, 'december': 12, 'dec': 12,
};

/// Relative days: offset from today. "tonight" also implies [enTonight].
const enRelativeDays = <String, int>{
  'today': 0, 'tonight': 0, 'tomorrow': 1, 'tmrw': 1, 'tomorow': 1, 'tmr': 1,
  'day after tomorrow': 2, 'the day after tomorrow': 2,
  'yesterday': -1, 'day before yesterday': -2,
};
const enTonight = {'tonight'};

const enNext = {'next', 'coming', 'upcoming'};
const enThis = {'this'};
const enVagueDates = {'next week', 'this week', 'next month', 'this month', 'later', 'soon', 'someday'};

const enMorning = {'morning', 'in the morning', 'this morning'};
const enAfternoon = {'afternoon', 'in the afternoon', 'this afternoon'};
const enEvening = {'evening', 'in the evening', 'this evening'};
const enNight = {'night', 'at night', 'tonight'};
const enAm = {'am', 'a m'};
const enPm = {'pm', 'p m'};
const enNoonExact = {'noon', 'midday'};
const enMidnightExact = {'midnight'};

const enTimeLeads = {'at', 'around', 'by', 'about'};
const enHalfPast = {'half past'};
const enQuarterPast = {'quarter past', 'a quarter past'};
const enQuarterTo = {'quarter to', 'a quarter to', 'quarter till'};

const enReminderLeads = {
  'remind me', 'reminder', 'remind', 'alert me', 'notify me', 'with a reminder', 'set a reminder',
};
const enBefore = {'before', 'earlier', 'prior', 'ahead', 'beforehand', 'in advance'};

/// Unit words → minutes per unit.
const enDurationUnits = <String, int>{
  'minute': 1, 'minutes': 1, 'min': 1, 'mins': 1,
  'hour': 60, 'hours': 60, 'hr': 60, 'hrs': 60, 'h': 60,
  'day': 1440, 'days': 1440,
  'week': 10080, 'weeks': 10080,
};

/// Whole phrases → minutes.
const enDurationPhrases = <String, int>{
  'half an hour': 30, 'half hour': 30, 'a half hour': 30,
  'quarter of an hour': 15, 'a quarter of an hour': 15, 'quarter hour': 15, 'a quarter hour': 15,
  'an hour': 60, 'one hour': 60, 'a day': 1440, 'one day': 1440, 'a week': 10080, 'one week': 10080,
};

const enInDays = {'in', 'after'};

const enRecurrenceLeads = {'every', 'each'};
const enDaily = {'daily', 'everyday'};
const enWeekly = {'weekly'};
const enMonthly = {'monthly'};
const enUnsupportedRepeatWords = {
  'yearly', 'annually', 'biweekly', 'fortnightly', 'weekdays', 'weekends', 'hourly',
};

const enOrdinalSuffixes = {'st', 'nd', 'rd', 'th'};

/// Priority words. They're taken out of the title; the highest one said
/// wins ("important and urgent" → urgent).
const enPriority = <String, String>{
  'urgent': 'urgent', 'urgently': 'urgent', 'asap': 'urgent', 'as soon as possible': 'urgent',
  'right away': 'urgent', 'immediately': 'urgent', 'emergency': 'urgent', 'very urgent': 'urgent',
  'very important': 'urgent', 'top priority': 'urgent',
  'important': 'high', 'high priority': 'high', 'priority': 'high',
  'low priority': 'low', 'not urgent': 'low', 'not important': 'low', 'no rush': 'low',
  'whenever': 'low', 'when you can': 'low', 'when possible': 'low',
};

const enFillers = {'on', 'at', 'the', 'of', 'in', 'and', 'by', 'for', 'to', 'me'};

/// Action words per kind (whole words or phrases).
const enKinds = <String, String>{
  'call': 'call', 'phone': 'call', 'ring': 'call', 'dial': 'call',
  'buy': 'shopping', 'get': 'shopping', 'purchase': 'shopping',
  'shop': 'shopping', 'grocery': 'shopping', 'groceries': 'shopping',
  'pay': 'payment', 'bill': 'payment', 'rent': 'payment', 'installment': 'payment', 'fees': 'payment',
  'appointment': 'appointment', 'meeting': 'appointment', 'book': 'appointment',
  'booking': 'appointment', 'reservation': 'appointment', 'doctor': 'appointment',
  'dentist': 'appointment', 'visit': 'appointment', 'birthday': 'appointment',
  'party': 'appointment', 'interview': 'appointment',
  'class': 'appointment', 'lesson': 'appointment', 'practice': 'appointment', 'training': 'appointment',
  'lecture': 'appointment', 'exam': 'appointment', 'wedding': 'appointment', 'session': 'appointment',
};

/// Things that happen at a time (a calendar event when a time is given).
const enEventNouns = {
  'meeting', 'appointment', 'interview', 'party', 'birthday', 'class', 'lesson', 'practice',
  'training', 'lecture', 'exam', 'wedding', 'session', 'doctor', 'dentist', 'checkup',
};

/// Doing something about an event — booking it, cancelling it — is a task.
const enBookingWords = {
  'book', 'booking', 'reserve', 'reservation', 'schedule', 'reschedule', 'arrange', 'cancel', 'confirm',
};
