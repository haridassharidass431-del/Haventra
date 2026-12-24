enum VendorKycStatus {
  notStarted,
  pending,
  underReview,
  approved,
  rejected,
  resubmissionRequired,
}

class VendorKycHistoryEntry {
  const VendorKycHistoryEntry({
    required this.status,
    required this.at,
    required this.reason,
  });

  final VendorKycStatus status;
  final DateTime at;
  final String reason;

  Map<String, dynamic> toJson() => {
    'status': status.name,
    'at': at.toIso8601String(),
    'reason': reason,
  };
}

class VendorKycApplication {
  const VendorKycApplication({
    required this.vendorId,
    required this.fullName,
    required this.mobileNumber,
    required this.email,
    required this.businessName,
    required this.businessCategory,
    required this.businessAddress,
    required this.district,
    required this.town,
    required this.businessContactNumber,
    required this.privacyAccepted,
    required this.documentReference,
    required this.status,
    required this.submittedAt,
    required this.history,
  });

  final String vendorId;
  final String fullName;
  final String mobileNumber;
  final String email;
  final String businessName;
  final String businessCategory;
  final String businessAddress;
  final String district;
  final String town;
  final String businessContactNumber;
  final bool privacyAccepted;
  final String documentReference;
  final VendorKycStatus status;
  final DateTime submittedAt;
  final List<VendorKycHistoryEntry> history;

  VendorKycApplication copyWith({
    VendorKycStatus? status,
    String? documentReference,
    List<VendorKycHistoryEntry>? history,
  }) => VendorKycApplication(
    vendorId: vendorId,
    fullName: fullName,
    mobileNumber: mobileNumber,
    email: email,
    businessName: businessName,
    businessCategory: businessCategory,
    businessAddress: businessAddress,
    district: district,
    town: town,
    businessContactNumber: businessContactNumber,
    privacyAccepted: privacyAccepted,
    documentReference: documentReference ?? this.documentReference,
    status: status ?? this.status,
    submittedAt: submittedAt,
    history: history ?? this.history,
  );

  Map<String, dynamic> toJson() => {
    'vendor_id': vendorId,
    'full_name': fullName,
    'mobile_number': mobileNumber,
    'email': email,
    'business_name': businessName,
    'business_category': businessCategory,
    'business_address': businessAddress,
    'district': district,
    'town': town,
    'business_contact_number': businessContactNumber,
    'privacy_accepted': privacyAccepted,
    'document_reference': documentReference,
    'status': status.name,
    'submitted_at': submittedAt.toIso8601String(),
    'history': history.map((entry) => entry.toJson()).toList(),
  };

  factory VendorKycApplication.fromJson(Map<String, dynamic> json) {
    final statusName = json['status'] as String? ?? 'notStarted';
    final historyJson = json['history'] as List? ?? const [];
    return VendorKycApplication(
      vendorId: json['vendor_id'] as String? ?? '',
      fullName: json['full_name'] as String? ?? '',
      mobileNumber: json['mobile_number'] as String? ?? '',
      email: json['email'] as String? ?? '',
      businessName: json['business_name'] as String? ?? '',
      businessCategory: json['business_category'] as String? ?? '',
      businessAddress: json['business_address'] as String? ?? '',
      district: json['district'] as String? ?? '',
      town: json['town'] as String? ?? '',
      businessContactNumber: json['business_contact_number'] as String? ?? '',
      privacyAccepted: json['privacy_accepted'] as bool? ?? false,
      documentReference: json['document_reference'] as String? ?? '',
      status: VendorKycStatus.values.firstWhere(
        (status) => status.name == statusName,
        orElse: () => VendorKycStatus.notStarted,
      ),
      submittedAt:
          DateTime.tryParse(json['submitted_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      history: historyJson
          .whereType<Map>()
          .map(
            (entry) => VendorKycHistoryEntry(
              status: VendorKycStatus.values.firstWhere(
                (status) => status.name == entry['status'],
                orElse: () => VendorKycStatus.notStarted,
              ),
              at:
                  DateTime.tryParse(entry['at'] as String? ?? '') ??
                  DateTime.fromMillisecondsSinceEpoch(0),
              reason: entry['reason'] as String? ?? '',
            ),
          )
          .toList(),
    );
  }
}
