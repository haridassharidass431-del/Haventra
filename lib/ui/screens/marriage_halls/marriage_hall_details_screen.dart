import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/safe_network_image.dart';
import '../../../data/models/marriage_hall.dart';
import '../../../data/repositories/mock_wedding_repository.dart';
import 'vendor_marriage_halls_screen.dart';

class MarriageHallDetailsScreen extends StatelessWidget {
  const MarriageHallDetailsScreen({super.key, required this.hallId});
  final String hallId;

  @override
  Widget build(BuildContext context) {
    final repository = MockWeddingRepository();
    return ListenableBuilder(
      listenable: repository,
      builder: (context, _) {
        final hall = repository.getMarriageHallById(hallId);
        if (hall == null) {
          return const Scaffold(
            body: Center(child: Text('Marriage hall not found.')),
          );
        }
        return Scaffold(
          appBar: AppBar(title: Text(hall.name)),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _PhotoGallery(hall: hall),
                  const SizedBox(height: 16),
                  Text(
                    hall.name,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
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
                    ],
                  ),
                  const SizedBox(height: 16),
                  _DetailRow(
                    icon: Icons.location_city_outlined,
                    label: 'District',
                    value: hall.district.isEmpty
                        ? 'Pending verification'
                        : hall.district,
                  ),
                  _DetailRow(
                    icon: Icons.location_on_outlined,
                    label: 'Town',
                    value: hall.town.isEmpty
                        ? 'Pending verification'
                        : hall.town,
                  ),
                  _DetailRow(
                    icon: Icons.map_outlined,
                    label: 'Locality',
                    value: hall.locality.isEmpty
                        ? 'Pending verification'
                        : hall.locality,
                  ),
                  _DetailRow(
                    icon: Icons.home_outlined,
                    label: 'Address',
                    value: hall.address.isEmpty
                        ? 'Address pending verification'
                        : hall.address,
                  ),
                  if (hall.isVerified && hall.rating != null)
                    _DetailRow(
                      icon: Icons.star_outline,
                      label: 'Verified rating',
                      value:
                          '${hall.rating!.toStringAsFixed(1)}'
                          '${hall.ratingCount == null ? '' : ' · ${hall.ratingCount} Google reviews'}',
                    ),
                  if (hall.isImportedFromGoogleMaps) ...[
                    _DetailRow(
                      icon: Icons.place_outlined,
                      label: 'Google Place ID',
                      value: hall.googlePlaceId,
                    ),
                    const Text(
                      'Imported from Google Maps. This listing requires '
                      'HAVENTRA admin review before verification.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (hall.isContactVerified &&
                      (hall.phone.isNotEmpty || hall.whatsapp.isNotEmpty))
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        if (hall.phone.isNotEmpty)
                          ElevatedButton.icon(
                            onPressed: () =>
                                _launch(context, 'tel:${hall.phone}'),
                            icon: const Icon(Icons.call_outlined),
                            label: const Text('Call'),
                          ),
                        if (hall.whatsapp.isNotEmpty)
                          OutlinedButton.icon(
                            onPressed: () => _launch(
                              context,
                              'https://wa.me/${hall.whatsapp.replaceAll(RegExp(r'\D'), '')}',
                            ),
                            icon: const Icon(Icons.chat_outlined),
                            label: const Text('WhatsApp'),
                          ),
                      ],
                    ),
                  if (hall.isLocationVerified && hall.mapsUrl.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => _launch(context, hall.mapsUrl),
                      icon: const Icon(Icons.directions_outlined),
                      label: const Text('Google Maps'),
                    ),
                  ],
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: hall.isActive
                        ? () => _showEnquiry(context, hall)
                        : null,
                    icon: const Icon(Icons.event_note_outlined),
                    label: const Text('Booking Enquiry'),
                  ),
                  if (repository.currentRole == 'Wedding Vendor') ...[
                    const SizedBox(height: 10),
                    if (hall.isClaimApproved &&
                        hall.ownerUserId == repository.currentUserId)
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const VendorMarriageHallsScreen(),
                          ),
                        ),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Manage my listing'),
                      )
                    else if (hall.isClaimPending)
                      const OutlinedButton(
                        onPressed: null,
                        child: Text('Claim pending admin approval'),
                      )
                    else
                      OutlinedButton.icon(
                        onPressed: () {
                          if (repository.claimMarriageHall(hall.id)) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Claim submitted for admin approval.',
                                ),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.verified_user_outlined),
                        label: const Text('Claim this venue'),
                      ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _launch(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !(uri.scheme == 'tel' ||
            uri.scheme == 'https' ||
            uri.scheme == 'http')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open this link.')),
      );
      return;
    }
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open this link.')),
      );
    }
  }

  String _statusLabel(MarriageHallStatus status) => switch (status) {
    MarriageHallStatus.importedFromGoogleMaps =>
      'Imported · Pending Admin Review',
    MarriageHallStatus.pendingAdminReview => 'Pending Verification',
    MarriageHallStatus.verifiedByHaventra => 'Verified by HAVENTRA',
    MarriageHallStatus.rejected => 'Rejected',
    MarriageHallStatus.inactive => 'Inactive',
  };

  Future<void> _showEnquiry(BuildContext context, MarriageHall hall) async {
    final nameController = TextEditingController();
    final contactController = TextEditingController();
    final dateController = TextEditingController();
    final messageController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Booking Enquiry'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Your name'),
                  validator: (value) =>
                      (value ?? '').trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: contactController,
                  decoration: const InputDecoration(
                    labelText: 'Email or mobile',
                  ),
                  validator: (value) =>
                      (value ?? '').trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: dateController,
                  decoration: const InputDecoration(
                    labelText: 'Preferred event date',
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: messageController,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(labelText: 'Message'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
    if (submitted == true) {
      MockWeddingRepository().submitMarriageHallEnquiry(
        hallId: hall.id,
        customerName: nameController.text,
        contact: contactController.text,
        eventDate: dateController.text,
        message: messageController.text,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Booking enquiry submitted.')),
        );
      }
    }
    nameController.dispose();
    contactController.dispose();
    dateController.dispose();
    messageController.dispose();
  }
}

