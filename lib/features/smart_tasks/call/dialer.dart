import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/app_localizations.dart';
import 'call_task.dart';

/// Opens the phone's own dialer — never places a call (Android
/// `ACTION_DIAL` via a `tel:` link, no `CALL_PHONE` permission). A null
/// number opens it empty, so the person types one or picks a contact there.
abstract class Dialer {
  /// Whether the dialer could be opened.
  Future<bool> open(String? number);
}

class SystemDialer implements Dialer {
  const SystemDialer();

  @override
  Future<bool> open(String? number) async {
    try {
      return await launchUrl(Uri(scheme: 'tel', path: number ?? ''));
    } catch (_) {
      return false;
    }
  }
}

final dialerProvider = Provider<Dialer>((ref) => const SystemDialer());

/// Opens the dialer for a call task: with its number, empty when it has
/// none, and after the person picks one when it has several (never a
/// silent first choice). Shows "Can't open the phone app" if that fails.
Future<void> startCall(BuildContext context, WidgetRef ref, List<String> numbers) async {
  final l10n = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.maybeOf(context);
  String? number;
  if (numbers.length == 1) {
    number = numbers.single;
  } else if (numbers.length > 1) {
    number = await pickNumber(context, numbers);
    if (number == null) return; // picker dismissed
  }
  final ok = await ref.read(dialerProvider).open(number);
  if (!ok) messenger?.showSnackBar(SnackBar(content: Text(l10n.callCantOpenDialer)));
}

/// A short list of the task's numbers; null when dismissed.
Future<String?> pickNumber(BuildContext context, List<String> numbers) {
  final l10n = AppLocalizations.of(context)!;
  return showModalBottomSheet<String>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Column(
        key: const Key('callNumberPicker'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(l10n.callPickNumber, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          ),
          for (final n in numbers)
            ListTile(
              key: Key('callNumber_$n'),
              leading: const Icon(Icons.call_outlined),
              title: Text(CallTask.display(n), textDirection: TextDirection.ltr),
              onTap: () => Navigator.of(sheetContext).pop(n),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}
