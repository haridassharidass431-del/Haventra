import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haventra_wedding_planner/data/models/marriage_hall.dart';
import 'package:haventra_wedding_planner/data/repositories/mock_wedding_repository.dart';
import 'package:haventra_wedding_planner/data/services/google_places_service.dart';
import 'package:haventra_wedding_planner/ui/screens/marriage_halls/marriage_hall_details_screen.dart';
import 'package:haventra_wedding_planner/ui/screens/marriage_halls/marriage_hall_listing_screen.dart';
import 'package:haventra_wedding_planner/ui/screens/marriage_halls/admin_marriage_halls_screen.dart';
import 'package:haventra_wedding_planner/ui/screens/marriage_halls/vendor_marriage_halls_screen.dart';
import 'package:haventra_wedding_planner/ui/screens/role_screens.dart';

void main() {
  test('directory loads supplied names and rejects duplicate venue names', () {
    final repository = MockWeddingRepository();
    expect(repository.marriageHalls, hasLength(73));
    expect(
      repository.searchMarriageHalls(
        query: 'AKM Kasinathan',
        town: 'Town pending',
        locality: 'Locality pending',
      ),
      hasLength(1),
    );

    repository.setCurrentRole('Administrator');
    final duplicate = repository.marriageHalls.first;
    expect(
      repository.addMarriageHall(
        MarriageHall(
          id: 'duplicate',
          name: duplicate.name,
          district: duplicate.district,
          town: duplicate.town,
          locality: duplicate.locality,
          address: duplicate.address,
          imageUrl: duplicate.imageUrl,
          phone: duplicate.phone,
          whatsapp: duplicate.whatsapp,
          mapsUrl: duplicate.mapsUrl,
          rating: duplicate.rating,
          isVerified: duplicate.isVerified,
          isContactVerified: duplicate.isContactVerified,
          isLocationVerified: duplicate.isLocationVerified,
          isActive: duplicate.isActive,
          claimStatus: duplicate.claimStatus,
          ownerUserId: duplicate.ownerUserId,
        ),
      ),
      isFalse,
    );
  });

  test('vendor claim requires admin approval before management', () {
    final repository = MockWeddingRepository();
    final hall = repository.marriageHalls.first;
    repository.setCurrentRole('Wedding Vendor');
    repository.currentUserId = 'vendor-directory-test';
    expect(repository.claimMarriageHall(hall.id), isTrue);
    expect(repository.myMarriageHalls, isEmpty);

    repository.setCurrentRole('Administrator');
    expect(repository.approveMarriageHallClaim(hall.id), isTrue);
    repository.setCurrentRole('Wedding Vendor');
    expect(
      repository.myMarriageHalls.any((item) => item.id == hall.id),
      isTrue,
    );
  });

  test('Google Places imports are pending and duplicate-safe', () {
    final repository = MockWeddingRepository();
    repository.setCurrentRole('Administrator');
    const candidate = GooglePlaceCandidate(
      placeId: 'test-google-place',
      name: 'Test Google Marriage Hall',
      district: 'Thiruvarur',
      town: 'Thiruvarur',
      locality: 'Test locality',
      address: 'Test address',
      latitude: 10.766,
      longitude: 79.636,
      rating: 4.6,
      ratingCount: 35,
      phone: '+91 90000 00000',
      mapsUrl: 'https://maps.google.com/?q=10.766,79.636',
      photos: [],
    );
    expect(repository.importGooglePlacesHall(candidate), isTrue);
    expect(repository.importGooglePlacesHall(candidate), isFalse);
    final hall = repository.getMarriageHallById('google-test-google-place')!;
    expect(hall.status, MarriageHallStatus.importedFromGoogleMaps);
    expect(hall.isVerified, isFalse);
    expect(hall.googlePlaceId, 'test-google-place');
  });

  test('verified hall filters only use verified details', () {
    final repository = MockWeddingRepository();
    repository.setCurrentRole('Administrator');
    repository.addMarriageHall(
      const MarriageHall(
        id: 'verified-filter-hall',
        name: 'Verified Filter Hall',
        district: 'Thiruvarur',
        town: 'Thiruvarur',
        locality: 'Test locality',
        address: 'Test address',
        imageUrl: '',
        phone: '',
        whatsapp: '',
        mapsUrl: '',
        rating: 4.7,
        isVerified: true,
        isContactVerified: false,
        isLocationVerified: false,
        isActive: true,
        claimStatus: 'none',
        ownerUserId: '',
        status: MarriageHallStatus.verifiedByHaventra,
        isAc: true,
        budget: 200000,
        guestCapacity: 600,
        facilities: ['Parking', 'Dining'],
      ),
    );
    final filtered = repository.searchMarriageHalls(
      district: 'Thiruvarur',
      town: 'Thiruvarur',
      ac: 'AC',
      maxBudget: 250000,
      minCapacity: 500,
      minRating: 4.5,
      facility: 'Parking',
    );
    expect(filtered.any((hall) => hall.id == 'verified-filter-hall'), isTrue);
    expect(
      repository
          .searchMarriageHalls(ac: 'Non-AC')
          .any((hall) => hall.id == 'verified-filter-hall'),
      isFalse,
    );
  });

  testWidgets('listing search navigates to Mahal details', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: MarriageHallListingScreen()),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'AKM Kasinathan');
    await tester.pumpAndSettle();
    expect(find.text('AKM Kasinathan Thirumana Arangam'), findsOneWidget);

    await tester.tap(find.text('AKM Kasinathan Thirumana Arangam'));
    await tester.pumpAndSettle();
    expect(find.byType(MarriageHallDetailsScreen), findsOneWidget);
    expect(find.text('Pending Verification'), findsWidgets);
  });

  testWidgets('admin and vendor directory screens build', (
    WidgetTester tester,
  ) async {
    final repository = MockWeddingRepository();
    repository.setCurrentRole('Administrator');
    await tester.pumpWidget(
      const MaterialApp(home: AdminMarriageHallsScreen()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Marriage Hall Directory'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const MaterialApp(home: AdminDashboardScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Admin dashboard'), findsOneWidget);
    expect(tester.takeException(), isNull);

    repository.setCurrentRole('Wedding Vendor');
    await tester.pumpWidget(
      const MaterialApp(home: VendorMarriageHallsScreen()),
    );
    await tester.pumpAndSettle();
    expect(find.text('My Marriage Halls'), findsOneWidget);
    expect(tester.takeException(), isNull);
    repository.setCurrentRole('Customer');
  });

  testWidgets('list/map toggle opens map configuration message', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: MarriageHallListingScreen()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.map_outlined));
    await tester.pumpAndSettle();
    expect(find.textContaining('Google Maps SDK'), findsOneWidget);
  });
}
