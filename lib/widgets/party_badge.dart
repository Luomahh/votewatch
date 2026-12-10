import 'package:flutter/material.dart';

/// Shows a party logo from assets/parties/<abbr in lower case>.png.
/// If that file does not exist, it falls back to a neutral badge with the abbreviation,
/// so the app works before any logos are added.
class PartyBadge extends StatelessWidget {
  final String abbr;
  final double size;
  const PartyBadge({super.key, required this.abbr, this.size = 36});

  Color _color() {
    var h = 0;
    for (final c in abbr.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return HSLColor.fromAHSL(1, (h % 360).toDouble(), 0.30, 0.38).toColor();
  }

  Widget _fallback() {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _color(),
        borderRadius: BorderRadius.circular(size * 0.18),
      ),
      padding: EdgeInsets.all(size * 0.08),
      child: FittedBox(
        child: Text(
          abbr,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * 0.22),
        border: Border.all(color: Colors.black12),
      ),
      padding: EdgeInsets.all(size * 0.05),
      child: Image.asset(
        'assets/parties/${abbr.toLowerCase()}.png',
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => _fallback(),
      ),
    );
  }
}
