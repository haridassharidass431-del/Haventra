import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haventra_wedding_planner/core/auth/auth_guard.dart';
import 'package:haventra_wedding_planner/data/models/vendor_kyc.dart';
import 'package:haventra_wedding_planner/data/repositories/mock_wedding_repository.dart';
import 'package:haventra_wedding_planner/data/services/phone_verification_service.dart';
import 'package:haventra_wedding_planner/ui/screens/auth/login_screen.dart';
import 'package:haventra_wedding_planner/ui/screens/auth/phone_verification_screen.dart';

void main() {
  test('vendor KYC approval gates service publishing', () {
    final repository = MockWeddingRepository();
    repository.logout();
    repository.setCurrentRole('Wedding Vendor');
    repository.currentUserId = 'kyc-test-vendor';
    repository.applyPhoneVerification(
      const PhoneVerificationResult(
        status: PhoneVerificationStatus.verified,
        verifiedPhoneNumber: '+919000011111',
      ),
    );

    expect(
      repository.submitVendorKycApplication(
        fullName: 'Test Vendor',
        mobileNumber: '+919000011111',
        email: 'vendor@test.local',
        businessName: 'Test Venue',
        businessCategory: 'Wedding Halls',
        businessAddress: 'Test Address',
        district: 'Thiruvarur',
        town: 'Thiruvarur',
        businessContactNumber: '+919000011111',
        privacyAccepted: true,
      ),
      isTrue,
    );
    expect(
      repository.submitService(
        name: 'Test Service',
        description: 'Test',
        category: 'Wedding Halls',
        location: 'Thiruvarur',
        price: 1000,
        images: const [],
      ),
      isNull,
    );

    repository.setCurrentRole('Administrator');
    expect(
      repository.reviewVendorKycApplication(
        'kyc-test-vendor',
        status: VendorKycStatus.approved,
        reason: 'Test approval',
      ),
      isTrue,
    );
    repository.setCurrentRole('Wedding Vendor');
    expect(repository.isVendorPhoneVerified, isTrue);
    expect(
      repository.submitService(
        name: 'Test Service',
        description: 'Test',
        category: 'Wedding Halls',
        location: 'Thiruvarur',
        price: 1000,
        images: const [],
      ),
      isNotNull,
    );

    repository.setCurrentRole('Customer');
    expect(
      repository.reviewVendorKycApplication(
        'kyc-test-vendor',
        status: VendorKycStatus.rejected,
        reason: 'Unauthorized',
      ),
      isFalse,
    );
  });

  testWidgets('guest protected action receives compact auth dialog', (
    WidgetTester tester,
  ) async {
    MockWeddingRepository().logout();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () =>
                AuthGuard.requireCustomerAccess(context, onAuthorized: () {}),
            child: const Text('Protected action'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Protected action'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to continue'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
  });

  testWidgets('authenticated unverified customer reaches OTP screen', (
    WidgetTester tester,
  ) async {
    final repository = MockWeddingRepository();
    repository.logout();
    repository.currentUserId = 'test-customer';
    repository.currentEmail = 'test-customer';
    repository.customerPhoneNumber = '9999900000';
    repository.customerCountryCode = '+91';
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () =>
                AuthGuard.requireCustomerAccess(context, onAuthorized: () {}),
            child: const Text('Protected action'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Protected action'));
    await tester.pumpAndSettle();
    expect(find.byType(PhoneVerificationScreen), findsOneWidget);
  });

  testWidgets('customer registration does not request Aadhaar', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));
    await tester.pumpAndSettle();
    expect(find.textContaining('Aadhaar'), findsNothing);
    expect(find.text('Mobile number'), findsOneWidget);
  });

  testWidgets('successful login invokes the original protected callback', (
    WidgetTester tester,
  ) async {
    final repository = MockWeddingRepository();
    repository.logout();
    repository.registerAccount(
      name: 'Test Customer',
      email: 'customer@test.local',
      username: 'customer',
      password: 'Password1',
      role: 'Customer',
      phoneNumber: '9999900000',
    );
    var callbackInvoked = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    LoginScreen(onAuthenticated: () => callbackInvoked = true),
              ),
            ),
            child: const Text('Open login'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open login'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'customer@test.local');
    await tester.enterText(find.byType(TextField).at(1), 'Password1');
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    expect(callbackInvoked, isTrue);
  });

  test('already verified customer login preserves verification', () {
    final repository = MockWeddingRepository();
    repository.logout();
    repository.registerAccount(
      name: 'Verified Customer',
      email: 'verified@test.local',
      username: 'verified',
      password: 'Password1',
      role: 'Customer',
      phoneNumber: '9999900000',
    );
    repository.login(email: 'verified@test.local', password: 'Password1');
    repository.applyPhoneVerification(
      const PhoneVerificationResult(
        status: PhoneVerificationStatus.verified,
        verifiedPhoneNumber: '+919999900000',
      ),
    );
    repository.logout();
    repository.login(email: 'verified@test.local', password: 'Password1');
    expect(repository.isCustomerPhoneVerified, isTrue);
  });
}
