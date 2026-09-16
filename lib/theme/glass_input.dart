import 'package:flutter/material.dart';

/// Text-field decoration for use inside a [GlassCard] over [AppBackground]:
/// white label, translucent underline, legible against the dark gradient.
InputDecoration glassInputDecoration(String label) {
  return InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: Colors.white70),
    enabledBorder: const UnderlineInputBorder(
      borderSide: BorderSide(color: Colors.white38),
    ),
    focusedBorder: const UnderlineInputBorder(
      borderSide: BorderSide(color: Colors.white, width: 2),
    ),
    errorStyle: const TextStyle(color: Colors.orangeAccent),
  );
}

/// Text style to pair with [glassInputDecoration] for the field's input text.
const glassInputTextStyle = TextStyle(color: Colors.white);
