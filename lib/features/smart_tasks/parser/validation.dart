import 'package:timezone/timezone.dart' as tz;

import 'parse_context.dart';

enum LocalTimeStatus { normal, nonexistent, repeated }

/// How a wall-clock time on [date] exists in [location]: once (normal),
/// never (clocks jump forward over it), or twice (clocks go back). For a
/// repeated time [instants] holds both, earlier first.
({LocalTimeStatus status, List<tz.TZDateTime> instants}) checkLocalTime(
    tz.Location location, LocalDate date, int minutes) {
  final wall = DateTime.utc(date.year, date.month, date.day, minutes ~/ 60, minutes % 60)
      .millisecondsSinceEpoch;
  const day = Duration.millisecondsPerDay;
  int offsetAt(int ms) => location.timeZone(ms).offset.inMilliseconds;
  final offsets = {offsetAt(wall - day), offsetAt(wall), offsetAt(wall + day)};
  final valid = <int>{};
  for (final offset in offsets) {
    final instant = wall - offset;
    if (offsetAt(instant) == offset) valid.add(instant);
  }
  final instants = (valid.toList()..sort())
      .map((ms) => tz.TZDateTime.fromMillisecondsSinceEpoch(location, ms))
      .toList();
  final status = switch (instants.length) {
    0 => LocalTimeStatus.nonexistent,
    1 => LocalTimeStatus.normal,
    _ => LocalTimeStatus.repeated,
  };
  return (status: status, instants: instants);
}

/// The date a time with no date of its own refers to: today if it's still
/// ahead, otherwise tomorrow.
LocalDate implicitDateFor(int minutes, ParseContext ctx) =>
    minutes > ctx.nowMinutes ? ctx.today : ctx.today.addDays(1);

/// Whether [date] (at [minutes], if given) is before now.
bool isPast(LocalDate date, int? minutes, ParseContext ctx) {
  if (date.isBefore(ctx.today)) return true;
  if (date == ctx.today && minutes != null && minutes < ctx.nowMinutes) return true;
  return false;
}
