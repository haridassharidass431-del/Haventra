import '../models/vendor_kyc.dart';

abstract interface class VendorKycService {
  Future<VendorKycApplication> submitApplication(
    VendorKycApplication application,
  );

  Future<VendorKycApplication> reviewApplication({
    required String vendorId,
    required VendorKycStatus status,
    required String reason,
  });

  Future<VendorKycApplication?> getApplication(String vendorId);
}

class UnconfiguredVendorKycService implements VendorKycService {
  const UnconfiguredVendorKycService();

  @override
  Future<VendorKycApplication> submitApplication(
    VendorKycApplication application,
  ) async {
    throw StateError(
      'A trusted KYC provider and private document storage are not configured.',
    );
  }

  @override
  Future<VendorKycApplication> reviewApplication({
    required String vendorId,
    required VendorKycStatus status,
    required String reason,
  }) async {
    throw StateError(
      'A trusted KYC provider and private document storage are not configured.',
    );
  }

  @override
  Future<VendorKycApplication?> getApplication(String vendorId) async => null;
}
