import 'package:firebase_auth/firebase_auth.dart';

/// Display names. Guests get an automatic, unique name built from their account id
/// (for example "Observer-7K2F9"), so reports are never shown without an author.
class UserService {
  static String fallbackName(User u) {
    final id = u.uid.length >= 5 ? u.uid.substring(0, 5) : u.uid;
    return 'Observer-${id.toUpperCase()}';
  }

  /// The name to show for a user, never empty.
  static String nameOf(User? u) {
    if (u == null) return 'Citizen';
    final n = (u.displayName ?? '').trim();
    return n.isNotEmpty ? n : fallbackName(u);
  }

  /// Gives a brand-new guest their automatic name (once).
  static Future<void> ensureGuestName(User u) async {
    if (u.isAnonymous && (u.displayName ?? '').trim().isEmpty) {
      await u.updateDisplayName(fallbackName(u));
      await u.reload();
    }
  }

  static Future<void> setName(String name) async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;
    await u.updateDisplayName(name.trim());
    await u.reload();
  }
}
