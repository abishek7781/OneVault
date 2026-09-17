import 'package:flutter/material.dart';

import 'glass_theme.dart';

/// Text-field decoration for use inside a [GlassCard] over [AppBackground]:
/// legible against the current glass color set.
InputDecoration glassInputDecoration(String label, GlassColors colors) {
  return InputDecoration(
    labelText: label,
    labelStyle: TextStyle(color: colors.textMuted),
    enabledBorder: UnderlineInputBorder(
      borderSide: BorderSide(color: colors.textMuted),
    ),
    focusedBorder: UnderlineInputBorder(
      borderSide: BorderSide(color: colors.text, width: 2),
    ),
    errorStyle: const TextStyle(color: Colors.orangeAccent),
  );
}

/// Text style to pair with [glassInputDecoration] for the field's input text.
TextStyle glassInputTextStyle(GlassColors colors) =>
    TextStyle(color: colors.text);
