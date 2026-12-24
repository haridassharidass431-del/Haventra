import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../models/service_category.dart';
import '../models/vendor.dart';
import '../models/booking.dart';
import '../models/review.dart';
import '../models/location.dart';
import '../models/app_notification.dart';
import '../models/vendor_earnings.dart';
import '../models/marriage_hall.dart';
import '../services/google_places_service.dart';
import '../models/vendor_kyc.dart';
import '../services/phone_verification_service.dart';

class MockWeddingRepository extends ChangeNotifier {
  static final MockWeddingRepository _instance =
      MockWeddingRepository._internal();
  factory MockWeddingRepository() => _instance;
  MockWeddingRepository._internal() {
    _initializeData();
  }

  String _selectedLocation = 'Thiruvarur';
  String get selectedLocation => _selectedLocation;

  String _currentRole = 'Customer';
  String get currentRole => _currentRole;
  String currentUserName = 'Guest';
  String currentUsername = 'guest';
  String currentEmail = '';
  String currentUserId = 'guest';
  String customerCountryCode = '+91';
  String customerPhoneNumber = '';
  PhoneVerificationStatus customerPhoneVerificationStatus =
      PhoneVerificationStatus.notVerified;
  PhoneVerificationStatus vendorPhoneVerificationStatus =
      PhoneVerificationStatus.notVerified;

  bool get isAuthenticated => currentUserId != 'guest';
  bool get isCustomerPhoneVerified =>
      customerPhoneVerificationStatus == PhoneVerificationStatus.verified;
  bool get isVendorPhoneVerified =>
      vendorPhoneVerificationStatus == PhoneVerificationStatus.verified;

  final Map<String, Map<String, String>> _accounts = {};
  final List<Map<String, dynamic>> _services = [];
  final List<Map<String, dynamic>> _marriageHallEnquiries = [];
  final List<VendorKycApplication> _vendorKycApplications = [];
  int _serviceSequence = 0;
  List<Map<String, dynamic>> get services => List.unmodifiable(_services);
  List<Map<String, dynamic>> get marriageHallEnquiries =>
      List.unmodifiable(_marriageHallEnquiries);
  List<VendorKycApplication> get vendorKycApplications =>
      _currentRole == 'Administrator'
      ? List.unmodifiable(_vendorKycApplications)
      : const [];

  bool registerAccount({
    required String name,
    required String email,
    required String username,
    required String password,
    required String role,
    String countryCode = '+91',
    String phoneNumber = '',
  }) {
    final key = email.trim().toLowerCase();
    if (_accounts.containsKey(key) ||
        (role != 'Customer' && role != 'Wedding Vendor')) {
      return false;
    }
    _accounts[key] = {
      'name': name.trim(),
      'email': key,
      'username': username.trim(),
      'password': password,
      'role': role,
      'countryCode': countryCode,
      'phoneNumber': phoneNumber,
      'phoneVerificationStatus': PhoneVerificationStatus.notVerified.name,
    };
    notifyListeners();
    return true;
  }

  bool login({required String email, required String password}) {
    final account = _accounts[email.trim().toLowerCase()];
    if (account == null || account['password'] != password) {
      return false;
    }
    currentUserName = account['name']!;
    currentUsername = account['username']!;
    currentEmail = account['email']!;
    currentUserId = account['email']!;
    customerCountryCode = account['countryCode'] ?? '+91';
    customerPhoneNumber = account['phoneNumber'] ?? '';
    final phoneStatus = PhoneVerificationStatus.values.firstWhere(
      (status) =>
          status.name ==
          (account['phoneVerificationStatus'] ??
              PhoneVerificationStatus.notVerified.name),
      orElse: () => PhoneVerificationStatus.notVerified,
    );
    setCurrentRole(account['role']!);
    if (_currentRole == 'Wedding Vendor') {
      vendorPhoneVerificationStatus = phoneStatus;
    } else {
      customerPhoneVerificationStatus = phoneStatus;
    }
    final nameParts = currentUserName.split(RegExp(r'\s+'));
    if (_currentRole == 'Wedding Vendor') {
      _vendorProfile = {
        ..._vendorProfile,
        'businessName': currentUserName,
        'ownerFirstName': nameParts.first,
        'ownerLastName': nameParts.skip(1).join(' '),
        'username': currentUsername,
        'email': currentEmail,
      };
    } else {
      _customerProfile = {
        ..._customerProfile,
        'firstName': nameParts.first,
        'lastName': nameParts.skip(1).join(' '),
        'username': currentUsername,
        'email': currentEmail,
      };
    }
    notifyListeners();
    return true;
  }

  void logout() {
    currentUserName = 'Guest';
    currentUsername = 'guest';
    currentEmail = '';
    currentUserId = 'guest';
    customerCountryCode = '+91';
    customerPhoneNumber = '';
    customerPhoneVerificationStatus = PhoneVerificationStatus.notVerified;
    vendorPhoneVerificationStatus = PhoneVerificationStatus.notVerified;
    setCurrentRole('Customer');
  }

  void applyPhoneVerification(PhoneVerificationResult result) {
    if (!isAuthenticated || result.status != PhoneVerificationStatus.verified) {
      return;
    }
    customerPhoneNumber = result.verifiedPhoneNumber;
    if (_currentRole == 'Wedding Vendor') {
      vendorPhoneVerificationStatus = PhoneVerificationStatus.verified;
    } else {
      customerPhoneVerificationStatus = PhoneVerificationStatus.verified;
    }
    final account = _accounts[currentEmail];
    if (account != null) {
      account['phoneNumber'] = customerPhoneNumber;
      account['phoneVerificationStatus'] =
          PhoneVerificationStatus.verified.name;
    }
    notifyListeners();
  }

  void markPhoneOtpPending() {
    if (!isAuthenticated) return;
    if (_currentRole == 'Wedding Vendor') {
      vendorPhoneVerificationStatus = PhoneVerificationStatus.otpPending;
    } else {
      customerPhoneVerificationStatus = PhoneVerificationStatus.otpPending;
    }
    final account = _accounts[currentEmail];
    if (account != null) {
      account['phoneVerificationStatus'] =
          PhoneVerificationStatus.otpPending.name;
    }
    notifyListeners();
  }

  bool get canPublishServices {
    if (_currentRole != 'Wedding Vendor' || !isVendorPhoneVerified) {
      return false;
    }
    final application = getVendorKycApplication(currentUserId);
    return application?.status == VendorKycStatus.approved;
  }

  VendorKycApplication? getVendorKycApplication(String vendorId) {
    final canView =
        _currentRole == 'Administrator' ||
        (_currentRole == 'Wedding Vendor' && vendorId == currentUserId);
    if (!canView) return null;
    for (final application in _vendorKycApplications) {
      if (application.vendorId == vendorId) return application;
    }
    return null;
  }

  bool submitVendorKycApplication({
    required String fullName,
    required String mobileNumber,
    required String email,
    required String businessName,
    required String businessCategory,
    required String businessAddress,
    required String district,
    required String town,
    required String businessContactNumber,
    required bool privacyAccepted,
  }) {
    if (_currentRole != 'Wedding Vendor' ||
        !privacyAccepted ||
        fullName.trim().isEmpty ||
        mobileNumber.trim().isEmpty ||
        businessName.trim().isEmpty) {
      return false;
    }
    final existing = getVendorKycApplication(currentUserId);
    if (existing != null &&
        existing.status != VendorKycStatus.rejected &&
        existing.status != VendorKycStatus.resubmissionRequired) {
      return false;
    }
    final now = DateTime.now();
    final application = VendorKycApplication(
      vendorId: currentUserId,
      fullName: fullName.trim(),
      mobileNumber: mobileNumber.trim(),
      email: email.trim(),
      businessName: businessName.trim(),
      businessCategory: businessCategory.trim(),
      businessAddress: businessAddress.trim(),
      district: district.trim(),
      town: town.trim(),
      businessContactNumber: businessContactNumber.trim(),
      privacyAccepted: true,
      documentReference: '',
      status: VendorKycStatus.pending,
      submittedAt: now,
      history: [
        VendorKycHistoryEntry(
          status: VendorKycStatus.pending,
          at: now,
          reason: 'Application submitted',
        ),
      ],
    );
    _vendorKycApplications.removeWhere(
      (item) => item.vendorId == currentUserId,
    );
    _vendorKycApplications.add(application);
    notifyListeners();
    return true;
  }

