import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/marriage_hall.dart';

class GooglePlaceCandidate {
  const GooglePlaceCandidate({
    required this.placeId,
    required this.name,
    this.district = '',
    this.town = '',
    this.locality = '',
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.rating,
    required this.ratingCount,
    required this.phone,
    required this.mapsUrl,
    required this.photos,
  });

  final String placeId;
  final String name;
  final String district;
  final String town;
  final String locality;
  final String address;
  final double? latitude;
  final double? longitude;
  final double? rating;
  final int? ratingCount;
  final String phone;
  final String mapsUrl;
  final List<MarriageHallPhoto> photos;

  bool get hasCoordinates => latitude != null && longitude != null;

  factory GooglePlaceCandidate.fromJson(Map<String, dynamic> json) {
    final photosJson = json['photos'] as List? ?? const [];
    return GooglePlaceCandidate(
      placeId: json['place_id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      district: json['district'] as String? ?? '',
      town: json['town'] as String? ?? '',
      locality: json['locality'] as String? ?? '',
      address:
          json['formatted_address'] as String? ??
          json['address'] as String? ??
          '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      rating: (json['rating'] as num?)?.toDouble(),
      ratingCount:
          json['user_rating_count'] as int? ?? json['rating_count'] as int?,
      phone:
          json['phone'] as String? ??
          json['formatted_phone_number'] as String? ??
          '',
      mapsUrl:
          json['maps_url'] as String? ??
          json['google_maps_url'] as String? ??
          '',
      photos: photosJson
          .whereType<Map>()
          .map(
            (photo) =>
                MarriageHallPhoto.fromJson(Map<String, dynamic>.from(photo)),
          )
          .toList(),
    );
  }
}

class GooglePlacesException implements Exception {
  const GooglePlacesException(this.message);
  final String message;

  @override
  String toString() => message;
}

abstract interface class GooglePlacesService {
  Future<List<GooglePlaceCandidate>> searchMarriageHalls({
    required String district,
    String query,
  });

  Future<GooglePlaceCandidate?> getPlaceDetails(String placeId);
}

class GooglePlacesServiceProvider {
  GooglePlacesServiceProvider._();

  static GooglePlacesService _service = const UnconfiguredGooglePlacesService();

  static GooglePlacesService get current => _service;

  static void configure(GooglePlacesService service) {
    _service = service;
  }

  static void configureBackend({required String baseUrl, String? authToken}) {
    configure(
      BackendGooglePlacesService(baseUrl: baseUrl, authToken: authToken),
    );
  }
}

class UnconfiguredGooglePlacesService implements GooglePlacesService {
  const UnconfiguredGooglePlacesService();

  @override
  Future<List<GooglePlaceCandidate>> searchMarriageHalls({
    required String district,
    String query = '',
  }) async {
    throw const GooglePlacesException(
      'Google Places backend is not configured.',
    );
  }

  @override
  Future<GooglePlaceCandidate?> getPlaceDetails(String placeId) async {
    throw const GooglePlacesException(
      'Google Places backend is not configured.',
    );
  }
}

class BackendGooglePlacesService implements GooglePlacesService {
  const BackendGooglePlacesService({
    required this.baseUrl,
    this.authToken,
    this.client,
  });

  final String baseUrl;
  final String? authToken;
  final http.Client? client;

  @override
  Future<List<GooglePlaceCandidate>> searchMarriageHalls({
    required String district,
    String query = '',
  }) async {
    final uri = Uri.parse('$baseUrl/google-places/search').replace(
      queryParameters: {
        'district': district,
        if (query.trim().isNotEmpty) 'query': query.trim(),
      },
    );
    final response = await _request(uri);
    final places = response['places'] as List? ?? const [];
    return places
        .whereType<Map>()
        .map(
          (place) =>
              GooglePlaceCandidate.fromJson(Map<String, dynamic>.from(place)),
        )
        .toList();
  }

  @override
  Future<GooglePlaceCandidate?> getPlaceDetails(String placeId) async {
    final uri = Uri.parse('$baseUrl/google-places/place/$placeId');
    final response = await _request(uri);
    final place = response['place'];
    if (place is! Map) return null;
    return GooglePlaceCandidate.fromJson(Map<String, dynamic>.from(place));
  }

  Future<Map<String, dynamic>> _request(Uri uri) async {
    final httpClient = client ?? http.Client();
    try {
      final response = await httpClient.get(
        uri,
        headers: {
          'Accept': 'application/json',
          if (authToken != null && authToken!.isNotEmpty)
            'Authorization': 'Bearer $authToken',
        },
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw GooglePlacesException(
          'Google Places request failed (${response.statusCode}).',
        );
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) {
        throw const GooglePlacesException(
          'Google Places backend returned an invalid response.',
        );
      }
      return Map<String, dynamic>.from(decoded);
    } on GooglePlacesException {
      rethrow;
    } catch (_) {
      throw const GooglePlacesException(
        'Network error. Check the Google Places backend connection.',
      );
    } finally {
      if (client == null) httpClient.close();
    }
  }
}
