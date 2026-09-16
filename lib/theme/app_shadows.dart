import 'package:flutter/material.dart';

import 'app_colors.dart';

/// The app's one subtle shadow, used sparingly (a hero card, a raised
/// sheet) per the "no heavy floating shadows" rule — most surfaces rely on
/// [OneVaultColors.border] / surface contrast instead of a shadow at all.
List<BoxShadow> subtleShadow(OneVaultColors colors) => [
  BoxShadow(color: colors.shadow, blurRadius: 20, offset: const Offset(0, 6)),
];
