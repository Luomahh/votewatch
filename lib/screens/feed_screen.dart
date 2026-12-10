import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/incident.dart';
import '../services/firestore_service.dart';
import '../widgets/cards.dart';
import 'incident_detail_screen.dart';

/// All incidents, newest first, with category filters.
class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  late final Stream<List<Incident>> _stream = FirestoreService().incidents();
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const UnverifiedBanner(
          text: 'Reports are posted by citizens and are not verified. '
              'Use "I also saw this" to back up what you witnessed.',
        ),
        SizedBox(
          height: 56,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: const Text('All'),
                  selected: _filter == 'all',
                  onSelected: (_) => setState(() => _filter = 'all'),
                ),
              ),
              for (final c in incidentCategories)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    avatar: Icon(c.icon, size: 16, color: c.color),
                    label: Text(c.label),
                    selected: _filter == c.id,
                    onSelected: (_) => setState(() => _filter = c.id),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Incident>>(
            stream: _stream,
            builder: (context, snap) {
              if (snap.hasError) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Could not load incidents. Check your internet connection.',
                        textAlign: TextAlign.center),
                  ),
                );
              }
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final all = snap.data!;
              final list = _filter == 'all' ? all : all.where((i) => i.category == _filter).toList();
              if (list.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.inbox_outlined, size: 56),
                      const SizedBox(height: 8),
                      Text(_filter == 'all' ? 'No reports yet' : 'No reports in this category'),
                    ],
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.only(bottom: 12),
                itemCount: list.length,
                itemBuilder: (context, i) => IncidentCard(
                  incident: list[i],
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => IncidentDetailScreen(incident: list[i])),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
