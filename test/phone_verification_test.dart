import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haventra_wedding_planner/data/repositories/mock_wedding_repository.dart';
import 'package:haventra_wedding_planner/data/services/phone_verification_service.dart';
import 'package:haventra_wedding_planner/ui/screens/auth/phone_verification_screen.dart';

class _FakePhoneVerificationService implements PhoneVerificationService {
  _FakePhoneVerificationService({
    this.expiry = const Duration(minutes: 5),
    this.resendDelay = const Duration(seconds: 60),
  });

  final Duration expiry;
  final Duration resendDelay;
  int resendCount = 0;

  @override
  Future<PhoneVerificationChallenge> sendOtp({
    required String countryCode,
    required String phoneNumber,
  }) async => PhoneVerificationChallenge(
    challengeId: '$countryCode$phoneNumber',
    expiresAt: DateTime.now().add(expiry),
    resendAt: DateTime.now().add(resendDelay),
  );

  @override
  Future<PhoneVerificationResult> verifyOtp({
    required String challengeId,
    required String otp,
  }) async {
    if (otp != '123456') {
      throw const PhoneVerificationException('Invalid OTP. Please try again.');
    }
    return PhoneVerificationResult(
      status: PhoneVerificationStatus.verified,
      verifiedPhoneNumber: challengeId,
    );
  }

  @override
  Future<void> resendOtp({
    required String challengeId,
    required String countryCode,
    required String phoneNumber,
  }) async {
    resendCount++;
  }
}

void main() {
  testWidgets('correct OTP verifies and returns to the protected action', (
    WidgetTester tester,
  ) async {
    final repository = MockWeddingRepository();
    repository.logout();
    repository.currentUserId = 'test-customer';
    repository.currentEmail = 'test-customer';
    repository.customerCountryCode = '+91';
    repository.customerPhoneNumber = '9999900000';
    var verified = false;
    final service = _FakePhoneVerificationService();

    await tester.pumpWidget(
      MaterialApp(
        home: PhoneVerificationScreen(
          countryCode: '+91',
          phoneNumber: '9999900000',
          phoneVerificationService: service,
          onVerified: () => verified = true,
        ),
      ),
    );
    await tester.tap(find.text('Send OTP'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), '123456');
    await tester.tap(find.text('Verify OTP'));
    await tester.pumpAndSettle();

    expect(repository.isCustomerPhoneVerified, isTrue);
    expect(verified, isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('incorrect OTP displays an invalid OTP error', (
    WidgetTester tester,
  ) async {
    final service = _FakePhoneVerificationService();
    await tester.pumpWidget(
      MaterialApp(
        home: PhoneVerificationScreen(
          countryCode: '+91',
          phoneNumber: '9999900000',
          phoneVerificationService: service,
        ),
      ),
    );
    await tester.tap(find.text('Send OTP'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), '111111');
    await tester.tap(find.text('Verify OTP'));
    await tester.pumpAndSettle();
    expect(find.text('Invalid OTP. Please try again.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('expired OTP shows expiry and resend countdown', (
    WidgetTester tester,
  ) async {
    final service = _FakePhoneVerificationService(
      expiry: const Duration(seconds: 1),
      resendDelay: const Duration(seconds: 2),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: PhoneVerificationScreen(
          countryCode: '+91',
          phoneNumber: '9999900000',
          phoneVerificationService: service,
        ),
      ),
    );
    await tester.tap(find.text('Send OTP'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Resend'), findsOneWidget);
    await Future<void>.delayed(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('OTP expired'), findsOneWidget);
    expect(find.text('Resend OTP'), findsOneWidget);
    await tester.tap(find.text('Resend OTP'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(service.resendCount, 1);
    await tester.pumpWidget(const SizedBox());
  });
}