  bool reviewVendorKycApplication(
    String vendorId, {
    required VendorKycStatus status,
    required String reason,
  }) {
    if (_currentRole != 'Administrator') return false;
    final index = _vendorKycApplications.indexWhere(
      (application) => application.vendorId == vendorId,
    );
    if (index < 0) return false;
    final now = DateTime.now();
    final application = _vendorKycApplications[index];
    _vendorKycApplications[index] = application.copyWith(
      status: status,
      history: [
        ...application.history,
        VendorKycHistoryEntry(status: status, at: now, reason: reason.trim()),
      ],
    );
    notifyListeners();
    return true;
  }

  String? submitService({
    required String name,
    required String description,
    required String category,
    required String location,
    required double price,
    required List<String> images,
  }) {
    if (_currentRole != 'Wedding Vendor' || !canPublishServices) return null;
    final place = TamilNaduLocationCatalog.places
        .where(
          (item) => item.city.toLowerCase() == location.trim().toLowerCase(),
        )
        .firstOrNull;
    final service = <String, dynamic>{
      'id': 'SV-${DateTime.now().millisecondsSinceEpoch}-${++_serviceSequence}',
      'vendorId': currentUserId,
      'vendorName': currentUserName,
      'name': name,
      'description': description,
      'category': category,
      'location': location,
      'city': place?.city ?? location,
      'district': place?.district ?? location,
      'area': '',
      'pincode': '',
      'price': price,
      'images': images,
      'status': 'pending',
      'submittedAt': DateTime.now(),
      'rejectionReason': '',
    };
    _services.insert(0, service);
    notifyListeners();
    return service['id'] as String;
  }

  bool updateService({
    required String id,
    required String name,
    required String description,
    required String category,
    required String location,
    required double price,
    required List<String> images,
  }) {
    if (_currentRole != 'Wedding Vendor' || !canPublishServices) return false;
    final index = _services.indexWhere(
      (service) => service['id'] == id && service['vendorId'] == currentUserId,
    );
    if (index < 0) return false;
    final place = TamilNaduLocationCatalog.places
        .where(
          (item) => item.city.toLowerCase() == location.trim().toLowerCase(),
        )
        .firstOrNull;
    _services[index] = {
      ..._services[index],
      'name': name,
      'description': description,
      'category': category,
      'location': location,
      'city': place?.city ?? location,
      'district': place?.district ?? location,
      'price': price,
      'images': images,
      'status': 'pending',
      'submittedAt': DateTime.now(),
      'rejectionReason': '',
    };
    notifyListeners();
    return true;
  }

  bool reviewService(String id, {required bool approve, String reason = ''}) {
    if (_currentRole != 'Administrator') return false;
    final index = _services.indexWhere(
      (service) => service['id'] == id && service['status'] == 'pending',
    );
    if (index < 0) return false;
    _services[index] = {
      ..._services[index],
      'status': approve ? 'approved' : 'rejected',
      'rejectionReason': reason,
    };
    notifyListeners();
    return true;
  }

  List<Map<String, dynamic>> get publicServices =>
      _services.where((service) => service['status'] == 'approved').toList();
  List<Map<String, dynamic>> get myServices => _services
      .where((service) => service['vendorId'] == currentUserId)
      .toList();
  List<Map<String, dynamic>> get pendingServices =>
      _currentRole == 'Administrator'
      ? _services.where((service) => service['status'] == 'pending').toList()
      : const [];

  Map<String, dynamic> _customerProfile = {
    'profilePhoto':
        'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=300&q=80',
    'firstName': 'Ananya',
    'lastName': 'Vignesh',
    'dateOfBirth': '1994-05-14',
    'email': 'ananya.v@email.com',
    'phone': '+91 98400 12345',
    'address': '12 Temple Street',
    'city': 'Thiruvarur',
    'district': 'Thiruvarur',
    'pincode': '610001',
    'preferredLanguage': 'English',
  };

  Map<String, dynamic> _vendorProfile = {
    'profilePhoto': '',
    'businessName': 'Haventra Wedding Venue',
    'ownerFirstName': 'Sundar',
    'ownerLastName': 'Rajan',
    'email': 'vendor@haventra.com',
    'phone': '+91 90000 11111',
    'address': 'Main Road, Thiruvarur',
    'city': 'Thiruvarur',
    'district': 'Thiruvarur',
    'area': 'Main Road',
    'pincode': '610001',
    'category': 'Wedding Halls',
    'description':
        'Luxury wedding venue with heritage mandapam and premium event support.',
    'services': 'Hall booking, catering, decor support',
    'budgetRange': '₹1,20,000 - ₹2,40,000',
    'capacity': '1500 guests',
    'facilities': 'Parking, bridal suite, AC, generator',
    'businessHours': '',
    'experienceYears': 0,
    'rating': 0.0,
    'isVerified': false,
    'galleryImages': <String>[],
    'preferredLanguage': 'English',
  };

  Map<String, dynamic> get customerProfile => _customerProfile;
  Map<String, dynamic> get vendorProfile => _vendorProfile;

  bool _isTamil = false;
  bool get isTamil => _isTamil;

  final Set<String> _wishlistVendorIds = {'v1', 'v3', 'v5'};
  Set<String> get wishlistVendorIds => _wishlistVendorIds;

  late List<ServiceCategory> _categories;
  List<ServiceCategory> get categories => _categories;

  late List<ServiceLocation> _locations;
  List<ServiceLocation> get locations => _locations;

  late List<Vendor> _vendors;
  List<Vendor> get vendors => _vendors;

  late List<MarriageHall> _marriageHalls;
  List<MarriageHall> get marriageHalls => List.unmodifiable(_marriageHalls);

  static const _initialMarriageHallNames = [
    'AKM Kasinathan Thirumana Arangam',
    'Thiruvarur Varthaga Sangam Marriage Hall',
    'Malliga Mahal Thirumana Arangam',
    'Shanthi Thirumana Madapam',
    'Mangal Varadhar Mahal',
    'A.V.S Thirumana Mahal',
    'Amman Sakthi Mahal',
    'Ponthamil Wedding Hall',
    'Marina Mahal',
    'Raja Rajeswari Marriage Hall',
    'Thangavel Marriage Mahal',
    'Pon Tamil Thirumana Mandapam',
    'U.P Mahal',
    'Lakshmi Mahal',
    'GST Grand Mahal A/C',
    'I.M.A Hall Thiruvarur',
    'Harsha Mahal A/C',
    'Naalukaal Mandapam',
    'PRM Marriage Hall',
    'Thulir Marriage Hall',
    'Paradise Mini Hall',
    'Sri Arvika Mahal',
    'Vasantha Marriage Hall',
    'Kuwait Palace',
    'RM Mahal',
    'Sri Vaari Mahal',
    'Yasmin Thirumana Mahal',
    'Kamarajar Thirumana Mandapam',
    'Rukmani Ammal Thirumana Arangam',
    'GMP Mahal',
    'Mariya Mahal Marriage Hall',
    'Veludayar Mahal',
    'Sengunthar Mudaliar Marriage Hall',
    'VKM Marriage Hall',
    'Om Sakthi Mandapam',
    'Gomathi Mahal A/C',
    'PGP Mandapam',
    'Vijay Mahal',
    'VRN Marriage Hall',
    'Santhosh Marriage Mahal',
    'ARR Marriage Hall',
    'Malar Mahal & Magizh Mini Hall',
    'M.S. Sundaram Mahal',
    'PP Mahall',
    'Sakthi Ganesh Marriage Hall A/C',
    'Tamilarasi Marriage Hall',
    'Safeekk Mahal',
    'Raja Mahal A/C',
    'KRM Marriage Hall',
    'PGP Mahal',
    'A J Marriage Hall',
    'Chola Marriage Hall',
    'MSK Marriage Hall',
    'ASN Marriage Hall',
    'Rajeswari Marriage Mahal',
    'ARV Dhanalaksmi Thirumana Mahal',
    'HM Mahal',
    'ST Jayalakshmi Mahal',
    'Sivasakthi Mahal',
    'T.K. Sadhasivam Mahal & Vasantha Thirumana Mandapam',
    'Chidambaram Marriage Hall',
    'U.R Mahal A/C',
    'Arise Marriage Hall',
    'Natesa Pillai Mahal',
    'Arunachala Gardens Marriage Hall',
    'Manimohan Thirumana Mahal',
    'ABS Mahal',
    'Selvi Mahal',
    'Sorna Durai Marriage Hall',
    'Vasu Marriage Hall',
    'PSR Mahal',
    'Selvarani Marriage Hall',
    'AKM Marriage Hall & Complex',
  ];

