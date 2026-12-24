import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/safe_network_image.dart';
import '../../../data/models/marriage_hall.dart';
import '../../../data/repositories/mock_wedding_repository.dart';
import 'marriage_hall_details_screen.dart';
import 'marriage_hall_map_view.dart';

class MarriageHallListingScreen extends StatefulWidget {
  const MarriageHallListingScreen({super.key});

  @override
  State<MarriageHallListingScreen> createState() =>
      _MarriageHallListingScreenState();
}

class _MarriageHallListingScreenState extends State<MarriageHallListingScreen> {
  final _repository = MockWeddingRepository();
  final _searchController = TextEditingController();
  String _district = 'All districts';
  String _town = 'All towns';
  String _locality = 'All localities';
  String _ac = 'All AC';
  String _budget = 'All budgets';
  String _capacity = 'All capacities';
  String _rating = 'All ratings';
  String _facility = 'All facilities';
  bool _sortByRating = false;
  bool _showMap = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _repository,
    builder: (context, _) {
      final halls = _repository.searchMarriageHalls(
        query: _searchController.text,
        district: _district,
        town: _town,
        locality: _locality,
        ac: _ac,
        maxBudget: _budgetValue,
        minCapacity: _capacityValue,
        minRating: _ratingValue,
        facility: _facility,
        sortByRating: _sortByRating,
      );
      return Scaffold(
        appBar: AppBar(
          title: const Text('Tamil Nadu Marriage Halls'),
          actions: [
            IconButton(
              tooltip: _showMap ? 'Show list' : 'Show map',
              onPressed: () => setState(() => _showMap = !_showMap),
              icon: Icon(_showMap ? Icons.list_rounded : Icons.map_outlined),
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1240),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Column(
                    children: [
                      TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          hintText: 'Search Mahal name',
                          prefixIcon: Icon(Icons.search),
                        ),
                      ),
                      const SizedBox(height: 10),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final itemWidth = constraints.maxWidth < 400
                              ? constraints.maxWidth
                              : 180.0;
                          return Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _dropdown(
                                width: itemWidth,
                                label: 'District',
                                value: _district,
                                items: const ['All districts', 'Thiruvarur'],
                                onChanged: (value) =>
                                    setState(() => _district = value),
                              ),
                              _dropdown(
                                width: itemWidth,
                                label: 'Town',
                                value: _town,
                                items: const ['All towns', 'Town pending'],
                                onChanged: (value) =>
                                    setState(() => _town = value),
                              ),
                              _dropdown(
                                width: itemWidth,
                                label: 'Locality',
                                value: _locality,
                                items: const [
                                  'All localities',
                                  'Locality pending',
                                ],
                                onChanged: (value) =>
                                    setState(() => _locality = value),
                              ),
                              _dropdown(
                                width: itemWidth,
                                label: 'AC / Non-AC',
                                value: _ac,
                                items: const ['All AC', 'AC', 'Non-AC'],
                                onChanged: (value) =>
                                    setState(() => _ac = value),
                              ),
                              _dropdown(
                                width: itemWidth,
                                label: 'Budget',
                                value: _budget,
                                items: const [
                                  'All budgets',
                                  'Under ₹1 lakh',
                                  'Under ₹2.5 lakh',
                                  'Under ₹5 lakh',
                                ],
                                onChanged: (value) =>
                                    setState(() => _budget = value),
                              ),
                              _dropdown(
                                width: itemWidth,
                                label: 'Guest capacity',
                                value: _capacity,
                                items: const [
                                  'All capacities',
                                  '500+ guests',
                                  '1000+ guests',
                                  '1500+ guests',
                                ],
                                onChanged: (value) =>
                                    setState(() => _capacity = value),
                              ),
                              _dropdown(
                                width: itemWidth,
                                label: 'Rating',
                                value: _rating,
                                items: const ['All ratings', '4.0+', '4.5+'],
                                onChanged: (value) =>
                                    setState(() => _rating = value),
                              ),
                              _dropdown(
                                width: itemWidth,
                                label: 'Facilities',
                                value: _facility,
                                items: const [
                                  'All facilities',
                                  'Parking',
                                  'Dining',
                                  'AC',
                                ],
                                onChanged: (value) =>
                                    setState(() => _facility = value),
                              ),
                              FilterChip(
                                selected: _sortByRating,
                                label: const Text('Verified rating'),
                                avatar: const Icon(
                                  Icons.star_outline,
                                  size: 18,
                                ),
                                onSelected: (value) =>
                                    setState(() => _sortByRating = value),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${halls.length} listings',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: _showMap
                      ? MarriageHallMapView(
                          halls: halls,
                          onViewDetails: _openDetails,
                        )
                      : halls.isEmpty
                      ? const Center(
                          child: Text('No marriage halls match your filters.'),
                        )
                      : LayoutBuilder(
                          builder: (context, constraints) {
                            final columns = constraints.maxWidth >= 980
                                ? 3
                                : constraints.maxWidth >= 620
                                ? 2
                                : 1;
                            return GridView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: columns,
                                    mainAxisExtent: 286,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                  ),
                              itemCount: halls.length,
                              itemBuilder: (context, index) =>
                                  _HallCard(hall: halls[index]),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _dropdown({
    required double width,
    required String label,
    required String value,
    required List<String> items,
    required void Function(String value) onChanged,
  }) => SizedBox(
    width: width,
    child: DropdownButtonFormField<String>(
      initialValue: value,
      isDense: true,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
      ),
      items: items
          .map(
            (item) => DropdownMenuItem<String>(
              value: item,
              child: Text(item, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (value) {
        if (value != null) onChanged(value);
      },
    ),
  );

  double? get _budgetValue => switch (_budget) {
    'Under ₹1 lakh' => 100000,
    'Under ₹2.5 lakh' => 250000,
    'Under ₹5 lakh' => 500000,
    _ => null,
  };

  int? get _capacityValue => switch (_capacity) {
    '500+ guests' => 500,
    '1000+ guests' => 1000,
    '1500+ guests' => 1500,
    _ => null,
  };

  double? get _ratingValue => switch (_rating) {
    '4.0+' => 4,
    '4.5+' => 4.5,
    _ => null,
  };

  void _openDetails(MarriageHall hall) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MarriageHallDetailsScreen(hallId: hall.id),
      ),
    );
  }
}

class _HallCard extends StatelessWidget {
  const _HallCard({required this.hall});
  final MarriageHall hall;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MarriageHallDetailsScreen(hallId: hall.id),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: hall.imageUrl.isEmpty
                      ? const _HallPlaceholder(width: 110, height: 110)
                      : SafeNetworkImage(
                          imageUrl: hall.imageUrl,
                          width: 110,
                          height: 110,
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hall.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        hall.address.isEmpty
                            ? '${hall.town.isEmpty ? 'Town pending' : hall.town}, '
                                  '${hall.district.isEmpty ? 'District pending' : hall.district}'
                            : hall.address,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (hall.isVerified && hall.rating != null) ...[
                        const SizedBox(height: 5),
                        Text(
                          'Rating ${hall.rating!.toStringAsFixed(1)}'
                          '${hall.ratingCount == null ? '' : ' · ${hall.ratingCount} reviews'}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.ratingStar,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      _StatusChip(
                        label: _statusLabel(hall.status),
                        color:
                            hall.status == MarriageHallStatus.verifiedByHaventra
                            ? AppColors.success
                            : hall.status == MarriageHallStatus.rejected
                            ? AppColors.error
                            : AppColors.warning,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Spacer(),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          MarriageHallDetailsScreen(hallId: hall.id),
                    ),
                  ),
                  child: const Text('View Details'),
                ),
                if (hall.mapsUrl.isNotEmpty)
                  OutlinedButton(
                    onPressed: () => _launch(hall.mapsUrl),
                    child: const Text('Google Maps'),
                  ),
                if (hall.isContactVerified && hall.phone.isNotEmpty)
                  OutlinedButton(
                    onPressed: () => _launch('tel:${hall.phone}'),
                    child: const Text('Contact Hall'),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _launch(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  String _statusLabel(MarriageHallStatus status) => switch (status) {
    MarriageHallStatus.importedFromGoogleMaps =>
      'Imported · Pending Admin Review',
    MarriageHallStatus.pendingAdminReview => 'Pending Admin Review',
    MarriageHallStatus.verifiedByHaventra => 'Verified by HAVENTRA',
    MarriageHallStatus.rejected => 'Rejected',
    MarriageHallStatus.inactive => 'Inactive',
  };
}

class _HallPlaceholder extends StatelessWidget {
  const _HallPlaceholder({required this.width, required this.height});
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    color: AppColors.warmCream,
    child: const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.castle_outlined, color: AppColors.primaryRed, size: 36),
        SizedBox(height: 6),
        Text(
          'No verified hall photo',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 10),
        ),
      ],
    ),
  );
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
    ),
  );
}
