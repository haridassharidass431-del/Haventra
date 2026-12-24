enum MarriageHallStatus {
  importedFromGoogleMaps,
  pendingAdminReview,
  verifiedByHaventra,
  rejected,
  inactive,
}

class MarriageHallPhoto {
  const MarriageHallPhoto({
    required this.url,
    required this.attribution,
    required this.originalUrl,
  });

  final String url;
  final String attribution;
  final String originalUrl;

  Map<String, dynamic> toJson() => {
    'url': url,
    'attribution': attribution,
    'original_url': originalUrl,
  };

  factory MarriageHallPhoto.fromJson(Map<String, dynamic> json) =>
      MarriageHallPhoto(
        url: json['url'] as String? ?? '',
        attribution: json['attribution'] as String? ?? '',
        originalUrl: json['original_url'] as String? ?? '',
      );
}

class MarriageHall {
  const MarriageHall({
    required this.id,
    required this.name,
    required this.district,
    required this.town,
    required this.locality,
    required this.address,
    required this.imageUrl,
    required this.phone,
    required this.whatsapp,
    required this.mapsUrl,
    required this.rating,
    required this.isVerified,
    required this.isContactVerified,
    required this.isLocationVerified,
    required this.isActive,
    required this.claimStatus,
    required this.ownerUserId,
    this.googlePlaceId = '',
    this.latitude,
    this.longitude,
    this.ratingCount,
    this.photos = const [],
    this.source = 'manual',
    this.status = MarriageHallStatus.pendingAdminReview,
    this.isAc,
    this.budget,
    this.guestCapacity,
    this.facilities = const [],
  });

  final String id;
  final String name;
  final String district;
  final String town;
  final String locality;
  final String address;
  final String imageUrl;
  final String phone;
  final String whatsapp;
  final String mapsUrl;
  final double? rating;
  final bool isVerified;
  final bool isContactVerified;
  final bool isLocationVerified;
  final bool isActive;
  final String claimStatus;
  final String ownerUserId;
  final String googlePlaceId;
  final double? latitude;
  final double? longitude;
  final int? ratingCount;
  final List<MarriageHallPhoto> photos;
  final String source;
  final MarriageHallStatus status;
  final bool? isAc;
  final double? budget;
  final int? guestCapacity;
  final List<String> facilities;

  bool get isPendingVerification => !isVerified;
  bool get isClaimApproved => claimStatus == 'approved';
  bool get isClaimPending => claimStatus == 'pending';
  bool get isImportedFromGoogleMaps =>
      source == 'google_maps' || googlePlaceId.isNotEmpty;
  bool get hasCoordinates => latitude != null && longitude != null;

  MarriageHall copyWith({
    String? name,
    String? district,
    String? town,
    String? locality,
    String? address,
    String? imageUrl,
    String? phone,
    String? whatsapp,
    String? mapsUrl,
    double? rating,
    bool? isVerified,
    bool? isContactVerified,
    bool? isLocationVerified,
    bool? isActive,
    String? claimStatus,
    String? ownerUserId,
    String? googlePlaceId,
    double? latitude,
    double? longitude,
    int? ratingCount,
    List<MarriageHallPhoto>? photos,
    String? source,
    MarriageHallStatus? status,
    bool? isAc,
    double? budget,
    int? guestCapacity,
    List<String>? facilities,
  }) => MarriageHall(
    id: id,
    name: name ?? this.name,
    district: district ?? this.district,
    town: town ?? this.town,
    locality: locality ?? this.locality,
    address: address ?? this.address,
    imageUrl: imageUrl ?? this.imageUrl,
    phone: phone ?? this.phone,
    whatsapp: whatsapp ?? this.whatsapp,
    mapsUrl: mapsUrl ?? this.mapsUrl,
    rating: rating ?? this.rating,
    isVerified: isVerified ?? this.isVerified,
    isContactVerified: isContactVerified ?? this.isContactVerified,
    isLocationVerified: isLocationVerified ?? this.isLocationVerified,
    isActive: isActive ?? this.isActive,
    claimStatus: claimStatus ?? this.claimStatus,
    ownerUserId: ownerUserId ?? this.ownerUserId,
    googlePlaceId: googlePlaceId ?? this.googlePlaceId,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    ratingCount: ratingCount ?? this.ratingCount,
    photos: photos ?? this.photos,
    source: source ?? this.source,
    status: status ?? this.status,
    isAc: isAc ?? this.isAc,
    budget: budget ?? this.budget,
    guestCapacity: guestCapacity ?? this.guestCapacity,
    facilities: facilities ?? this.facilities,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'district': district,
    'town': town,
    'locality': locality,
    'address': address,
    'image_url': imageUrl,
    'phone': phone,
    'whatsapp': whatsapp,
    'maps_url': mapsUrl,
    'rating': rating,
    'is_verified': isVerified,
    'is_contact_verified': isContactVerified,
    'is_location_verified': isLocationVerified,
    'is_active': isActive,
    'claim_status': claimStatus,
    'owner_user_id': ownerUserId,
    'google_place_id': googlePlaceId,
    'latitude': latitude,
    'longitude': longitude,
    'rating_count': ratingCount,
    'photos': photos.map((photo) => photo.toJson()).toList(),
    'source': source,
    'status': status.name,
    'is_ac': isAc,
    'budget': budget,
    'guest_capacity': guestCapacity,
    'facilities': facilities,
  };

  factory MarriageHall.fromJson(Map<String, dynamic> json) {
    final statusName = json['status'] as String?;
    final photosJson = json['photos'] as List? ?? const [];
    return MarriageHall(
      id: json['id'] as String,
      name: json['name'] as String,
      district: json['district'] as String? ?? '',
      town: json['town'] as String? ?? '',
      locality: json['locality'] as String? ?? '',
      address: json['address'] as String? ?? '',
      imageUrl: json['image_url'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      whatsapp: json['whatsapp'] as String? ?? '',
      mapsUrl: json['maps_url'] as String? ?? '',
      rating: (json['rating'] as num?)?.toDouble(),
      isVerified: json['is_verified'] as bool? ?? false,
      isContactVerified: json['is_contact_verified'] as bool? ?? false,
      isLocationVerified: json['is_location_verified'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? true,
      claimStatus: json['claim_status'] as String? ?? 'none',
      ownerUserId: json['owner_user_id'] as String? ?? '',
      googlePlaceId: json['google_place_id'] as String? ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      ratingCount: json['rating_count'] as int?,
      photos: photosJson
          .whereType<Map>()
          .map(
            (photo) =>
                MarriageHallPhoto.fromJson(Map<String, dynamic>.from(photo)),
          )
          .toList(),
      source: json['source'] as String? ?? 'manual',
      status: MarriageHallStatus.values.firstWhere(
        (status) => status.name == statusName,
        orElse: () => MarriageHallStatus.pendingAdminReview,
      ),
      isAc: json['is_ac'] as bool?,
      budget: (json['budget'] as num?)?.toDouble(),
      guestCapacity: json['guest_capacity'] as int?,
      facilities:
          (json['facilities'] as List?)?.whereType<String>().toList() ??
          const [],
    );
  }
}
