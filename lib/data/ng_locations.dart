import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// Nigeria's states, LGAs and wards (37 states incl. FCT, 774 LGAs, 8,809 wards).
/// Source: INEC's Continuous Voter Registration portal, via the open-source
/// `nigeria-inec-geo` dataset. Loaded once from assets/data/ng_locations.json.
class NgLga {
  final String name;
  final List<String> wards;
  const NgLga(this.name, this.wards);
}

class NgState {
  final String name;
  final List<NgLga> lgas;
  const NgState(this.name, this.lgas);
}

class NgLocations {
  final List<NgState> states;
  const NgLocations(this.states);

  static NgLocations? _cache;

  static Future<NgLocations> load() async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = await rootBundle.loadString('assets/data/ng_locations.json');
    final list = jsonDecode(raw) as List<dynamic>;
    final states = list.map((s) {
      final m = s as Map<String, dynamic>;
      final lgas = (m['l'] as List<dynamic>).map((l) {
        final lm = l as Map<String, dynamic>;
        return NgLga(lm['n'] as String, List<String>.from(lm['w'] as List<dynamic>));
      }).toList();
      return NgState(m['n'] as String, lgas);
    }).toList();
    return _cache = NgLocations(states);
  }

  NgState? stateByName(String name) {
    for (final s in states) {
      if (s.name == name) return s;
    }
    return null;
  }
}