class _PhotoGallery extends StatelessWidget {
  const _PhotoGallery({required this.hall});
  final MarriageHall hall;

  @override
  Widget build(BuildContext context) {
    final photos = hall.photos;
    if (photos.isEmpty && hall.imageUrl.isEmpty) {
      return const _HallPhotoPlaceholder();
    }
    final galleryPhotos = photos.isEmpty
        ? [
            MarriageHallPhoto(
              url: hall.imageUrl,
              attribution: '',
              originalUrl: hall.mapsUrl,
            ),
          ]
        : photos;
    return SizedBox(
      height: 260,
      child: PageView.builder(
        itemCount: galleryPhotos.length,
        itemBuilder: (context, index) {
          final photo = galleryPhotos[index];
          return Column(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: SafeNetworkImage(
                    imageUrl: photo.url,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              if (photo.attribution.isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        photo.attribution,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    if (photo.originalUrl.isNotEmpty)
                      TextButton(
                        onPressed: () => _launch(context, photo.originalUrl),
                        child: const Text('Original photo'),
                      ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _launch(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open the original photo.')),
      );
    }
  }
}

class _HallPhotoPlaceholder extends StatelessWidget {
  const _HallPhotoPlaceholder();

  @override
  Widget build(BuildContext context) => Container(
    height: 220,
    decoration: BoxDecoration(
      color: AppColors.warmCream,
      borderRadius: BorderRadius.circular(18),
    ),
    child: const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.castle_outlined, size: 72, color: AppColors.primaryRed),
        SizedBox(height: 10),
        Text(
          'No verified hall photo',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        SizedBox(height: 4),
        Text(
          'A neutral Tamil Nadu hall placeholder',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      ],
    ),
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.primaryRed),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              Text(value),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Status extends StatelessWidget {
  const _Status(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontWeight: FontWeight.w700),
    ),
  );
}
