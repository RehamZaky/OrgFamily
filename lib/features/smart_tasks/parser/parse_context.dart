import 'package:timezone/timezone.dart' as tz;

/// A calendar date without a time or zone.
class LocalDate implements Comparable<LocalDate> {
  const LocalDate(this.year, this.month, this.day);

  factory LocalDate.of(DateTime d) => LocalDate(d.year, d.month, d.day);

  final int year;
  final int month;
  final int day;

  DateTime get _utc => DateTime.utc(year, month, day);

  /// 1 = Monday … 7 = Sunday, like [DateTime.weekday].
  int get weekday => _utc.weekday;

  LocalDate addDays(int days) => LocalDate.of(_utc.add(Duration(days: days)));

  /// Whether [year]/[month]/[day] is a real date (31 Nov is not).
  static bool isValid(int year, int month, int day) {
    if (month < 1 || month > 12 || day < 1) return false;
    return day <= daysInMonth(year, month);
  }

  static int daysInMonth(int year, int month) => DateTime.utc(year, month + 1, 0).day;

  @override
  int compareTo(LocalDate other) => _utc.compareTo(other._utc);

  bool isBefore(LocalDate other) => compareTo(other) < 0;
  bool isAfter(LocalDate other) => compareTo(other) > 0;

  @override
  bool operator ==(Object other) =>
      other is LocalDate && other.year == year && other.month == month && other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() =>
      '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
}

/// Everything the parser may know about "now". The parser never reads the
/// device clock or zone itself — callers pass them here, and tests inject
/// a fixed reference clock — so the same text and context always give the
/// same result.
class ParseContext {
  ParseContext({required this.now, this.languageHint});

  /// The current moment, in the zone used to interpret dates and times.
  final tz.TZDateTime now;

  /// `en` or `ar` (the app's language); only breaks ties, both languages are
  /// always recognised.
  final String? languageHint;

  tz.Location get location => now.location;
  LocalDate get today => LocalDate(now.year, now.month, now.day);
  int get nowMinutes => now.hour * 60 + now.minute;
}
