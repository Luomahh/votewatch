import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants.dart';
import '../models/incident.dart';
import '../services/firestore_service.dart';
import '../services/user_service.dart';
import '../utils/helpers.dart';
import '../widgets/account_dialogs.dart';
import 'feed_screen.dart';
import 'mine_screen.dart';
import 'report_screen.dart';
import 'results_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final _service = FirestoreService();
  int _index = 0;
  StreamSubscription<List<Incident>>? _sub;
  Set<String>? _seen;

  static const _titles = ['Incident feed', 'Report an incident', 'Polling unit results', 'My activity'];

  @override
  void initState() {
    super.initState();
    final u = FirebaseAuth.instance.currentUser;
    if (u != null) {
      // New guests get an automatic unique name such as "Observer-7K2F9".
      UserService.ensureGuestName(u).catchError((_) {});
    }
    _listenForNewIncidents();
    _setupPush();
  }

  /// In-app alert: while the app is open, tell the user when someone else posts.
  void _listenForNewIncidents() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    _sub = _service.incidents().listen((list) {
      if (_seen == null) {
        _seen = list.map((e) => e.id).toSet();
        return;
      }
      for (final i in list) {
        final isNew = _seen!.add(i.id);
        final fresh = DateTime.now().difference(i.createdAt).inMinutes < 2;
        if (isNew && fresh && i.userId != uid && mounted) {
          showSnack(context, 'New ${categoryById(i.category).label.toLowerCase()} report: ${i.title}');
        }
      }
    }, onError: (_) {});
  }

  /// Background push: needs the optional Cloud Function (see README).
  Future<void> _setupPush() async {
    try {
      final fcm = FirebaseMessaging.instance;
      await fcm.requestPermission();
      await fcm.subscribeToTopic('incidents');
    } catch (_) {
      // Push is a bonus; the app works without it.
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _callEmergency() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.emergency, color: Colors.red),
        title: const Text('In danger?'),
        content: const Text(
            'Your safety comes first. Call the emergency line ($emergencyNumber) before reporting here.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Not now')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Call $emergencyNumber'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await launchUrl(Uri(scheme: 'tel', path: emergencyNumber));
    }
  }

  Future<void> _signOut() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && user.isAnonymous) {
      final choice = await showDialog<String>(
        context: context,
        builder: (c) => AlertDialog(
          icon: const Icon(Icons.warning_amber_rounded),
          title: const Text('Leave your guest account?'),
          content: const Text(
              'A guest account cannot be signed back into. If you sign out now you will lose access '
              'to your reports and results under "Mine". Create an account first to keep them.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, 'cancel'), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(c, 'out'), child: const Text('Sign out anyway')),
            FilledButton(onPressed: () => Navigator.pop(c, 'upgrade'), child: const Text('Create account')),
          ],
        ),
      );
      if (!mounted) return;
      if (choice == 'upgrade') {
        final done = await showUpgradeGuestDialog(context);
        if (done && mounted) showSnack(context, 'Account created. Your reports are saved to it.');
        return;
      }
      if (choice != 'out') return;
    }
    await FirebaseAuth.instance.signOut();
  }

  Future<void> _onMenu(String v) async {
    switch (v) {
      case 'name':
        final ok = await showEditNameDialog(context);
        if (ok && mounted) showSnack(context, 'Display name updated.');
        break;
      case 'upgrade':
        final done = await showUpgradeGuestDialog(context);
        if (done && mounted) showSnack(context, 'Account created. Your reports are saved to it.');
        break;
      case 'out':
        await _signOut();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          IconButton(
            tooltip: 'Emergency',
            icon: const Icon(Icons.emergency_outlined),
            onPressed: _callEmergency,
          ),
          StreamBuilder<User?>(
            stream: FirebaseAuth.instance.userChanges(),
            initialData: FirebaseAuth.instance.currentUser,
            builder: (context, snap) {
              final user = snap.data;
              final guest = user?.isAnonymous == true;
              return PopupMenuButton<String>(
                onSelected: _onMenu,
                itemBuilder: (_) => [
                  PopupMenuItem(
                    enabled: false,
                    child: Text(UserService.nameOf(user),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  const PopupMenuItem(value: 'name', child: Text('Edit display name')),
                  if (guest)
                    const PopupMenuItem(value: 'upgrade', child: Text('Create account (keep my reports)')),
                  const PopupMenuItem(value: 'out', child: Text('Sign out')),
                ],
              );
            },
          ),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: [
          const FeedScreen(),
          ReportScreen(onSubmitted: () => setState(() => _index = 0)),
          const ResultsScreen(),
          const MineScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dynamic_feed_outlined), selectedIcon: Icon(Icons.dynamic_feed), label: 'Feed'),
          NavigationDestination(icon: Icon(Icons.add_a_photo_outlined), selectedIcon: Icon(Icons.add_a_photo), label: 'Report'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: 'Results'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Me'),
        ],
      ),
    );
  }
}
