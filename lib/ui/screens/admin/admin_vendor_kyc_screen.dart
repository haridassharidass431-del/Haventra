import 'package:flutter/material.dart';
import '../../../data/models/vendor_kyc.dart';
import '../../../data/repositories/mock_wedding_repository.dart';

class AdminVendorKycScreen extends StatelessWidget {
  const AdminVendorKycScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = MockWeddingRepository();
    return ListenableBuilder(
      listenable: repository,
      builder: (context, _) {
        final applications = repository.vendorKycApplications;
        return Scaffold(
          appBar: AppBar(title: const Text('Vendor KYC Management')),
          body: repository.currentRole != 'Administrator'
              ? const Center(child: Text('Administrator access required.'))
              : applications.isEmpty
              ? const Center(child: Text('No vendor applications.'))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: applications.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final application = applications[index];
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              application.businessName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(application.fullName),
                            Text(
                              '${application.businessCategory} · '
                              '${application.district} · ${application.town}',
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Status: ${_statusLabel(application.status)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (application.history.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              const Text(
                                'Verification history',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              for (final entry in application.history)
                                Text(
                                  '${_statusLabel(entry.status)} · '
                                  '${entry.reason.isEmpty ? 'No reason' : entry.reason}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                            ],
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                ElevatedButton(
                                  onPressed: () =>
                                      repository.reviewVendorKycApplication(
                                        application.vendorId,
                                        status: VendorKycStatus.approved,
                                        reason: 'Approved by administrator',
                                      ),
                                  child: const Text('Approve'),
                                ),
                                OutlinedButton(
                                  onPressed: () => _review(
                                    context,
                                    repository,
                                    application,
                                    VendorKycStatus.rejected,
                                  ),
                                  child: const Text('Reject'),
                                ),
                                OutlinedButton(
                                  onPressed: () => _review(
                                    context,
                                    repository,
                                    application,
                                    VendorKycStatus.resubmissionRequired,
                                  ),
                                  child: const Text('Resubmit'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }

  Future<void> _review(
    BuildContext context,
    MockWeddingRepository repository,
    VendorKycApplication application,
    VendorKycStatus status,
  ) async {
    final reasonController = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          status == VendorKycStatus.rejected
              ? 'Reject application'
              : 'Request resubmission',
        ),
        content: TextField(
          controller: reasonController,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(labelText: 'Reason'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(dialogContext, reasonController.text),
            child: const Text('Submit'),
          ),
        ],
      ),
    );
    reasonController.dispose();
    if (reason == null || reason.trim().isEmpty) return;
    repository.reviewVendorKycApplication(
      application.vendorId,
      status: status,
      reason: reason,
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
