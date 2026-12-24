import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:haventra_wedding_planner/data/services/google_places_service.dart';

void main() {
  test('backend Google Places service parses search and details', () async {
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/search')) {
        return http.Response(
          jsonEncode({
            'places': [
              {
                'place_id': 'place-1',
                'name': 'Test Hall',
                'district': 'Thiruvarur',
                'town': 'Thiruvarur',
                'locality': 'Test locality',
                'formatted_address': 'Test address',
                'latitude': 10.766,
                'longitude': 79.636,
                'rating': 4.6,
                'user_rating_count': 42,
                'formatted_phone_number': '+91 90000 00000',
                'google_maps_url': 'https://maps.google.com/test',
                'photos': [
                  {
                    'url': 'https://example.test/photo.jpg',
                    'attribution': 'Photo by Test Author',
                    'original_url': 'https://maps.google.com/photo',
                  },
                ],
              },
            ],
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'place': {
            'place_id': 'place-1',
            'name': 'Test Hall',
            'district': 'Thiruvarur',
            'town': 'Thiruvarur',
            'locality': 'Test locality',
            'formatted_address': 'Test address',
            'latitude': 10.766,
            'longitude': 79.636,
            'rating': 4.6,
            'user_rating_count': 42,
            'formatted_phone_number': '+91 90000 00000',
            'google_maps_url': 'https://maps.google.com/test',
            'photos': [],
          },
        }),
        200,
      );
    });
    final service = BackendGooglePlacesService(
      baseUrl: 'https://backend.example.test',
      client: client,
    );

    final results = await service.searchMarriageHalls(district: 'Thiruvarur');
    expect(results, hasLength(1));
    expect(results.first.placeId, 'place-1');
    expect(results.first.photos.single.attribution, 'Photo by Test Author');

    final details = await service.getPlaceDetails('place-1');
    expect(details?.name, 'Test Hall');
  });

  test('unconfigured Google Places provider fails clearly', () async {
    expect(
      GooglePlacesServiceProvider.current.searchMarriageHalls(
        district: 'Thiruvarur',
      ),
      throwsA(isA<GooglePlacesException>()),
    );
  });
}
