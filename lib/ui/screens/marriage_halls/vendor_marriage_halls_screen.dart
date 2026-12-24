import 'package:flutter/material.dart';
import '../../../data/repositories/mock_wedding_repository.dart';
import 'marriage_hall_editor_screen.dart';

class VendorMarriageHallsScreen extends StatelessWidget {
  const VendorMarriageHallsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = MockWeddingRepository();
    return ListenableBuilder(
      listenable: repository,
      builder: (context, _) {
        final halls = repository.myMarriageHalls;
        return Scaffold(
          appBar: AppBar(title: const Text('My Marriage Halls')),
          body: halls.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No approved venue claims yet. Claim a venue from its details screen.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: halls.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final hall = halls[index];
                    return Card(
                      child: ListTile(
                        title: Text(hall.name),
                        subtitle: Text(
                          hall.locality.isEmpty
                              ? 'Locality pending verification'
                              : hall.locality,
                        ),
                        trailing: const Icon(Icons.edit_outlined),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                MarriageHallEditorScreen(hall: hall),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