  late List<Booking> _bookings;
  List<Booking> get bookings => _bookings;

  late List<Review> _reviews;
  List<Review> get reviews => _reviews;

  late List<AppNotificationItem> _notifications;
  List<AppNotificationItem> get notifications => _notifications;

  void setSelectedLocation(String location) {
    if (_selectedLocation != location) {
      _selectedLocation = location;
      notifyListeners();
    }
  }

  bool matchesLocation(String vendorLocation, String selectedLocation) {
    if (selectedLocation.isEmpty || selectedLocation == 'All Locations') {
      return true;
    }
    final vendor = vendorLocation.trim().toLowerCase();
    final selected = selectedLocation.trim().toLowerCase();
    if (vendor == selected || vendor.contains(selected)) return true;
    final selectedPlaces = TamilNaduLocationCatalog.places.where(
      (place) =>
          place.city.toLowerCase() == selected ||
          place.district.toLowerCase() == selected,
    );
    final vendorPlace = TamilNaduLocationCatalog.places.where(
      (place) =>
          place.city.toLowerCase() == vendor ||
          place.district.toLowerCase() == vendor,
    );
    return selectedPlaces.any(
      (selectedPlace) => vendorPlace.any(
        (vendorPlace) => selectedPlace.district == vendorPlace.district,
      ),
    );
  }

  List<Booking> getVendorBookings() {
    final serviceIds = myServices.map((service) => service['id']).toSet();
    return _bookings
        .where(
          (booking) =>
              booking.vendorId == currentUserId ||
              serviceIds.contains(booking.vendorId),
        )
        .toList();
  }

  VendorEarningsSummary get vendorEarnings =>
      VendorEarningsSummary(bookings: getVendorBookings());

  void setCurrentRole(String role) {
    if (role != 'Customer' &&
        role != 'Wedding Vendor' &&
        role != 'Administrator') {
      return;
    }
    if (_currentRole != role) {
      _currentRole = role;
      notifyListeners();
    }
  }

  void setTamil(bool value) {
    if (_isTamil != value) {
      _isTamil = value;
      notifyListeners();
    }
  }

  void updateCustomerProfile(Map<String, dynamic> values) {
    _customerProfile = {..._customerProfile, ...values};
    notifyListeners();
  }

  void updateVendorProfile(Map<String, dynamic> values) {
    _vendorProfile = {..._vendorProfile, ...values};
    notifyListeners();
  }

  void toggleWishlist(String vendorId) {
    if (_wishlistVendorIds.contains(vendorId)) {
      _wishlistVendorIds.remove(vendorId);
    } else {
      _wishlistVendorIds.add(vendorId);
    }
    notifyListeners();
  }

  bool isWishlisted(String vendorId) => _wishlistVendorIds.contains(vendorId);

  List<Vendor> getVendorsForCurrentLocation({String? category}) {
    return _vendors.where((v) {
      final locationMatches = matchesLocation(v.location, _selectedLocation);
      final matchesCategory =
          category == null ||
          v.category.toLowerCase() == category.toLowerCase();
      return locationMatches && matchesCategory;
    }).toList();
  }

  List<Vendor> getFeaturedVendors() {
    return _vendors.where((v) => v.isFeatured).toList();
  }

  List<Vendor> getWishlistedVendors() {
    return _vendors.where((v) => _wishlistVendorIds.contains(v.id)).toList();
  }

  Vendor? getVendorById(String id) {
    try {
      return _vendors.firstWhere((v) => v.id == id);
    } catch (_) {
      return _vendors.isNotEmpty ? _vendors.first : null;
    }
  }

