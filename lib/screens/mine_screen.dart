import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/incident.dart';
import '../models/polling_result.dart';
import '../services/firestore_service.dart';
import '../services/user_service.dart';
import '../utils/helpers.dart';
import '../widgets/account_dialogs.dart';
import '../widgets/cards.dart';
import 'incident_detail_screen.dart';

/// Profile card plus everything the signed-in user has submitted.
class MineScreen extends StatefulWidget {
  const MineScreen({super.key});

  @override
  State<MineScreen> createState() => _MineScreenState();
}

class _MineScreenState extends State<MineScreen> {
  final _uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  late final Stream<List<Incident>> _incidents = FirestoreService().myIncidents(_uid);
  late final Stream<List<PollingResult>> _results = FirestoreService().myResults(_uid);

  Widget _profile(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      initialData: FirebaseAuth.instance.currentUser,
      builder: (context, snap) {
        final user = snap.data;
        final guest = user?.isAnonymous == true;
        final name = UserService.nameOf(user);
        return Card(
          margin: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      child: Text(name.isEmpty ? '?' : name[0].toUpperCase()),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          Text(guest ? 'Guest account' : (user?.email ?? ''),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Edit display name',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () async {
                        final ok = await showEditNameDialog(context);
                        if (ok && context.mounted) showSnack(context, 'Display name updated.');
                      },
                    ),
                  ],
                ),
                if (guest) ...[
                  const SizedBox(height: 8),
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      final done = await showUpgradeGuestDialog(context);
                      if (done && context.mounted) {
                        showSnack(context, 'Account created. Your reports are saved to it.');
                      }
                    },
                    icon: const Icon(Icons.lock_outline),
                    label: const Text('Create account to keep my reports'),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _profile(context),
        Expanded(
          child: DefaultTabController(
            length: 2,
            child: Column(
              children: [
                const TabBar(tabs: [Tab(text: 'My reports'), Tab(text: 'My results')]),
                Expanded(
                  child: TabBarView(
                    children: [
                      StreamBuilder<List<Incident>>(
                        stream: _incidents,
                        builder: (context, snap) {
                          if (snap.hasError) return const Center(child: Text('Could not load your reports.'));
                          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                          final list = snap.data!;
                          if (list.isEmpty) {
                            return const Center(child: Text('You have not reported anything yet.'));
                          }
                          return ListView.builder(
                            itemCount: list.length,
                            itemBuilder: (_, i) => IncidentCard(
                              incident: list[i],
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => IncidentDetailScreen(incident: list[i])),
                              ),
                            ),
                          );
                        },
                      ),
                      StreamBuilder<List<PollingResult>>(
                        stream: _results,
                        builder: (context, snap) {
                          if (snap.hasError) return const Center(child: Text('Could not load your results.'));
                          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                          final list = snap.data!;
                          if (list.isEmpty) {
                            return const Center(child: Text('You have not submitted any results yet.'));
                          }
                          return ListView.builder(
                            itemCount: list.length,
                            itemBuilder: (_, i) => ResultCard(result: list[i]),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
