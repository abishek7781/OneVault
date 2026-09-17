/// A user-selectable app-wide text scale, applied via `MediaQuery` in
/// `main.dart` so it affects every screen consistently, not just Settings.
enum TextScaleOption {
  small,
  standard,
  large;

  double get scaleFactor => switch (this) {
    TextScaleOption.small => 0.9,
    TextScaleOption.standard => 1.0,
    TextScaleOption.large => 1.15,
  };

  String get label => switch (this) {
    TextScaleOption.small => 'Small',
    TextScaleOption.standard => 'Default',
    TextScaleOption.large => 'Large',
  };

  static TextScaleOption fromStorageValue(String? value) => switch (value) {
    'small' => TextScaleOption.small,
    'large' => TextScaleOption.large,
    _ => TextScaleOption.standard,
  };

  String get storageValue => name;
}
