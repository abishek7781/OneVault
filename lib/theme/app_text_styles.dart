import 'package:flutter/material.dart';

/// OneVault's type hierarchy. Every screen should pull a style from here
/// (passing the current [OneVaultColors] text color) instead of writing
/// one-off `TextStyle`s, so font sizes/weights stay consistent.
class AppTextStyles {
  AppTextStyles._();

  /// The large "Good morning, Abishek" dashboard greeting.
  static TextStyle greeting(Color color) => TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w700,
    color: color,
    height: 1.2,
  );

  /// Screen titles ("Documents", "Settings").
  static TextStyle screenTitle(Color color) => TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: color,
    height: 1.2,
  );

  /// Small uppercase eyebrow-style section labels ("UPCOMING EXPIRY").
  static TextStyle sectionHeading(Color color) => TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w700,
    color: color,
    letterSpacing: 0.6,
  );

  /// A list row / card's primary label ("Driving License").
  static TextStyle cardTitle(Color color) => TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: color,
    height: 1.3,
  );

  /// Ordinary paragraph/body text.
  static TextStyle body(Color color) => TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: color,
    height: 1.4,
  );

  /// Secondary/supporting information under a title ("Expires Sep 18, 2026").
  static TextStyle secondary(Color color) => TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: color,
    height: 1.35,
  );

  /// Small labels and stat captions.
  static TextStyle caption(Color color) =>
      TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: color);

  /// Button/action labels.
  static TextStyle buttonLabel(Color color) =>
      TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: color);

  /// Large numeric stat values (e.g. a dashboard stat card's count).
  static TextStyle statValue(Color color) =>
      TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: color);
}
