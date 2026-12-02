import 'package:flutter/material.dart';

import '../../../core/theme/app_color_scheme.dart';
import '../../../l10n/app_localizations.dart';

/// "0:07", "1:23": the elapsed listening time, like WhatsApp's voice note
/// timer. Always Latin digits, so it reads the same in both languages.
String formatListeningTime(Duration d) {
  final minutes = d.inMinutes;
  final seconds = d.inSeconds % 60;
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

/// Shown in the quick-add sheet while voice input is listening: a blinking
/// red mic, the elapsed time, a small level meter that follows the voice,
/// and a stop button. No "Listening…" word on screen — there's no room for
/// it beside "Add task" (it showed as "Li…"); screen readers still hear it.
class VoiceListeningBar extends StatefulWidget {
  const VoiceListeningBar({
    super.key,
    required this.elapsed,
    required this.level,
    required this.onStop,
  });

  final Duration elapsed;

  /// 0 (silence) to 1 (loud).
  final double level;
  final VoidCallback onStop;

  @override
  State<VoiceListeningBar> createState() => _VoiceListeningBarState();
}

class _VoiceListeningBarState extends State<VoiceListeningBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final red = context.colors.danger;
    return Semantics(
      container: true,
      label: l10n.quickAddTaskListening,
      child: Container(
        key: const Key('voiceListeningBar'),
        padding: const EdgeInsetsDirectional.only(start: 12, end: 4),
        height: 48,
        decoration: BoxDecoration(
          color: red.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            FadeTransition(
              opacity: Tween<double>(begin: 0.25, end: 1).animate(_blink),
              child: Icon(Icons.mic_rounded, color: red),
            ),
            const SizedBox(width: 6),
            Text(
              formatListeningTime(widget.elapsed),
              key: const Key('voiceListeningTime'),
              textDirection: TextDirection.ltr,
              style: TextStyle(
                color: red,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 10),
            _LevelMeter(level: widget.level, color: red),
            const Spacer(),
            IconButton(
              key: const Key('voiceListeningStop'),
              tooltip: l10n.quickAddTaskStopListening,
              onPressed: widget.onStop,
              icon: Icon(Icons.stop_circle_rounded, color: red, size: 30),
            ),
          ],
        ),
      ),
    );
  }
}

/// Five bars whose heights follow the voice level, middle bars tallest.
class _LevelMeter extends StatelessWidget {
  const _LevelMeter({required this.level, required this.color});

  final double level;
  final Color color;

  static const _shape = [0.5, 0.8, 1.0, 0.8, 0.5];

  @override
  Widget build(BuildContext context) {
    final l = level.clamp(0.0, 1.0);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final s in _shape)
          AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            margin: const EdgeInsets.symmetric(horizontal: 1.5),
            width: 3,
            height: 4 + 16 * s * l,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
      ],
    );
  }
}
