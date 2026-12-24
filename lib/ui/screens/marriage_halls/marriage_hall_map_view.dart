import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../data/models/marriage_hall.dart';

class MarriageHallMapView extends StatefulWidget {
  const MarriageHallMapView({
    super.key,
    required this.halls,
    required this.onViewDetails,
  });

  final List<MarriageHall> halls;
  final void Function(MarriageHall hall) onViewDetails;

  @override
  State<MarriageHallMapView> createState() => _MarriageHallMapViewState();
}

class _MarriageHallMapViewState extends State<MarriageHallMapView> {
  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform == TargetPlatform.windows) {
      return const _MapUnavailable();
    }
    final halls = widget.halls.where((hall) => hall.hasCoordinates).toList();
    if (halls.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No verified hall coordinates are available for map view.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    final initialHall = halls.first;
    final markers = halls
        .map(
          (hall) => Marker(
            markerId: MarkerId(hall.id),
            position: LatLng(hall.latitude!, hall.longitude!),
            infoWindow: InfoWindow(
              title: hall.name,
              snippet: hall.address.isEmpty ? hall.town : hall.address,
            ),
            onTap: () => _showHall(context, hall),
          ),
        )
        .toSet();
    return GoogleMap(
      initialCameraPosition: CameraPosition(
        target: LatLng(initialHall.latitude!, initialHall.longitude!),
        zoom: 11,
      ),
      markers: markers,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: true,
      mapToolbarEnabled: true,
    );
  }

  void _showHall(BuildContext context, MarriageHall hall) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              hall.name,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              hall.address.isEmpty
                  ? '${hall.town}, ${hall.district}'
                  : hall.address,
            ),
            if (hall.rating != null) ...[
              const SizedBox(height: 6),
              Text('Rating: ${hall.rating!.toStringAsFixed(1)}'),
            ],
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(sheetContext);
                widget.onViewDetails(hall);
              },
              child: const Text('View Details'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapUnavailable extends StatelessWidget {
  const _MapUnavailable();

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(24),
      child: Text(
        'Google Maps SDK is available on Android, iOS and Web. '
        'Configure platform API keys to enable map view.',
        textAlign: TextAlign.center,
      ),
    ),
  );
}
