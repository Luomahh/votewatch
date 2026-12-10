import 'package:flutter/material.dart';

class IncidentCategory {
  final String id;
  final String label;
  final IconData icon;
  final Color color;
  const IncidentCategory(this.id, this.label, this.icon, this.color);
}

const incidentCategories = <IncidentCategory>[
  IncidentCategory('ballot_rigging', 'Ballot rigging', Icons.how_to_vote, Color(0xFFC62828)),
  IncidentCategory('violence', 'Fighting / violence', Icons.sports_mma, Color(0xFFD84315)),
  IncidentCategory('rioting', 'Rioting', Icons.local_fire_department, Color(0xFFEF6C00)),
  IncidentCategory('vote_buying', 'Vote buying', Icons.payments, Color(0xFF6A1B9A)),
  IncidentCategory('intimidation', 'Voter intimidation', Icons.report, Color(0xFFAD1457)),
  IncidentCategory('late_materials', 'Late / missing materials', Icons.inventory_2, Color(0xFF00695C)),
  IncidentCategory('accident', 'Accident', Icons.car_crash, Color(0xFF1565C0)),
  IncidentCategory('other', 'Other', Icons.help_outline, Color(0xFF455A64)),
];

IncidentCategory categoryById(String id) => incidentCategories.firstWhere(
      (c) => c.id == id,
      orElse: () => incidentCategories.last,
    );

class PoliticalParty {
  final String abbr;
  final String name;

  /// True for the 18 parties on INEC's final candidates list for the
  /// January 2027 Presidential and National Assembly elections (published 12 Sep 2026).
  final bool onFinalList;
  const PoliticalParty(this.abbr, this.name, {this.onFinalList = true});
}

/// INEC-registered parties, in alphabetical order by abbreviation (no party is ranked).
/// Sources: INEC statement of 5 Feb 2026 (registration of DLA and NDC), INEC's final list of
/// presidential candidates (Sept 2026). Update this list if INEC registers or removes a party.
const registeredParties = <PoliticalParty>[
  PoliticalParty('A', 'Accord', onFinalList: false),
  PoliticalParty('AA', 'Action Alliance'),
  PoliticalParty('AAC', 'African Action Congress'),
  PoliticalParty('ADC', 'African Democratic Congress'),
  PoliticalParty('ADP', 'Action Democratic Party'),
  PoliticalParty('APC', 'All Progressives Congress'),
  PoliticalParty('APGA', 'All Progressives Grand Alliance', onFinalList: false),
  PoliticalParty('APM', 'Allied Peoples Movement'),
  PoliticalParty('APP', 'Action Peoples Party'),
  PoliticalParty('BP', 'Boot Party'),
  PoliticalParty('DLA', 'Democratic Leadership Alliance'),
  PoliticalParty('LP', 'Labour Party'),
  PoliticalParty('NDC', 'Nigeria Democratic Congress'),
  PoliticalParty('NDP', 'National Democratic Party'),
  PoliticalParty('NNPP', 'New Nigeria Peoples Party', onFinalList: false),
  PoliticalParty('NRM', 'National Rescue Movement'),
  PoliticalParty('PDP', 'Peoples Democratic Party'),
  PoliticalParty('PRP', 'Peoples Redemption Party'),
  PoliticalParty('SDP', 'Social Democratic Party'),
  PoliticalParty('YP', 'Youth Party', onFinalList: false),
  PoliticalParty('YPP', 'Young Progressives Party'),
  PoliticalParty('ZLP', 'Zenith Labour Party'),
];

const emergencyNumber = '112';