  List<MarriageHall> searchMarriageHalls({
    String query = '',
    String district = '',
    String town = '',
    String locality = '',
    String ac = '',
    double? maxBudget,
    int? minCapacity,
    double? minRating,
    String facility = '',
    bool sortByRating = false,
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    final normalizedDistrict = district.trim().toLowerCase();
    final normalizedTown = town.trim().toLowerCase();
    final normalizedLocality = locality.trim().toLowerCase();
    final normalizedFacility = facility.trim().toLowerCase();
    final matches = _marriageHalls.where((hall) {
      final queryMatches =
          normalizedQuery.isEmpty ||
          hall.name.toLowerCase().contains(normalizedQuery);
      final districtMatches =
          normalizedDistrict.isEmpty ||
          normalizedDistrict == 'all districts' ||
          hall.district.toLowerCase() == normalizedDistrict;
      final townMatches =
          normalizedTown.isEmpty ||
          normalizedTown == 'all towns' ||
          (normalizedTown == 'town pending'
              ? hall.town.isEmpty
              : hall.town.toLowerCase() == normalizedTown);
      final localityMatches =
          normalizedLocality.isEmpty ||
          normalizedLocality == 'all localities' ||
          (normalizedLocality == 'locality pending'
              ? hall.locality.isEmpty
              : hall.locality.toLowerCase() == normalizedLocality);
      final acMatches =
          ac.isEmpty ||
          ac == 'All AC' ||
          (hall.isVerified &&
              hall.isAc != null &&
              (ac == 'AC' ? hall.isAc! : !hall.isAc!));
      final budgetMatches =
          maxBudget == null ||
          (hall.isVerified && hall.budget != null && hall.budget! <= maxBudget);
      final capacityMatches =
          minCapacity == null ||
          (hall.isVerified &&
              hall.guestCapacity != null &&
              hall.guestCapacity! >= minCapacity);
      final ratingMatches =
          minRating == null ||
          (hall.isVerified && hall.rating != null && hall.rating! >= minRating);
      final facilityMatches =
          normalizedFacility.isEmpty ||
          normalizedFacility == 'all facilities' ||
          (hall.isVerified &&
              hall.facilities.any(
                (item) => item.toLowerCase() == normalizedFacility,
              ));
      return hall.isActive &&
          queryMatches &&
          districtMatches &&
          townMatches &&
          localityMatches &&
          acMatches &&
          budgetMatches &&
          capacityMatches &&
          ratingMatches &&
          facilityMatches;
    }).toList();
    if (sortByRating) {
      matches.sort((a, b) {
        final aRating = a.isVerified ? a.rating : null;
        final bRating = b.isVerified ? b.rating : null;
        if (aRating == null && bRating == null) {
          return a.name.compareTo(b.name);
        }
        if (aRating == null) return 1;
        if (bRating == null) return -1;
        return bRating.compareTo(aRating);
      });
    } else {
      matches.sort((a, b) => a.name.compareTo(b.name));
    }
    return matches;
  }

  MarriageHall? getMarriageHallById(String id) {
    for (final hall in _marriageHalls) {
      if (hall.id == id) return hall;
    }
    return null;
  }

  bool addMarriageHall(MarriageHall hall) {
    if (_currentRole != 'Administrator') return false;
    final normalizedName = _normalizeMarriageHallName(hall.name);
    if (_marriageHalls.any(
      (existing) => _normalizeMarriageHallName(existing.name) == normalizedName,
    )) {
      return false;
    }
    _marriageHalls.add(hall);
    notifyListeners();
    return true;
  }

  bool importGooglePlacesHall(GooglePlaceCandidate candidate) {
    if (_currentRole != 'Administrator') return false;
    final normalizedName = _normalizeMarriageHallName(candidate.name);
    if (candidate.placeId.isEmpty ||
        candidate.name.isEmpty ||
        _marriageHalls.any(
          (hall) =>
              hall.googlePlaceId == candidate.placeId ||
              _normalizeMarriageHallName(hall.name) == normalizedName,
        )) {
      return false;
    }
    final primaryPhoto = candidate.photos.isEmpty
        ? null
        : candidate.photos.first;
    _marriageHalls.add(
      MarriageHall(
        id: 'google-${candidate.placeId}',
        name: candidate.name,
        district: candidate.district,
        town: candidate.town,
        locality: candidate.locality,
        address: candidate.address,
        imageUrl: primaryPhoto?.url ?? '',
        phone: candidate.phone,
        whatsapp: '',
        mapsUrl: candidate.mapsUrl,
        rating: candidate.rating,
        isVerified: false,
        isContactVerified: false,
        isLocationVerified: candidate.hasCoordinates,
        isActive: true,
        claimStatus: 'none',
        ownerUserId: '',
        googlePlaceId: candidate.placeId,
        latitude: candidate.latitude,
        longitude: candidate.longitude,
        ratingCount: candidate.ratingCount,
        photos: candidate.photos,
        source: 'google_maps',
        status: MarriageHallStatus.importedFromGoogleMaps,
      ),
    );
    notifyListeners();
    return true;
  }

  bool updateMarriageHall(MarriageHall hall) {
    final index = _marriageHalls.indexWhere(
      (existing) => existing.id == hall.id,
    );
    if (index < 0) return false;
    final canManage =
        _currentRole == 'Administrator' ||
        (_currentRole == 'Wedding Vendor' &&
            _marriageHalls[index].isClaimApproved &&
            _marriageHalls[index].ownerUserId == currentUserId);
    if (!canManage) return false;
    final normalizedName = _normalizeMarriageHallName(hall.name);
    if (_marriageHalls.any(
      (existing) =>
          existing.id != hall.id &&
          _normalizeMarriageHallName(existing.name) == normalizedName,
    )) {
      return false;
    }
    _marriageHalls[index] = hall;
    notifyListeners();
    return true;
  }

  bool approveMarriageHall(String id) {
    if (_currentRole != 'Administrator') return false;
    final index = _marriageHalls.indexWhere((hall) => hall.id == id);
    if (index < 0) return false;
    _marriageHalls[index] = _marriageHalls[index].copyWith(
      isVerified: true,
      status: MarriageHallStatus.verifiedByHaventra,
    );
    notifyListeners();
    return true;
  }

  bool deactivateMarriageHall(String id) {
    if (_currentRole != 'Administrator') return false;
    final index = _marriageHalls.indexWhere((hall) => hall.id == id);
    if (index < 0) return false;
    _marriageHalls[index] = _marriageHalls[index].copyWith(
      isActive: false,
      status: MarriageHallStatus.inactive,
    );
    notifyListeners();
    return true;
  }

  bool rejectMarriageHall(String id) {
    if (_currentRole != 'Administrator') return false;
    final index = _marriageHalls.indexWhere((hall) => hall.id == id);
    if (index < 0) return false;
    _marriageHalls[index] = _marriageHalls[index].copyWith(
      isVerified: false,
      isActive: false,
      status: MarriageHallStatus.rejected,
    );
    notifyListeners();
    return true;
  }

  bool deleteMarriageHall(String id) {
    if (_currentRole != 'Administrator') return false;
    final before = _marriageHalls.length;
    _marriageHalls.removeWhere((hall) => hall.id == id);
    if (_marriageHalls.length == before) return false;
    notifyListeners();
    return true;
  }

  bool claimMarriageHall(String id) {
    if (_currentRole != 'Wedding Vendor') return false;
    final index = _marriageHalls.indexWhere((hall) => hall.id == id);
    if (index < 0 || _marriageHalls[index].isClaimPending) return false;
    if (_marriageHalls[index].isClaimApproved) return false;
    _marriageHalls[index] = _marriageHalls[index].copyWith(
      claimStatus: 'pending',
      ownerUserId: currentUserId,
    );
    notifyListeners();
    return true;
  }

  void submitMarriageHallEnquiry({
    required String hallId,
    required String customerName,
    required String contact,
    required String eventDate,
    required String message,
  }) {
    _marriageHallEnquiries.add({
      'id': 'MHE-${DateTime.now().millisecondsSinceEpoch}',
      'hallId': hallId,
      'customerName': customerName.trim(),
      'contact': contact.trim(),
      'eventDate': eventDate.trim(),
      'message': message.trim(),
      'submittedAt': DateTime.now(),
    });
    notifyListeners();
  }

  bool approveMarriageHallClaim(String id) {
    if (_currentRole != 'Administrator') return false;
    final index = _marriageHalls.indexWhere((hall) => hall.id == id);
    if (index < 0 || !_marriageHalls[index].isClaimPending) return false;
    _marriageHalls[index] = _marriageHalls[index].copyWith(
      claimStatus: 'approved',
    );
    notifyListeners();
    return true;
  }

  List<MarriageHall> get myMarriageHalls => _marriageHalls
      .where(
        (hall) => hall.isClaimApproved && hall.ownerUserId == currentUserId,
      )
      .toList();

  String _normalizeMarriageHallName(String name) =>
      name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  List<Review> getReviewsForVendor(String vendorId) {
    return _reviews.where((r) => r.vendorId == vendorId).toList();
  }

  Booking? getBookingById(String id) {
    try {
      return _bookings.firstWhere((booking) => booking.id == id);
    } catch (_) {
      return null;
    }
  }

  bool isDateAvailable(
    String vendorId,
    DateTime date, {
    String? excludeBookingId,
  }) {
    final normalized = DateTime(date.year, date.month, date.day);
    final blockedStatuses = {'Pending', 'Confirmed', 'Completed'};

    return !_bookings.any((booking) {
      if (booking.vendorId != vendorId) return false;
      if (booking.id == excludeBookingId) return false;

      final bookingDay = DateTime(
        booking.eventDate.year,
        booking.eventDate.month,
        booking.eventDate.day,
      );

      return bookingDay == normalized &&
          blockedStatuses.contains(booking.status);
    });
  }

  List<DateTime> getAvailableDatesForVendor(
    String vendorId, {
    int daysAhead = 60,
  }) {
    final today = DateTime.now();
    final dates = <DateTime>[];
    for (int i = 0; i < daysAhead; i++) {
      final date = DateTime(today.year, today.month, today.day + i);
      if (isDateAvailable(vendorId, date)) {
        dates.add(date);
      }
    }
    return dates;
  }

  List<Booking> getPendingBookingRequests({String? vendorId}) {
    return _bookings.where((booking) {
      final matchesVendor = vendorId == null || booking.vendorId == vendorId;
      return matchesVendor && booking.status == 'Pending';
    }).toList();
  }

  bool completeVendorBooking(String bookingId) {
    if (_currentRole != 'Wedding Vendor') return false;
    final serviceIds = myServices.map((service) => service['id']).toSet();
    final index = _bookings.indexWhere(
      (booking) =>
          booking.id == bookingId &&
          (booking.vendorId == currentUserId ||
              serviceIds.contains(booking.vendorId)) &&
          booking.status == 'Confirmed',
    );
    if (index < 0) return false;
    _bookings[index] = _bookings[index].copyWith(
      status: 'Completed',
      updatedAt: DateTime.now(),
    );
    notifyListeners();
    return true;
  }

  List<AppNotificationItem> get unreadNotifications =>
      _notifications.where((item) => !item.isRead).toList();

  void markNotificationRead(String id) {
    final index = _notifications.indexWhere((n) => n.id == id);
    if (index >= 0) {
      _notifications[index] = _notifications[index].copyWith(isRead: true);
      notifyListeners();
    }
  }

  void addBooking(Booking booking) {
    _bookings.insert(0, booking);
    notifyListeners();
  }

  Booking? submitBookingRequest({
    required String vendorId,
    required String hallName,
    required String customerName,
    required String customerContact,
    required DateTime bookingDate,
    required String requestedTime,
    required int guestCount,
    String customerMessage = '',
    String? packageName,
    String? venueLocation,
    String? vendorName,
    String? vendorCategory,
    String? vendorImage,
    double totalPrice = 0,
  }) {
    if (!isAuthenticated ||
        _currentRole != 'Customer' ||
        !isCustomerPhoneVerified) {
      return null;
    }
    final vendor = getVendorById(vendorId);
    if (vendor == null) return null;
    if (bookingDate.isBefore(
      DateTime.now().subtract(const Duration(days: 1)),
    )) {
      return null;
    }
    if (!isDateAvailable(vendorId, bookingDate)) {
      return null;
    }

    final bookingId = 'BK-${DateTime.now().millisecondsSinceEpoch % 9000000}';
    final newBooking = Booking(
      id: bookingId,
      vendorId: vendorId,
      vendorName: vendorName ?? vendor.name,
      vendorCategory: vendorCategory ?? vendor.category,
      vendorImage: vendorImage ?? vendor.heroImage,
      location: venueLocation ?? vendor.location,
      packageName: packageName ?? 'Standard Booking',
      eventDate: bookingDate,
      timeSlot: requestedTime,
      guestCount: guestCount,
      totalPrice: totalPrice,
      status: 'Pending',
      bookingDate: DateTime.now(),
      hallName: hallName,
      customerName: customerName,
      customerId: currentUserId,
      customerContact: customerContact,
      customerMessage: customerMessage,
      specialNotes: customerMessage,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    _bookings.insert(0, newBooking);
    _notifications.insert(
      0,
      AppNotificationItem(
        id: 'notify_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Booking request submitted',
        message:
            'Your request for ${vendor.name} on ${_formatDate(bookingDate)} is pending vendor review.',
        relatedBookingId: bookingId,
        createdAt: DateTime.now(),
      ),
    );
    _notifications.insert(
      0,
      AppNotificationItem(
        id: 'notify_vendor_${DateTime.now().millisecondsSinceEpoch}',
        title: 'New booking request',
        message:
            '$customerName requested ${vendor.name} on ${_formatDate(bookingDate)}.',
        relatedBookingId: bookingId,
        createdAt: DateTime.now(),
      ),
    );
    notifyListeners();
    return newBooking;
  }

  bool acceptBookingRequest(String bookingId) {
    if (_currentRole != 'Wedding Vendor' || !canPublishServices) return false;
    final booking = getBookingById(bookingId);
    if (booking == null) return false;
    if (!isDateAvailable(
      booking.vendorId,
      booking.eventDate,
      excludeBookingId: bookingId,
    )) {
      final otherConfirmed = _bookings.any((item) {
        if (item.id == bookingId) return false;
        final sameDay =
            item.vendorId == booking.vendorId &&
            item.eventDate.year == booking.eventDate.year &&
            item.eventDate.month == booking.eventDate.month &&
            item.eventDate.day == booking.eventDate.day;
        return sameDay && item.status == 'Confirmed';
      });
      if (otherConfirmed) {
        return false;
      }
    }

    final index = _bookings.indexWhere((item) => item.id == bookingId);
    if (index < 0) return false;
    _bookings[index] = _bookings[index].copyWith(
      status: 'Confirmed',
      vendorResponse: 'Accepted by vendor',
      updatedAt: DateTime.now(),
    );
    _notifications.insert(
      0,
      AppNotificationItem(
        id: 'notify_accept_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Booking accepted',
        message:
            'Your booking for ${booking.vendorName} on ${_formatDate(booking.eventDate)} has been confirmed.',
        relatedBookingId: bookingId,
        createdAt: DateTime.now(),
      ),
    );
    notifyListeners();
    return true;
  }

  bool declineBookingRequest(String bookingId, {String reason = ''}) {
    final index = _bookings.indexWhere((item) => item.id == bookingId);
    if (index < 0) return false;
    _bookings[index] = _bookings[index].copyWith(
      status: 'Declined',
      declineReason: reason,
      updatedAt: DateTime.now(),
    );
    _notifications.insert(
      0,
      AppNotificationItem(
        id: 'notify_decline_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Booking declined',
        message:
            'Your booking request for ${_bookings[index].vendorName} was declined${reason.isNotEmpty ? ': $reason' : ''}.',
        relatedBookingId: bookingId,
        createdAt: DateTime.now(),
      ),
    );
    notifyListeners();
    return true;
  }

  void addReview(Review review) {
    _reviews.insert(0, review);
    notifyListeners();
  }

  List<Booking> getCustomerBookings(String customerName) {
    return _bookings
        .where((booking) => booking.customerId == currentUserId)
        .toList();
  }

  List<Vendor> searchVendors(
    String query, {
    String? category,
    String? location,
    double? maxPrice,
    double? minRating,
  }) {
    return _vendors.where((v) {
      final matchesQuery =
          query.isEmpty ||
          v.name.toLowerCase().contains(query.toLowerCase()) ||
          v.category.toLowerCase().contains(query.toLowerCase()) ||
          v.location.toLowerCase().contains(query.toLowerCase());

      final matchesCategory =
          category == null ||
          category == 'All' ||
          v.category.toLowerCase() == category.toLowerCase();
      final isLocationMatch =
          location == null ||
          location == 'All' ||
          matchesLocation(v.location, location);
      final matchesPrice = maxPrice == null || v.startingPrice <= maxPrice;
      final matchesRating = minRating == null || v.rating >= minRating;

      return matchesQuery &&
          matchesCategory &&
          isLocationMatch &&
          matchesPrice &&
          matchesRating;
    }).toList();
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  void _initializeMarriageHalls() {
    final seenNames = <String>{};
    _marriageHalls = [];
    for (var index = 0; index < _initialMarriageHallNames.length; index++) {
      final name = _initialMarriageHallNames[index];
      final normalizedName = _normalizeMarriageHallName(name);
      if (!seenNames.add(normalizedName)) continue;
      _marriageHalls.add(
        MarriageHall(
          id: 'mh-${(index + 1).toString().padLeft(3, '0')}',
          name: name,
          district: 'Thiruvarur',
          town: '',
          locality: '',
          address: '',
          imageUrl: '',
          phone: '',
          whatsapp: '',
          mapsUrl: '',
          rating: null,
          isVerified: false,
          isContactVerified: false,
          isLocationVerified: false,
          isActive: true,
          claimStatus: 'none',
          ownerUserId: '',
        ),
      );
    }
  }

  void _initializeData() {
    _initializeMarriageHalls();
    _categories = [
      const ServiceCategory(
        id: 'c1',
        name: 'Marriage Halls',
        subtitle: 'Thiruvarur Marriage Halls',
        icon: Icons.castle_rounded,
        imageUrl: AppConstants.tamilWeddingHallImageUrl,
        vendorCount: 73,
        startingPrice: 75000,
        priceUnit: 'per day',
        isPopular: true,
      ),
      const ServiceCategory(
        id: 'c2',
        name: 'Photography',
        subtitle: 'Cinematic & Candid Moments',
        icon: Icons.camera_alt_rounded,
        imageUrl: AppConstants.tamilNadaswaramImageUrl,
        vendorCount: 56,
        startingPrice: 40000,
        priceUnit: 'per event',
        isPopular: true,
      ),
      const ServiceCategory(
        id: 'c3',
        name: 'Catering',
        subtitle: 'Authentic Traditional Feasts',
        icon: Icons.restaurant_menu_rounded,
        imageUrl: AppConstants.tamilFeastImageUrl,
        vendorCount: 38,
        startingPrice: 350,
        priceUnit: 'per plate',
        isPopular: true,
      ),
      const ServiceCategory(
        id: 'c4',
        name: 'Decoration',
        subtitle: 'Floral & Thematic Stages',
        icon: Icons.auto_awesome_rounded,
        imageUrl: AppConstants.tamilKolamImageUrl,
        vendorCount: 45,
        startingPrice: 30000,
        priceUnit: 'per setup',
        isPopular: true,
      ),
      const ServiceCategory(
        id: 'c5',
        name: 'Makeup',
        subtitle: 'Bridal & Groom Styling',
        icon: Icons.brush_rounded,
        imageUrl: AppConstants.tamilWeddingHallImageUrl,
        vendorCount: 29,
        startingPrice: 15000,
        priceUnit: 'per session',
      ),
      const ServiceCategory(
        id: 'c6',
        name: 'Bridal Wear',
        subtitle: 'Pure Kanchipuram Silks',
        icon: Icons.woman_rounded,
        imageUrl: AppConstants.tamilWeddingHallImageUrl,
        vendorCount: 24,
        startingPrice: 18000,
        priceUnit: 'starting from',
      ),
      const ServiceCategory(
        id: 'c7',
        name: 'Groom Wear',
        subtitle: 'Royal Sherwanis & Silk Dhotis',
        icon: Icons.man_rounded,
        imageUrl: AppConstants.tamilWeddingHallImageUrl,
        vendorCount: 18,
        startingPrice: 12000,
        priceUnit: 'starting from',
      ),
      const ServiceCategory(
        id: 'c8',
        name: 'Wedding Invitations',
        subtitle: 'Traditional & Digital Cards',
        icon: Icons.mark_email_read_rounded,
        imageUrl: AppConstants.tamilKolamImageUrl,
        vendorCount: 31,
        startingPrice: 45,
        priceUnit: 'per card',
      ),
      const ServiceCategory(
        id: 'c9',
        name: 'Other Wedding Services',
        subtitle: 'Nadaswaram, DJ, Vintage Cars',
        icon: Icons.celebration_rounded,
        imageUrl: AppConstants.tamilNadaswaramImageUrl,
        vendorCount: 22,
        startingPrice: 10000,
        priceUnit: 'per service',
      ),
    ];

    _locations = [
      const ServiceLocation(
        id: 'loc_thiruvarur',
        name: 'Thiruvarur',
        district: 'Thiruvarur District',
        tagline: 'The Temple Chariot Capital & Heritage Mandapams',
        description:
            'Famous for grand classical marriage halls, rich heritage rituals, and temple view wedding setups.',
        totalVendors: 68,
        weddingHallsCount: 22,
        imageUrl: AppConstants.tamilWeddingHallImageUrl,
        isFeatured: true,
      ),
      const ServiceLocation(
        id: 'loc_nagapattinam',
        name: 'Nagapattinam',
        district: 'Nagapattinam District',
        tagline: 'Coastal Elegance & Grand Seaside Celebrations',
        description:
            'Vibrant coastal destination offering modern convention centers and beachside wedding venues.',
        totalVendors: 54,
        weddingHallsCount: 18,
        imageUrl: AppConstants.tamilKolamImageUrl,
        isFeatured: true,
      ),
      const ServiceLocation(
        id: 'loc_thanjavur',
        name: 'Thanjavur',
        district: 'Thanjavur District',
        tagline: 'The Chola Royal Capital of Weddings',
        description:
            'The pinnacle of Cauvery Delta luxury, housing palatial mandapams, premier silk ateliers, and legendary feasts.',
        totalVendors: 112,
        weddingHallsCount: 38,
        imageUrl: AppConstants.tamilNadaswaramImageUrl,
        isFeatured: true,
      ),
      const ServiceLocation(
        id: 'loc_mayiladuthurai',
        name: 'Mayiladuthurai',
        district: 'Mayiladuthurai District',
        tagline: 'Traditional Delta Sacred Union Hub',
        description:
            'Renowned for Vedic traditional ceremonies, classic Cauvery riverbank venues, and authentic culinary masters.',
        totalVendors: 49,
        weddingHallsCount: 16,
        imageUrl: AppConstants.tamilFeastImageUrl,
      ),
      const ServiceLocation(
        id: 'loc_thiruthuraipoondi',
        name: 'Thiruthuraipoondi',
        district: 'Thiruvarur District',
        tagline: 'Serene Green Weddings & Classic Delta Halls',
        description:
            'Peaceful community celebration centers with spacious open-air grounds, heritage architecture, and personal care.',
        totalVendors: 32,
        weddingHallsCount: 12,
        imageUrl: AppConstants.tamilNadaswaramImageUrl,
      ),
      ...TamilNaduLocationCatalog.places
          .where(
            (place) => !const {
              'thiruvarur',
              'nagapattinam',
              'thanjavur',
            }.contains(place.city.toLowerCase()),
          )
          .map(
            (place) => ServiceLocation(
              id: 'loc_${place.id}',
              name: place.city,
              district: '${place.district} District',
              tagline: 'Wedding services across ${place.district} District',
              description:
                  'Discover wedding professionals serving ${place.city} and nearby areas.',
              totalVendors: 0,
              weddingHallsCount: 0,
              imageUrl: AppConstants.tamilWeddingHallImageUrl,
            ),
          ),
    ];

    _vendors = [
      Vendor(
        id: 'v1',
        name: 'Raja Rajan Royal Palace',
        category: 'Wedding Halls',
        location: 'Thiruvarur',
        rating: 4.9,
        reviewCount: 148,
        startingPrice: 120000,
        priceUnit: 'per day',
        isFeatured: true,
        isVerified: true,
        heroImage: AppConstants.tamilWeddingHallImageUrl,
        galleryImages: [
          AppConstants.tamilWeddingHallImageUrl,
          AppConstants.tamilKolamImageUrl,
          AppConstants.tamilNadaswaramImageUrl,
        ],
        description:
            'A palatial wedding hall in the heart of Thiruvarur featuring majestic Dravidian pillars, high-capacity centralized air conditioning, executive bridal suites, and sprawling dining halls accommodating up to 1,500 guests.',
        address: 'Bazaar Street, Near Thyagaraja Temple, Thiruvarur, TN 610001',
        phone: '+91 94431 88920',
        email: 'info@rajarajanpalace.com',
        experienceYears: 14,
        amenities: [
          'Central Air Conditioning',
          'Valet Parking (200 Cars)',
          '12 Deluxe Guest Rooms',
          'Full Power Backup',
          'Spacious Veg & Non-Veg Dining',
          'Bridal Luxury Suite',
        ],
        capacity: 1500,
        packages: [
          const VendorPackage(
            id: 'p1_1',
            name: 'Classic Auspicious Package',
            price: 120000,
            description:
                'Full day hall booking with essential lighting and 4 air-conditioned guest rooms.',
            features: [
              'Hall access for 24 hours',
              '4 AC guest rooms',
              'Standard audio system',
              'Basic stage lighting',
              'Valet parking assistance',
            ],
          ),
          const VendorPackage(
            id: 'p1_2',
            name: 'Royal Heritage Package',
            price: 175000,
            description:
                'Comprehensive package with all 12 deluxe rooms, full generator diesel, and premium stage lighting.',
            features: [
              'Hall access for 36 hours',
              'All 12 AC guest rooms',
              'Bridal suite with makeup vanity',
              'JBL line-array sound',
              'Generator running cost included',
              'Dedicated security crew',
            ],
            isPopular: true,
          ),
          const VendorPackage(
            id: 'p1_3',
            name: 'Imperial Delta Grand Package',
            price: 240000,
            description:
                'Ultimate royal package including red carpet entry, floral entrance canopy, and 48-hour access.',
            features: [
              '48 hours access for Muhurtham & Reception',
              'Full luxury suites',
              'Chandelier stage illumination',
              'Concierge manager on site',
              'Complimentary dining hall decor',
            ],
          ),
        ],
      ),
      Vendor(
        id: 'v2',
        name: 'Kalyana Virundhu Catering Masters',
        category: 'Catering',
        location: 'Thiruvarur',
        rating: 4.8,
        reviewCount: 215,
        startingPrice: 420,
        priceUnit: 'per plate',
        isFeatured: true,
        isVerified: true,
        heroImage: AppConstants.tamilFeastImageUrl,
        galleryImages: [
          AppConstants.tamilFeastImageUrl,
          AppConstants.tamilWeddingHallImageUrl,
        ],
        description:
            'Iconic Delta wedding caterers serving heavenly 32-item traditional banana leaf feasts, signature Thiruvarur Asoka Halwa, and royal Chettinad/Mughlai reception spreads prepared by veteran master chefs.',
        address: 'Railway Station Road, Thiruvarur',
        phone: '+91 98424 55102',
        email: 'virundhu@artigencehub.com',
        experienceYears: 22,
        amenities: [
          '100% Traditional Banana Leaf',
          'Live Dosa & Appam Counters',
          'Signature Asoka Halwa',
          'Trained Uniformed Waitstaff',
          'Mineral Water Dispensers',
        ],
        capacity: 3000,
        packages: [
          const VendorPackage(
            id: 'p2_1',
            name: 'Traditional 24-Item Ela Sappadu',
            price: 420,
            description:
                'Authentic pure vegetarian feast with 2 payasams, vadas, sweets, and variety rice.',
            features: [
              '24 Traditional Items',
              'Thiruvarur Asoka Halwa',
              'Paruppu Payasam & Paal Payasam',
              'Live Hot Medu Vada',
              'Uniformed servers',
            ],
          ),
          const VendorPackage(
            id: 'p2_2',
            name: 'Royal Cauvery Grand Feast',
            price: 580,
            description:
                'Grand 32-item royal feast including welcome drinks, dry fruit payasam, and ice cream counter.',
            features: [
              '32 Royal Items',
              'Welcome mocktail corner',
              'Elaneer Payasam & Badam Halwa',
              'Live Podi Dosa & Poori',
              'Dessert & Ice cream stall',
            ],
            isPopular: true,
          ),
        ],
      ),
      Vendor(
        id: 'v3',
        name: 'Golden Lens Wedding Cinematography',
        category: 'Photography',
        location: 'Thanjavur',
        rating: 4.95,
        reviewCount: 96,
        startingPrice: 65000,
        priceUnit: 'per event',
        isFeatured: true,
        isVerified: true,
        heroImage: AppConstants.tamilNadaswaramImageUrl,
        galleryImages: [
          AppConstants.tamilNadaswaramImageUrl,
          AppConstants.tamilWeddingHallImageUrl,
        ],
        description:
            'Award-winning wedding storytellers specializing in cinematic wedding films, 4K aerial drone coverage, and timeless candid portraiture infused with the royal heritage essence of Thanjavur.',
        address: 'South Main Street, Near Brihadeeswara Temple, Thanjavur',
        phone: '+91 97890 12345',
        email: 'stories@goldenlensweddings.com',
        experienceYears: 9,
        amenities: [
          'Dual 4K Sony FX3 Cameras',
          'DJI Mavic 3 Drone Aerials',
          'Live YouTube / LED Streaming',
          'Candid Specialists',
          'Leather Bound Premium Albums',
        ],
        packages: [
          const VendorPackage(
            id: 'p3_1',
            name: 'Classic Moments Package',
            price: 65000,
            description:
                '1 Traditional Photographer + 1 Traditional Videographer for Reception and Muhurtham.',
            features: [
              '2 Full Sessions',
              'Full HD Edited Video',
              '300-page photo album',
              'All raw photos in pen drive',
            ],
          ),
          const VendorPackage(
            id: 'p3_2',
            name: 'Cinematic Royal Package',
            price: 110000,
            description:
                '2 Candid Photographers + 2 Cinematographers + 4K Drone + Same-Day Teaser Video.',
            features: [
              'Candid & Traditional Coverage',
              '4K Drone Aerial Shoots',
              '3-5 Minute Cinematic Wedding Film',
              '2 Handcrafted Leather Albums',
              'Complimentary Pre-wedding Shoot',
            ],
            isPopular: true,
          ),
        ],
      ),
      Vendor(
        id: 'v4',
        name: 'Cauvery Delta Grand Convention Center',
        category: 'Wedding Halls',
        location: 'Nagapattinam',
        rating: 4.7,
        reviewCount: 88,
        startingPrice: 95000,
        priceUnit: 'per day',
        isFeatured: false,
        isVerified: true,
        heroImage: AppConstants.tamilWeddingHallImageUrl,
        galleryImages: [
          AppConstants.tamilWeddingHallImageUrl,
          AppConstants.tamilKolamImageUrl,
        ],
        description:
            'Modern beach-side convention hall near Velankanni-Nagapattinam highway. Boasts 1,800-seater auditorium, green lawn for open-air receptions, and 16 ocean-facing guest rooms.',
        address: 'ECR Main Road, Nagapattinam, TN',
        phone: '+91 94422 77610',
        email: 'contact@cauveryconvention.com',
        experienceYears: 7,
        amenities: [
          '1800 Guest Seating',
          'Open Air Lawn Area',
          'Ocean Breeze Balcony',
          '16 AC Deluxe Rooms',
          'Generator 250 KVA',
          'Spacious Buffet Pavilion',
        ],
        capacity: 1800,
        packages: [
          const VendorPackage(
            id: 'p4_1',
            name: 'Standard AC Hall Rental',
            price: 95000,
            description:
                'Air conditioned hall and dining with 6 guest rooms for 24 hours.',
            features: [
              'Full AC auditorium',
              '6 Deluxe AC rooms',
              'Dedicated catering kitchen',
              'Standard parking lot',
            ],
          ),
        ],
      ),
      Vendor(
        id: 'v5',
        name: 'Aparna Royal Bridal Makeover',
        category: 'Makeup',
        location: 'Thanjavur',
        rating: 4.9,
        reviewCount: 112,
        startingPrice: 18000,
        priceUnit: 'per session',
        isFeatured: true,
        isVerified: true,
        heroImage: AppConstants.tamilWeddingHallImageUrl,
        galleryImages: [
          AppConstants.tamilWeddingHallImageUrl,
          AppConstants.tamilKolamImageUrl,
        ],
        description:
            'Certified HD & Airbrush Bridal Makeup Artist skilled in traditional South Indian bridal looks, muhurtham saree draping, floral hair jadai, and modern reception glam.',
        address: 'Medical College Road, Thanjavur',
        phone: '+91 98940 33411',
        email: 'aparna@royalmakeover.in',
        experienceYears: 8,
        amenities: [
          'HD & Airbrush Makeup',
          'International Cosmetics (MAC, Huda)',
          'Intricate Jasmine Flower Jadai',
          'Silk Saree Draping Perfection',
          'On-Venue Travel Included',
        ],
        packages: [
          const VendorPackage(
            id: 'p5_1',
            name: 'Muhurtham HD Bridal Look',
            price: 18000,
            description:
                'Complete bridal transformation including hair styling, flower setting, saree draping, and jewelry setting.',
            features: [
              'HD makeup finish',
              'Traditional bridal hair jadai',
              'Kanchipuram saree draping',
              'Lens & eyelash application',
            ],
          ),
          const VendorPackage(
            id: 'p5_2',
            name: 'Twin Muhurtham + Reception Glow',
            price: 32000,
            description:
                'Two complete makeover sessions for Muhurtham (Vedic Royal) and Reception (Western Glam).',
            features: [
              '2 Full makeover sessions',
              'Airbrush premium foundation',
              'Mother of bride complimentary touch-up',
              'Premium false lashes & lenses',
            ],
            isPopular: true,
          ),
        ],
      ),
      Vendor(
        id: 'v6',
        name: 'Brindhavan Floral Stage Decors',
        category: 'Decoration',
        location: 'Mayiladuthurai',
        rating: 4.85,
        reviewCount: 74,
        startingPrice: 38000,
        priceUnit: 'per setup',
        isFeatured: true,
        isVerified: true,
        heroImage: AppConstants.tamilKolamImageUrl,
        galleryImages: [
          AppConstants.tamilKolamImageUrl,
          AppConstants.tamilWeddingHallImageUrl,
        ],
        description:
            'Specialists in fragrant fresh lotus, marigold, and tuberose floral mandapams, LED backdrop designs, majestic archways, and royal pathway candle stands.',
        address: 'Kutchery Road, Mayiladuthurai',
        phone: '+91 97871 44520',
        email: 'brindhavan@decors.com',
        experienceYears: 11,
        amenities: [
          'Fresh Exotic Flowers',
          'Custom 3D Stage Concepts',
          'Illuminated LED Entryway Arch',
          'Traditional Brass Lamp Arrangements',
          'Photobooth Corners',
        ],
        packages: [
          const VendorPackage(
            id: 'p6_1',
            name: 'Temple Lotus Mandapam Setup',
            price: 38000,
            description:
                'Divine temple-themed mandapam with fresh lotuses, marigold strings, and traditional Vilakku setup.',
            features: [
              '20ft x 12ft Mandapam Stage',
              'Fresh natural flowers',
              'Grand entrance arch',
              'Couple chairs in royal gold',
            ],
          ),
        ],
      ),
      Vendor(
        id: 'v7',
        name: 'Cholan Heritage Bridal Silks',
        category: 'Bridal Wear',
        location: 'Thanjavur',
        rating: 4.9,
        reviewCount: 160,
        startingPrice: 22000,
        priceUnit: 'starting from',
        isFeatured: true,
        isVerified: true,
        heroImage: AppConstants.tamilWeddingHallImageUrl,
        galleryImages: [AppConstants.tamilWeddingHallImageUrl],
        description:
            'Handcrafted pure zari Kanchipuram and Thirubuvanam silk sarees woven with timeless temple borders, peacock motifs, and bridal muhurtham colorways.',
        address: 'East Gate, Thanjavur, TN',
        phone: '+91 94432 99012',
        email: 'sales@cholanheritage.com',
        experienceYears: 30,
        amenities: [
          'Silk Mark Certified',
          'Custom Zari Inscriptions',
          'Private Bridal Lounge',
          'Designer Blouse Tailoring Support',
        ],
        packages: [
          const VendorPackage(
            id: 'p7_1',
            name: 'Royal Muhurtham Kanchipuram Saree',
            price: 22000,
            description:
                'Pure double-warp silk with real gold silver tested zari and bridal motifs.',
            features: [
              'Pure Mulberry Silk',
              'Silk Mark Authorized Certificate',
              'Matching unstitched designer blouse piece',
            ],
          ),
        ],
      ),
      Vendor(
        id: 'v8',
        name: 'Maharaja Groom Wear & Turbans',
        category: 'Groom Wear',
        location: 'Thiruvarur',
        rating: 4.75,
        reviewCount: 65,
        startingPrice: 14000,
        priceUnit: 'starting from',
        isFeatured: false,
        isVerified: true,
        heroImage: AppConstants.tamilWeddingHallImageUrl,
        galleryImages: [AppConstants.tamilWeddingHallImageUrl],
        description:
            'Bespoke silk dhotis, angavastrams with real zari borders, royal velvet sherwanis, jodhpuri suits, and customized wedding turbans for grooms.',
        address: 'Kamalalayam North Bank, Thiruvarur',
        phone: '+91 98421 11234',
        email: 'contact@maharajagroom.com',
        experienceYears: 12,
        amenities: [
          'Pure Silk Pattu Dhotis',
          'Hand-embroidered Sherwanis',
          'Custom Turban & Safa Tying',
          'Express Alteration Service',
        ],
        packages: [
          const VendorPackage(
            id: 'p8_1',
            name: 'Vedic Groom Silk Set',
            price: 14000,
            description:
                'Pure silk 8-muzham dhoti + 4-muzham angavastram with 2-inch Mayilkan gold border.',
            features: [
              'Pure silk dhoti & angavastram',
              'Matching silk shirt fabric',
              'Gold brooch ornament',
            ],
          ),
        ],
      ),
      Vendor(
        id: 'v9',
        name: 'Shree Krishna Wedding Invites & Crafts',
        category: 'Wedding Invitations',
        location: 'Mayiladuthurai',
        rating: 4.8,
        reviewCount: 89,
        startingPrice: 55,
        priceUnit: 'per card',
        isFeatured: false,
        isVerified: true,
        heroImage: AppConstants.tamilKolamImageUrl,
        galleryImages: [AppConstants.tamilKolamImageUrl],
        description:
            'Gold-foiled traditional laser-cut marriage invitations, luxury box invites with dry fruits, and animated video e-invitations with RSVP links.',
        address: 'Pattamangala Street, Mayiladuthurai',
        phone: '+91 94435 44881',
        email: 'orders@shreekrishnacards.com',
        experienceYears: 16,
        amenities: [
          'Custom Laser Cut Designs',
          'Real Gold Foil Stamping',
          'Digital Video Invite Included',
          'Eco-friendly Seed Paper Options',
        ],
        packages: [
          const VendorPackage(
            id: 'p9_1',
            name: 'Royal Gold Foil Invitation (100 Cards)',
            price: 5500,
            description:
                'Textured ivory card stock with rich gold foil religious motifs and matching inserts.',
            features: [
              '100 Premium cards & envelopes',
              'Tamil & English bilingual typesetting',
              'Digital PDF invite complimentary',
            ],
          ),
        ],
      ),
      Vendor(
        id: 'v10',
        name: 'Cauvery Classic Nadaswaram & Melam Troupe',
        category: 'Other Wedding Services',
        location: 'Thiruthuraipoondi',
        rating: 4.9,
        reviewCount: 52,
        startingPrice: 25000,
        priceUnit: 'per session',
        isFeatured: false,
        isVerified: true,
        heroImage: AppConstants.tamilNadaswaramImageUrl,
        galleryImages: [AppConstants.tamilNadaswaramImageUrl],
        description:
            'Renowned traditional music ensemble performing authentic auspicious ragas for Muhurtham, Oonjal, Kasi Yatrai, and evening receptions.',
        address: 'Temple Street, Thiruthuraipoondi',
        phone: '+91 97860 66722',
        email: 'melam@cauverytunes.com',
        experienceYears: 25,
        amenities: [
          'Master Nadaswaram Artistes',
          'Thavil & Shruthi Ensemble',
          'Custom Muhurtham Ragas',
          'All Religious Ritual Expertise',
        ],
        packages: [
          const VendorPackage(
            id: 'p10_1',
            name: 'Complete Muhurtham Ensemble (5 Artistes)',
            price: 25000,
            description:
                '2 Nadaswaram + 2 Thavil + 1 Talam/Shruthi from pre-dawn Muhurtham through reception.',
            features: [
              '5 Artistes ensemble',
              'Traditional temple tunes',
              'Microphone setup included',
            ],
          ),
        ],
      ),
    ];

    _bookings = [
      Booking(
        id: 'BK-78901',
        vendorId: 'v1',
        vendorName: 'Raja Rajan Royal Palace',
        vendorCategory: 'Wedding Halls',
        vendorImage: AppConstants.tamilWeddingHallImageUrl,
        location: 'Thiruvarur',
        packageName: 'Royal Heritage Package',
        eventDate: DateTime.now().add(const Duration(days: 75)),
        timeSlot: 'Morning Muhurtham (05:30 AM - 12:00 PM)',
        guestCount: 1200,
        totalPrice: 175000,
        status: 'Confirmed',
        bookingDate: DateTime.now().subtract(const Duration(days: 3)),
        specialNotes: 'Require early access to bridal suite at 4 AM.',
        hallName: 'Raja Rajan Royal Palace',
        customerName: 'Ananya & Vignesh',
        customerContact: '+91 98400 12345',
        customerMessage: 'Need early access to bridal suite at 4 AM.',
      ),
      Booking(
        id: 'BK-78902',
        vendorId: 'v2',
        vendorName: 'Kalyana Virundhu Catering Masters',
        vendorCategory: 'Catering',
        vendorImage: AppConstants.tamilFeastImageUrl,
        location: 'Thiruvarur',
        packageName: 'Royal Cauvery Grand Feast',
        eventDate: DateTime.now().add(const Duration(days: 85)),
        timeSlot: 'Lunch Feast (11:30 AM - 03:30 PM)',
        guestCount: 800,
        totalPrice: 464000,
        status: 'Confirmed',
        bookingDate: DateTime.now().subtract(const Duration(days: 2)),
        specialNotes: 'Double serving of Thiruvarur Asoka Halwa requested.',
        hallName: 'Kalyana Virundhu Catering Masters',
        customerName: 'Meenakshi & Aravind',
        customerContact: '+91 91111 00000',
        customerMessage: 'Double serving of Asoka Halwa requested.',
      ),
    ];

    _notifications = [
      AppNotificationItem(
        id: 'n1',
        title: 'Booking request submitted',
        message:
            'Your request for Raja Rajan Royal Palace is pending vendor review.',
        relatedBookingId: 'BK-78901',
        createdAt: DateTime.now().subtract(const Duration(hours: 3)),
        isRead: false,
      ),
      AppNotificationItem(
        id: 'n2',
        title: 'Booking accepted',
        message:
            'Your booking for Kalyana Virundhu Catering Masters has been confirmed.',
        relatedBookingId: 'BK-78902',
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
        isRead: true,
      ),
    ];

    _reviews = [
      const Review(
        id: 'r1',
        vendorId: 'v1',
        userName: 'Suresh & Preeti',
        userAvatar:
            'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=200&q=80',
        rating: 5.0,
        date: '2 weeks ago',
        comment:
            'Raja Rajan Royal Palace made our wedding in Thiruvarur feel like a dream! The air conditioning handled 1,300 guests effortlessly, and the bridal rooms were so comfortable and opulent.',
        serviceUsed: 'Wedding Hall (Full Muhurtham)',
        weddingDate: 'August 2026',
        helpfulCount: 24,
      ),
      const Review(
        id: 'r2',
        vendorId: 'v1',
        userName: 'Karthik Narayanan',
        userAvatar:
            'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=200&q=80',
        rating: 4.8,
        date: '1 month ago',
        comment:
            'Very professional management. Ample parking space which is rare in temple towns. The lighting and grand chandelier on the stage were stellar in our photos.',
        serviceUsed: 'Royal Heritage Package',
        weddingDate: 'July 2026',
        helpfulCount: 15,
      ),
      const Review(
        id: 'r3',
        vendorId: 'v2',
        userName: 'Meenakshi Sundaram',
        userAvatar:
            'https://images.unsplash.com/photo-1544005313-94ddf0286df2?auto=format&fit=crop&w=200&q=80',
        rating: 5.0,
        date: '3 weeks ago',
        comment:
            'The Asoka Halwa and Elaneer Payasam were the talk of the entire marriage! Guests from Chennai are still raving about the authentic Delta taste.',
        serviceUsed: 'Royal Cauvery Grand Feast',
        weddingDate: 'August 2026',
        helpfulCount: 38,
      ),
      const Review(
        id: 'r4',
        vendorId: 'v3',
        userName: 'Anand & Divya',
        userAvatar:
            'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=200&q=80',
        rating: 5.0,
        date: '3 weeks ago',
        comment:
            'Golden Lens delivered a masterpiece film. The drone shots of the Thanjavur temple and our muhurtham brought tears to our families. Highly recommended!',
        serviceUsed: 'Cinematic Royal Package',
        weddingDate: 'July 2026',
        helpfulCount: 19,
      ),
    ];
  }
}
