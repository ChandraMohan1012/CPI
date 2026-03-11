import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:cpi/main.dart';
import 'package:cpi/providers/app_provider.dart';

Widget _appWithData() => ChangeNotifierProvider(
      create: (_) => AppProvider()..initSampleData(),
      child: const CpiApp(),
    );

/// Logs in as the default (first) user — Admin — by entering the password only.
Future<void> _loginAsAdmin(WidgetTester tester) async {
  await tester.enterText(find.byType(TextFormField).first, '0000');
  await tester.tap(find.text('Sign In'));
  await tester.pumpAndSettle();
}

/// Logs in as a specific user by tapping Switch on the selector card, picking
/// the user from the bottom sheet, then entering the password.
Future<void> _loginAs(
    WidgetTester tester, String displayName, String pin) async {
  // Open the user picker bottom sheet
  await tester.tap(find.text('Switch'));
  await tester.pumpAndSettle();
  // Tap the target user in the list
  await tester.tap(find.text(displayName));
  await tester.pumpAndSettle();
  // Enter password
  await tester.enterText(find.byType(TextFormField).first, pin);
  await tester.tap(find.text('Sign In'));
  await tester.pumpAndSettle();
}

void main() {
  const phoneSize = Size(390, 844);

  group('Login screen', () {
    testWidgets('Shows user selector card and password field on startup', (WidgetTester tester) async {
      tester.view.physicalSize = phoneSize * tester.view.devicePixelRatio;
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_appWithData());
      await tester.pumpAndSettle();

      expect(find.text('CPI Production'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      // User selector shows Switch label
      expect(find.text('Switch'), findsOneWidget);
      // Only the password field
      expect(find.byType(TextFormField), findsOneWidget);
    });

    testWidgets('Wrong password shows error message', (WidgetTester tester) async {
      tester.view.physicalSize = phoneSize * tester.view.devicePixelRatio;
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_appWithData());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, '9999');
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('Incorrect password. Please try again.'), findsOneWidget);
    });
  });

  group('Home screen', () {
    testWidgets('Admin sees all 6 unit cards', (WidgetTester tester) async {
      tester.view.physicalSize = phoneSize * tester.view.devicePixelRatio;
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_appWithData());
      await tester.pumpAndSettle();
      await _loginAsAdmin(tester);

      expect(find.text('CPI Production'), findsOneWidget);

      for (final label in ['Raw WH', 'Volga', 'Alpine', 'BKP', 'CPI', 'CP Godown']) {
        expect(
          find.text(label, skipOffstage: false),
          findsOneWidget,
          reason: '$label card should exist for admin',
        );
      }
    });

    testWidgets('Supervisor sees only their unit', (WidgetTester tester) async {
      tester.view.physicalSize = phoneSize * tester.view.devicePixelRatio;
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_appWithData());
      await tester.pumpAndSettle();
      await _loginAs(tester, 'Bilal (BKP)', '4444');

      expect(find.text('BKP', skipOffstage: false), findsOneWidget);
      expect(find.text('Volga', skipOffstage: false), findsNothing);
    });

    testWidgets('Tapping a unit card opens the unit screen', (WidgetTester tester) async {
      tester.view.physicalSize = phoneSize * tester.view.devicePixelRatio;
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_appWithData());
      await tester.pumpAndSettle();
      await _loginAsAdmin(tester);

      await tester.ensureVisible(find.text('BKP', skipOffstage: false));
      await tester.pumpAndSettle();
      await tester.tap(find.text('BKP'));
      await tester.pumpAndSettle();

      expect(find.text('Stock'), findsOneWidget);
      expect(find.text('Transactions'), findsOneWidget);
      expect(find.text('Production'), findsOneWidget);
    });
  });
}
