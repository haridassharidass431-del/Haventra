import 'package:flutter/material.dart';
import '../../../data/models/marriage_hall.dart';
import '../../../data/repositories/mock_wedding_repository.dart';

class MarriageHallEditorScreen extends StatefulWidget {
  const MarriageHallEditorScreen({
    super.key,
    this.hall,
    this.adminMode = false,
  });

  final MarriageHall? hall;
  final bool adminMode;

  @override
  State<MarriageHallEditorScreen> createState() =>
      _MarriageHallEditorScreenState();
}

class _MarriageHallEditorScreenState extends State<MarriageHallEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _district;
  late final TextEditingController _town;
  late final TextEditingController _locality;
  late final TextEditingController _address;
  late final TextEditingController _imageUrl;
  late final TextEditingController _phone;
  late final TextEditingController _whatsapp;
  late final TextEditingController _mapsUrl;
  late final TextEditingController _rating;
  late final TextEditingController _budget;
  late final TextEditingController _capacity;
  late final TextEditingController _facilities;
  late bool _isVerified;
  late bool _isContactVerified;
  late bool _isLocationVerified;
  late bool _isActive;
  String _acStatus = 'Unknown';

  @override
  void initState() {
    super.initState();
    final hall = widget.hall;
    _name = TextEditingController(text: hall?.name ?? '');
    _district = TextEditingController(text: hall?.district ?? 'Thiruvarur');
    _town = TextEditingController(text: hall?.town ?? '');
    _locality = TextEditingController(text: hall?.locality ?? '');
    _address = TextEditingController(text: hall?.address ?? '');
    _imageUrl = TextEditingController(text: hall?.imageUrl ?? '');
    _phone = TextEditingController(text: hall?.phone ?? '');
    _whatsapp = TextEditingController(text: hall?.whatsapp ?? '');
    _mapsUrl = TextEditingController(text: hall?.mapsUrl ?? '');
    _rating = TextEditingController(
      text: hall?.rating?.toStringAsFixed(1) ?? '',
    );
    _budget = TextEditingController(
      text: hall?.budget?.toStringAsFixed(0) ?? '',
    );
    _capacity = TextEditingController(
      text: hall?.guestCapacity?.toString() ?? '',
    );
    _facilities = TextEditingController(
      text: hall?.facilities.join(', ') ?? '',
    );
    _isVerified = hall?.isVerified ?? false;
    _isContactVerified = hall?.isContactVerified ?? false;
    _isLocationVerified = hall?.isLocationVerified ?? false;
    _isActive = hall?.isActive ?? true;
    _acStatus = hall?.isAc == null
        ? 'Unknown'
        : hall!.isAc!
        ? 'AC'
        : 'Non-AC';
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _district,
      _town,
      _locality,
      _address,
      _imageUrl,
      _phone,
      _whatsapp,
      _mapsUrl,
      _rating,
      _budget,
      _capacity,
      _facilities,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.hall == null ? 'Add Marriage Hall' : 'Edit listing'),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _field(_name, 'Venue name', required: true),
              _field(_district, 'District', required: true),
              _field(_town, 'Town', required: true),
              _field(_locality, 'Locality'),
              _field(_address, 'Address'),
              _field(_imageUrl, 'Image URL'),
              _field(_phone, 'Verified phone'),
              _field(_whatsapp, 'Verified WhatsApp number'),
              _field(_mapsUrl, 'Verified Google Maps URL'),
              if (widget.adminMode) _field(_rating, 'Verified rating'),
              if (widget.adminMode) ...[
                _field(_budget, 'Verified budget'),
                _field(_capacity, 'Verified guest capacity'),
                _field(_facilities, 'Verified facilities (comma separated)'),
                DropdownButtonFormField<String>(
                  initialValue: _acStatus,
                  decoration: const InputDecoration(
                    labelText: 'Verified AC / Non-AC',
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Unknown', child: Text('Unknown')),
                    DropdownMenuItem(value: 'AC', child: Text('AC')),
                    DropdownMenuItem(value: 'Non-AC', child: Text('Non-AC')),
                  ],
                  onChanged: (value) =>
                      setState(() => _acStatus = value ?? 'Unknown'),
                ),
                const SizedBox(height: 12),
              ],
              if (widget.adminMode) ...[
                SwitchListTile(
                  value: _isVerified,
                  onChanged: (value) => setState(() => _isVerified = value),
                  title: const Text('Verified listing'),
                ),
                SwitchListTile(
                  value: _isContactVerified,
                  onChanged: (value) =>
                      setState(() => _isContactVerified = value),
                  title: const Text('Contact details verified'),
                ),
                SwitchListTile(
                  value: _isLocationVerified,
                  onChanged: (value) =>
                      setState(() => _isLocationVerified = value),
                  title: const Text('Location verified'),
                ),
                SwitchListTile(
                  value: _isActive,
                  onChanged: (value) => setState(() => _isActive = value),
                  title: const Text('Active listing'),
                ),
              ],
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _save,
                child: Text(
                  widget.hall == null ? 'Add listing' : 'Save changes',
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: label),
      validator: required
          ? (value) => (value ?? '').trim().isEmpty ? 'Enter $label' : null
          : null,
    ),
  );

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final existing = widget.hall;
    final rating = double.tryParse(_rating.text.trim());
    final budget = double.tryParse(_budget.text.trim());
    final capacity = int.tryParse(_capacity.text.trim());
    final facilities = _facilities.text
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
    final hall = MarriageHall(
      id:
          existing?.id ??
          'mh-${DateTime.now().millisecondsSinceEpoch.toString()}',
      name: _name.text.trim(),
      district: _district.text.trim(),
      town: _town.text.trim(),
      locality: _locality.text.trim(),
      address: _address.text.trim(),
      imageUrl: _imageUrl.text.trim(),
      phone: _phone.text.trim(),
      whatsapp: _whatsapp.text.trim(),
      mapsUrl: _mapsUrl.text.trim(),
      rating: widget.adminMode ? rating : existing?.rating,
      isVerified: widget.adminMode
          ? _isVerified
          : existing?.isVerified ?? false,
      isContactVerified: widget.adminMode
          ? _isContactVerified
          : existing?.isContactVerified ?? false,
      isLocationVerified: widget.adminMode
          ? _isLocationVerified
          : existing?.isLocationVerified ?? false,
      isActive: widget.adminMode ? _isActive : existing?.isActive ?? true,
      claimStatus: existing?.claimStatus ?? 'none',
      ownerUserId: existing?.ownerUserId ?? '',
      googlePlaceId: existing?.googlePlaceId ?? '',
      latitude: existing?.latitude,
      longitude: existing?.longitude,
      ratingCount: existing?.ratingCount,
      photos: existing?.photos ?? const [],
      source: existing?.source ?? 'manual',
      status: !_isActive
          ? MarriageHallStatus.inactive
          : _isVerified
          ? MarriageHallStatus.verifiedByHaventra
          : MarriageHallStatus.pendingAdminReview,
      isAc: widget.adminMode
          ? (_acStatus == 'Unknown' ? null : _acStatus == 'AC')
          : existing?.isAc,
      budget: widget.adminMode ? budget : existing?.budget,
      guestCapacity: widget.adminMode ? capacity : existing?.guestCapacity,
      facilities: widget.adminMode
          ? facilities
          : existing?.facilities ?? const [],
    );
    final repository = MockWeddingRepository();
    final success = existing == null
        ? repository.addMarriageHall(hall)
        : repository.updateMarriageHall(hall);
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to save. Check for a duplicate venue.'),
        ),
      );
      return;
    }
    Navigator.pop(context);
  }
}
