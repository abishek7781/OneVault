import 'package:flutter/material.dart';

import 'glass_theme.dart';

/// A small rounded-pill label — used for the document category instead of
/// plain trailing text, for more visual structure in list rows.
class CategoryChip extends StatelessWidget {
  const CategoryChip({super.key, required this.label, required this.colors});

  final String label;
  final GlassColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.cardFill,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Text(
        label,
        style: TextStyle(color: colors.text, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}
