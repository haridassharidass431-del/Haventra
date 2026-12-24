import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/marriage_hall.dart';
import '../../../data/repositories/mock_wedding_repository.dart';
import '../../../data/services/google_places_service.dart';
import 'marriage_hall_editor_screen.dart';

class AdminMarriageHallsScreen extends StatelessWidget {
  const AdminMarriageHallsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = MockWeddingRepository();
    return ListenableBuilder(
      listenable: repository,
      builder: (context, _) {
        final halls = repository.marriageHalls;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Marriage Hall Directory'),
            actions: [
              IconButton(
                tooltip: 'Import from Google Maps',
                onPressed: () => _importFromGoogleMaps(context, repository),
                icon: const Icon(Icons.cloud_download_outlined),
              ),
              IconButton(
                tooltip: 'Add listing',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        const MarriageHallEditorScreen(adminMode: true),
                  ),
                ),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          body: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: halls.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final hall = halls[index];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hall.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${hall.town.isEmpty ? 'Town pending' : hall.town} · '
                        '${hall.locality.isEmpty ? 'Locality pending' : hall.locality}',
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _Status(
                            _statusLabel(hall.status),
                            hall.status == MarriageHallStatus.verifiedByHaventra
                                ? AppColors.success
                                : hall.status == MarriageHallStatus.rejected
                                ? AppColors.error
                                : AppColors.warning,
                          ),
                          if (!hall.isActive)
                            const _Status('Inactive', AppColors.error),
                          if (hall.isClaimPending)
                            const _Status('Claim pending', AppColors.royalGold),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => MarriageHallEditorScreen(
                                  hall: hall,
                                  adminMode: true,
                                ),
                              ),
                            ),
                            child: const Text('Edit'),
                          ),
                          if (hall.status !=
                                  MarriageHallStatus.verifiedByHaventra &&
                              hall.status != MarriageHallStatus.rejected)
                            ElevatedButton(
                              onPressed: () =>
                                  repository.approveMarriageHall(hall.id),
                              child: const Text('Approve listing'),
                            ),
                          if (hall.status != MarriageHallStatus.rejected &&
                              hall.status != MarriageHallStatus.inactive)
                            OutlinedButton(
                              onPressed: () =>
                                  repository.rejectMarriageHall(hall.id),
                              child: const Text('Reject'),
                            ),
                          if (hall.isClaimPending)
                            ElevatedButton(
                              onPressed: () =>
                                  repository.approveMarriageHallClaim(hall.id),
                              child: const Text('Approve claim'),
                            ),
                          if (hall.isActive)
                            OutlinedButton(
                              onPressed: () =>
                                  repository.deactivateMarriageHall(hall.id),
                              child: const Text('Deactivate'),
                            ),
                          OutlinedButton(
                            onPressed: () async {
                              final confirmed = await showDialog<bool>(
                                context: context,
                                builder: (_) => AlertDialog(
                                  title: const Text('Delete listing?'),
                                  content: const Text(
                                    'This removes the marriage hall from the directory.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(context, false),
                                      child: const Text('Cancel'),
                                    ),
                                    ElevatedButton(
                                      onPressed: () =>
                                          Navigator.pop(context, true),
                                      child: const Text('Delete'),
                                    ),
                                  ],
                                ),
                              );
                              if (confirmed == true) {
                                repository.deleteMarriageHall(hall.id);
                              }
                            },
                            child: const Text('Delete'),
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

  Future<void> _importFromGoogleMaps(
    BuildContext context,
    MockWeddingRepository repository,
  ) async {
    try {
      final candidates = await GooglePlacesServiceProvider.current
          .searchMarriageHalls(district: 'Thiruvarur');
      var imported = 0;
      for (final candidate in candidates) {
        if (repository.importGooglePlacesHall(candidate)) imported++;
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$imported imported; duplicates were skipped.'),
          ),
        );
      }
    } on GooglePlacesException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to import Google Maps halls.')),
        );
      }
    }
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

class _Status extends StatelessWidget {
  const _Status(this.label, this.color);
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
