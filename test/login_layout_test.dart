import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haventra_wedding_planner/ui/screens/auth/login_screen.dart';

void main() {
  for (final size in const [Size(1440, 960), Size(390, 844)]) {
    testWidgets('login card fits at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Welcome Back'), findsOneWidget);
      expect(find.text('Email or mobile'), findsOneWidget);
      expect(find.text('Forgot password?'), findsOneWidget);
      expect(find.text('Create account'), findsOneWidget);
      expect(find.textContaining('Google'), findsNothing);

      final cardRect = tester.getRect(find.byType(Card));
      expect(cardRect.width, lessThanOrEqualTo(420));
      expect(cardRect.width, lessThan(size.width));
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in const [Size(1440, 960), Size(390, 844)]) {
    testWidgets('registration card fits at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Create Account'), findsWidgets);
      expect(find.text('Mobile number'), findsOneWidget);
      final cardRect = tester.getRect(find.byType(Card));
      expect(cardRect.width, lessThanOrEqualTo(440));
      expect(cardRect.width, lessThan(size.width));
      expect(tester.takeException(), isNull);
    });
  }
}
