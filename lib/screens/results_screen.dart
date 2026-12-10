import 'package:flutter/material.dart';

import '../models/polling_result.dart';
import '../services/firestore_service.dart';
import '../widgets/cards.dart';
import '../widgets/party_badge.dart';
import 'submit_result_screen.dart';

/// Two tabs: running tally across all submitted units, and the unit-by-unit list.
class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  late final Stream<List<PollingResult>> _stream = FirestoreService().results();
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SubmitResultScreen()),
          ),
          icon: const Icon(Icons.add),
          label: const Text('Submit result'),
        ),
        body: Column(
          children: [
            const UnverifiedBanner(
              text: 'Citizen-submitted figures from polling units. Not official results.',
            ),
            const TabBar(tabs: [Tab(text: 'Overall tally'), Tab(text: 'Polling units')]),
            Expanded(
              child: StreamBuilder<List<PollingResult>>(
                stream: _stream,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return const Center(child: Text('Could not load results.'));
                  }
                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final results = snap.data!;
                  return TabBarView(
                    children: [_tally(context, results), _units(context, results)],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tally(BuildContext context, List<PollingResult> results) {
    if (results.isEmpty) {
      return const Center(child: Text('No results submitted yet.'));
    }
    final totals = <String, int>{};
    var votesCast = 0;
    for (final r in results) {
      votesCast += r.totalVotes;
      r.scores.forEach((party, v) => totals[party] = (totals[party] ?? 0) + v);
    }
    final ranked = totals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final sum = ranked.fold<int>(0, (a, e) => a + e.value);
    final cs = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Row(
          children: [
            Expanded(child: _stat(context, '${results.length}', 'Units reporting')),
            const SizedBox(width: 8),
            Expanded(child: _stat(context, '$votesCast', 'Votes cast')),
          ],
        ),
        const SizedBox(height: 12),
        if (ranked.isNotEmpty)
          Card(
            color: cs.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(Icons.emoji_events_outlined),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      ranked.length > 1 && ranked[0].value == ranked[1].value
                          ? 'Tied at the top with ${ranked.first.value} votes'
                          : 'Leading in submitted units: ${ranked.first.key} (${ranked.first.value})',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        for (final e in ranked)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    PartyBadge(abbr: e.key, size: 30),
                    const SizedBox(width: 8),
                    Text(e.key, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Text('${e.value}  (${sum == 0 ? 0 : (e.value * 100 / sum).toStringAsFixed(1)}%)'),
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    minHeight: 12,
                    value: sum == 0 ? 0 : e.value / sum,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _stat(BuildContext context, String value, String label) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          children: [
            Text(value,
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold)),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }

  Widget _units(BuildContext context, List<PollingResult> results) {
    final q = _query.trim().toLowerCase();
    final list = q.isEmpty
        ? results
        : results.where((r) => r.placeLabel.toLowerCase().contains(q)).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Search by polling unit, ward, LGA or state',
              prefixIcon: Icon(Icons.search),
              isDense: true,
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const Center(child: Text('No matching results.'))
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 90),
                  itemCount: list.length,
                  itemBuilder: (_, i) => ResultCard(result: list[i]),
                ),
        ),
      ],
    );
  }
}
