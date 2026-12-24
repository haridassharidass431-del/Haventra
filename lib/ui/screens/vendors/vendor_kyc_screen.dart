import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/vendor_kyc.dart';
import '../../../data/repositories/mock_wedding_repository.dart';
import '../../../data/services/phone_verification_service.dart';
import '../auth/phone_verification_screen.dart';

class VendorKycScreen extends StatelessWidget {
  const VendorKycScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = MockWeddingRepository();
    return ListenableBuilder(
      listenable: repository,
      builder: (context, _) {
        final application = repository.getVendorKycApplication(
          repository.currentUserId,
        );
        return Scaffold(
          appBar: AppBar(title: const Text('Vendor KYC Status')),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Aadhaar KYC',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryRed,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            repository.isVendorPhoneVerified
                                ? 'Mobile verified'
                                : 'Mobile verification required',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          if (!repository.isVendorPhoneVerified) ...[
                            const SizedBox(height: 10),
                            ElevatedButton.icon(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => PhoneVerificationScreen(
                                    countryCode: repository.customerCountryCode,
                                    phoneNumber: repository.customerPhoneNumber,
                                    phoneVerificationService:
                                        PhoneVerificationServiceProvider
                                            .current,
                                  ),
                                ),
                              ),
                              icon: const Icon(Icons.phone_outlined),
                              label: const Text('Verify mobile number'),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Text(
                            application == null
                                ? 'Not Started'
                                : _statusLabel(application.status),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Aadhaar verification is available only to vendors '
                            'through an approved compliant provider. This demo '
                            'does not collect Aadhaar numbers or OTPs.',
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Identity documents, when required, must be stored '
                            'in private protected storage and reviewed only by '
                            'authorized administrators.',
                          ),
                          if (application != null) ...[
                            const SizedBox(height: 18),
                            Text('Business: ${application.businessName}'),
                            Text('Category: ${application.businessCategory}'),
                            Text('District: ${application.district}'),
                            Text('Town: ${application.town}'),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (application != null) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'Verification history',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final entry in application.history.reversed)
                      Card(
                        child: ListTile(
                          title: Text(_statusLabel(entry.status)),
                          subtitle: Text(
                            '${entry.reason.isEmpty ? 'No reason provided' : entry.reason}\n'
                            '${entry.at}',
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _statusLabel(VendorKycStatus status) => switch (status) {
    VendorKycStatus.notStarted => 'Not Started',
    VendorKycStatus.pending => 'Pending',
    VendorKycStatus.underReview => 'Under Review',
    VendorKycStatus.approved => 'Approved',
    VendorKycStatus.rejected => 'Rejected',
    VendorKycStatus.resubmissionRequired => 'Resubmission Required',
  };
}
