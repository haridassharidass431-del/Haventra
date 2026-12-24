import 'package:flutter_test/flutter_test.dart';
import 'package:haventra_wedding_planner/data/models/vendor_kyc.dart';
import 'package:haventra_wedding_planner/data/repositories/mock_wedding_repository.dart';
import 'package:haventra_wedding_planner/data/services/phone_verification_service.dart';

void _prepareCustomer(MockWeddingRepository repo) {
  repo.setCurrentRole('Customer');
  repo.currentUserId = 'test-customer';
  repo.applyPhoneVerification(
    const PhoneVerificationResult(
      status: PhoneVerificationStatus.verified,
      verifiedPhoneNumber: '+919999900000',
    ),
  );
}

void _prepareApprovedVendor(MockWeddingRepository repo) {
  repo.setCurrentRole('Wedding Vendor');
  repo.currentUserId = 'test-vendor';
  repo.applyPhoneVerification(
    const PhoneVerificationResult(
      status: PhoneVerificationStatus.verified,
      verifiedPhoneNumber: '+919000011111',
    ),
  );
  repo.submitVendorKycApplication(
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
  );
  repo.setCurrentRole('Administrator');
  repo.reviewVendorKycApplication(
    'test-vendor',
    status: VendorKycStatus.approved,
    reason: 'Test approval',
  );
  repo.setCurrentRole('Wedding Vendor');
}

void main() {
  test('booking is blocked until customer phone verification', () {
    final repo = MockWeddingRepository();
    repo.logout();
    repo.currentUserId = 'test-unverified-customer';
    repo.currentEmail = 'test-unverified-customer';
    repo.setCurrentRole('Customer');
    final vendorId = repo.vendors.first.id;
    final date = DateTime.now().add(const Duration(days: 10));

    expect(
      repo.submitBookingRequest(
        vendorId: vendorId,
        hallName: 'Test Hall',
        customerName: 'Test Customer',
        customerContact: '+919999900000',
        bookingDate: date,
        requestedTime: 'Morning Muhurtham',
        guestCount: 300,
      ),
      isNull,
    );

    repo.applyPhoneVerification(
      const PhoneVerificationResult(
        status: PhoneVerificationStatus.verified,
        verifiedPhoneNumber: '+919999900000',
      ),
    );
    expect(
      repo.submitBookingRequest(
        vendorId: vendorId,
        hallName: 'Test Hall',
        customerName: 'Test Customer',
        customerContact: '+919999900000',
        bookingDate: date,
        requestedTime: 'Morning Muhurtham',
        guestCount: 300,
      ),
      isNotNull,
    );
  });

  test(
    'pending booking request is not auto-confirmed and availability blocks duplicates',
    () {
      final repo = MockWeddingRepository();
      _prepareCustomer(repo);
      _prepareApprovedVendor(repo);
      _prepareCustomer(repo);
      final vendorId = repo.vendors.first.id;
      final baseDate = DateTime.now().add(const Duration(days: 45));

      final firstRequest = repo.submitBookingRequest(
        vendorId: vendorId,
        hallName: repo.getVendorById(vendorId)?.name ?? 'Hall',
        customerName: 'Test Customer',
        customerContact: '+91 99999 00000',
        bookingDate: baseDate,
        requestedTime: 'Evening Reception',
        guestCount: 300,
        customerMessage: 'Need a family hall',
      );

      expect(firstRequest, isNotNull);
      expect(firstRequest!.status, 'Pending');
      expect(repo.isDateAvailable(vendorId, baseDate), isFalse);

      repo.setCurrentRole('Wedding Vendor');
      repo.currentUserId = 'test-vendor';
      final accepted = repo.acceptBookingRequest(firstRequest.id);
      expect(accepted, isTrue);
      expect(repo.getBookingById(firstRequest.id)?.status, 'Confirmed');
      expect(repo.isDateAvailable(vendorId, baseDate), isFalse);

      _prepareCustomer(repo);
      final duplicate = repo.submitBookingRequest(
        vendorId: vendorId,
        hallName: repo.getVendorById(vendorId)?.name ?? 'Hall',
        customerName: 'Second Customer',
        customerContact: '+91 88888 00000',
        bookingDate: baseDate,
        requestedTime: 'Morning Muhurtham',
        guestCount: 200,
        customerMessage: 'Second request',
      );

      expect(duplicate, isNull);
    },
  );

  test('pending booking blocks a second request for the same day', () {
    final repo = MockWeddingRepository();
    _prepareCustomer(repo);
    final vendorId = repo.vendors.first.id;
    final requestedDate = DateTime.now().add(const Duration(days: 20));

    final firstRequest = repo.submitBookingRequest(
      vendorId: vendorId,
      hallName: repo.getVendorById(vendorId)?.name ?? 'Hall',
      customerName: 'Customer One',
      customerContact: '+91 90000 11111',
      bookingDate: requestedDate,
      requestedTime: 'Morning Muhurtham',
      guestCount: 250,
      customerMessage: 'Family event',
    );

    expect(firstRequest, isNotNull);
    expect(repo.isDateAvailable(vendorId, requestedDate), isFalse);

    final secondRequest = repo.submitBookingRequest(
      vendorId: vendorId,
      hallName: repo.getVendorById(vendorId)?.name ?? 'Hall',
      customerName: 'Customer Two',
      customerContact: '+91 90000 22222',
      bookingDate: requestedDate,
      requestedTime: 'Evening Reception',
      guestCount: 400,
      customerMessage: 'Another request',
    );

    expect(secondRequest, isNull);
  });
}
