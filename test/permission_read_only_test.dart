import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:org_family/core/permissions/active_profile_provider.dart';
import 'package:org_family/core/permissions/family_permissions.dart';
import 'package:org_family/data/local/tables/family_members_table.dart';
import 'package:org_family/core/permissions/permission_ui.dart';
import 'package:org_family/data/providers.dart';
import 'package:org_family/l10n/app_localizations.dart';

/// P0: a removed member's phone keeps a read-only copy — every guarded
/// action is refused with the reason, even ones its role would allow.
void main() {
  Future<bool?> tryAction(WidgetTester tester, {required bool readOnly}) async {
    bool? result;
    await tester.pumpWidget(ProviderScope(
      overrides: [
      familyReadOnlyProvider.overrideWithValue(readOnly),
      activeRoleProvider.overrideWithValue(FamilyRole.adult),
    ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () => result = checkPermission(context, ref, FamilyAction.createTask),
              child: const Text('go'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('go'));
    await tester.pump();
    return result;
  }

  testWidgets('read-only copy: refused, with the reason', (tester) async {
    expect(await tryAction(tester, readOnly: true), isFalse);
    expect(find.text('No longer a family member.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10)); // let the snackbar finish
    await tester.pumpAndSettle();
  });

  testWidgets('normal phone: allowed', (tester) async {
    expect(await tryAction(tester, readOnly: false), isTrue);
  });
}
