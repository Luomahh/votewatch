import 'package:flutter/material.dart';

import '../constants.dart';
import '../models/incident.dart';
import '../models/polling_result.dart';
import '../utils/helpers.dart';
import 'party_badge.dart';

class IncidentCard extends StatelessWidget {
  final Incident incident;
  final VoidCallback onTap;
  const IncidentCard({super.key, required this.incident, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cat = categoryById(incident.category);
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (incident.images.isNotEmpty)
              Base64Image(incident.images.first, height: 160, width: double.infinity),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(cat.icon, size: 18, color: cat.color),
                      const SizedBox(width: 6),
                      Text(cat.label,
                          style: TextStyle(color: cat.color, fontWeight: FontWeight.w600)),
                      const Spacer(),
                      Text(timeAgo(incident.createdAt),
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(incident.title,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.place_outlined, size: 16),
                      const SizedBox(width: 4),
                      Expanded(
                          child: Text(incident.placeLabel,
                              maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.person_outline, size: 16),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text('by ${incident.authorName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall),
                      ),
                    ],
                  ),
                  if (incident.confirmedBy.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.visibility, size: 16),
                        const SizedBox(width: 4),
                        Text('${incident.confirmedBy.length} also saw this',
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ResultCard extends StatelessWidget {
  final PollingResult result;
  const ResultCard({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final ranked = result.ranked;
    final leader = result.leader;
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(result.placeLabel,
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ),
                Text(timeAgo(result.createdAt), style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 8),
            if (ranked.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.emoji_events_outlined, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      leader == null
                          ? 'Tie at ${ranked.first.value} votes'
                          : 'Leading: $leader (${ranked.first.value})',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final e in ranked)
                  Chip(
                    avatar: PartyBadge(abbr: e.key, size: 24),
                    label: Text('${e.key}: ${e.value}'),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text('Submitted by ${result.authorName}', style: Theme.of(context).textTheme.bodySmall),
            Text(
              'Votes cast ${result.totalVotes}'
              '${result.accredited > 0 ? ' · Accredited ${result.accredited}' : ''}'
              '${result.registered > 0 ? ' · Registered ${result.registered}' : ''}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (result.sheetImage != null) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Base64Image(result.sheetImage!, height: 140, width: double.infinity),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class UnverifiedBanner extends StatelessWidget {
  final String text;
  const UnverifiedBanner({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.amber.shade100,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 18, color: Colors.amber.shade900),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(fontSize: 12.5, color: Colors.amber.shade900)),
          ),
        ],
      ),
    );
  }
}
