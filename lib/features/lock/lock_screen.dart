import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/lock_providers.dart';
import '../../providers/settings_providers.dart';
import '../../theme/app_background.dart';
import '../../theme/glass_input.dart';
import '../../theme/glass_theme.dart';
import '../../theme/tap_depth.dart';

enum _SetupStage { name, pin, confirmPin }

/// Gates the app behind a PIN (first launch: set one up, along with a
/// display name), entered on a dedicated dial pad — not a system-keyboard
/// text field — with biometric unlock offered as a shortcut where the
/// device supports it. Deliberately not boxed in the app's usual
/// [GlassCard]: a dial pad reads better floating on the backdrop, closer
/// to a native passcode screen, and gives this screen its own identity.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  static const _accentColor = Color(0xFF818CF8);

  final _nameController = TextEditingController();

  _SetupStage _setupStage = _SetupStage.name;
  String _pin = '';
  String _confirmPin = '';

  bool? _hasPin;
  bool _biometricsAvailable = false;
  bool _authenticating = false;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final service = ref.read(appLockServiceProvider);
    final hasPin = await service.hasPin();
    final biometricsEnabled = ref.read(biometricsEnabledProvider);
    final biometricsAvailable = hasPin && biometricsEnabled
        ? await service.canUseBiometrics()
        : false;
    if (!mounted) return;
    setState(() {
      _hasPin = hasPin;
      _biometricsAvailable = biometricsAvailable;
    });
    if (hasPin && biometricsAvailable) {
      await _tryBiometricUnlock();
    }
  }

  Future<void> _tryBiometricUnlock() async {
    setState(() => _authenticating = true);
    final ok = await ref
        .read(appLockServiceProvider)
        .authenticateWithBiometrics();
    if (!mounted) return;
    setState(() => _authenticating = false);
    if (ok) _unlock();
  }

  void _unlock() {
    ref.read(isUnlockedProvider.notifier).state = true;
  }

  String get _activePin {
    if (_hasPin == true) return _pin;
    return _setupStage == _SetupStage.confirmPin ? _confirmPin : _pin;
  }

  void _onDigit(String digit) {
    if (_busy || _activePin.length >= 4) return;
    setState(() {
      _error = null;
      if (_hasPin == true || _setupStage == _SetupStage.pin) {
        _pin += digit;
      } else {
        _confirmPin += digit;
      }
    });
    // Auto-submit once the 4th digit lands, so entering a PIN doesn't
    // require also tapping the tick button — that stays available as a
    // manual fallback (e.g. if this fires before the last dot animates).
    if (_activePin.length == 4) {
      _submitPin();
    }
  }

  void _onBackspace() {
    if (_busy || _activePin.isEmpty) return;
    setState(() {
      _error = null;
      if (_hasPin == true || _setupStage == _SetupStage.pin) {
        _pin = _pin.substring(0, _pin.length - 1);
      } else {
        _confirmPin = _confirmPin.substring(0, _confirmPin.length - 1);
      }
    });
  }

  void _continueFromName() {
    if (_nameController.text.trim().isEmpty) {
      setState(() => _error = 'Please tell us your name');
      return;
    }
    setState(() {
      _error = null;
      _setupStage = _SetupStage.pin;
    });
  }

  Future<void> _submitPin() async {
    if (_activePin.length < 4) {
      setState(() => _error = 'Enter at least 4 digits');
      return;
    }

    if (_hasPin == true) {
      setState(() => _busy = true);
      final ok = await ref.read(appLockServiceProvider).verifyPin(_pin);
      if (ok) {
        _unlock();
        return;
      }
      // Small throttle to slow down brute-force PIN guessing.
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Incorrect PIN';
        _pin = '';
      });
      return;
    }

    if (_setupStage == _SetupStage.pin) {
      setState(() {
        _error = null;
        _setupStage = _SetupStage.confirmPin;
      });
      return;
    }

    if (_pin != _confirmPin) {
      setState(() {
        _error = 'PINs do not match';
        _pin = '';
        _confirmPin = '';
        _setupStage = _SetupStage.pin;
      });
      return;
    }

    setState(() => _busy = true);
    final name = _nameController.text.trim();
    await ref.read(settingsServiceProvider).setUserName(name);
    ref.read(userNameProvider.notifier).state = name;
    await ref.read(appLockServiceProvider).setPin(_pin);
    _unlock();
  }

  String _headline(bool isSetup) {
    if (!isSetup) return 'Enter your PIN';
    return switch (_setupStage) {
      _SetupStage.name => 'Welcome to OneVault',
      _SetupStage.pin => 'Create a PIN',
      _SetupStage.confirmPin => 'Confirm your PIN',
    };
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = ref.watch(glassColorsProvider);

    if (_hasPin == null) {
      return Scaffold(
        body: AppBackground(
          child: Center(child: CircularProgressIndicator(color: colors.text)),
        ),
      );
    }

    final isSetup = !_hasPin!;
    final onNameStep = isSetup && _setupStage == _SetupStage.name;

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/icon/app_icon.png',
                      width: 72,
                      height: 72,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _headline(isSetup),
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (onNameStep) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Set up your name and a PIN to protect your documents if this '
                        'device is lost or unlocked.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: colors.textMuted),
                      ),
                      const SizedBox(height: 24),
                      TextField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        autofocus: true,
                        style: glassInputTextStyle(colors),
                        decoration: glassInputDecoration('Your name', colors),
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) {
                          FocusScope.of(context).unfocus();
                          _continueFromName();
                        },
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          _error!,
                          style: const TextStyle(color: Colors.orangeAccent),
                        ),
                      ],
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _continueFromName,
                          style: FilledButton.styleFrom(
                            backgroundColor: _accentColor,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text('Continue'),
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 24),
                      if (_authenticating) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: _accentColor,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Authenticating…',
                              style: TextStyle(color: colors.textMuted),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                      ],
                      _PinDots(
                        length: _activePin.length,
                        colors: colors,
                        accent: _accentColor,
                      ),
                      SizedBox(
                        height: 24,
                        child: Center(
                          child: _error == null
                              ? null
                              : Text(
                                  _error!,
                                  style: const TextStyle(
                                    color: Colors.orangeAccent,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _DialPad(
                        colors: colors,
                        accentColor: _accentColor,
                        busy: _busy,
                        submitEnabled: _activePin.length >= 4,
                        onDigit: _onDigit,
                        onBackspace: _onBackspace,
                        onSubmit: _submitPin,
                      ),
                      if (!isSetup && _biometricsAvailable) ...[
                        const SizedBox(height: 20),
                        TextButton.icon(
                          onPressed: _tryBiometricUnlock,
                          icon: const Icon(
                            Icons.fingerprint,
                            color: _accentColor,
                          ),
                          label: const Text(
                            'Use biometrics',
                            style: TextStyle(color: _accentColor),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PinDots extends StatelessWidget {
  const _PinDots({
    required this.length,
    required this.colors,
    required this.accent,
  });

  final int length;
  final GlassColors colors;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final count = length < 4 ? 4 : length;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            margin: const EdgeInsets.symmetric(horizontal: 6),
            width: i < length ? 16 : 14,
            height: i < length ? 16 : 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < length ? accent : Colors.transparent,
              border: Border.all(
                color: i < length ? accent : colors.cardBorder,
                width: 2,
              ),
            ),
          ),
      ],
    );
  }
}

class _DialPad extends StatelessWidget {
  const _DialPad({
    required this.colors,
    required this.accentColor,
    required this.busy,
    required this.submitEnabled,
    required this.onDigit,
    required this.onBackspace,
    required this.onSubmit,
  });

  final GlassColors colors;
  final Color accentColor;
  final bool busy;
  final bool submitEnabled;
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onSubmit;

  static const _rows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in _rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [for (final digit in row) _digitKey(digit)],
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [_backspaceKey(), _digitKey('0'), _submitKey()],
          ),
        ),
      ],
    );
  }

  Widget _digitKey(String digit) {
    return TapDepth(
      onTap: busy ? null : () => onDigit(digit),
      child: Container(
        width: 68,
        height: 68,
        margin: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.cardFill,
          border: Border.all(color: colors.cardBorder),
        ),
        alignment: Alignment.center,
        child: Text(
          digit,
          style: TextStyle(
            color: colors.text,
            fontSize: 26,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _backspaceKey() {
    return TapDepth(
      onTap: busy ? null : onBackspace,
      child: SizedBox(
        width: 68,
        height: 68,
        child: Center(
          child: Icon(
            Icons.backspace_outlined,
            color: colors.textMuted,
            size: 24,
          ),
        ),
      ),
    );
  }

  Widget _submitKey() {
    final enabled = submitEnabled && !busy;
    return TapDepth(
      onTap: enabled ? onSubmit : null,
      child: Container(
        width: 68,
        height: 68,
        margin: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: enabled ? accentColor : accentColor.withValues(alpha: 0.25),
        ),
        alignment: Alignment.center,
        child: busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.arrow_forward, color: Colors.white),
      ),
    );
  }
}
