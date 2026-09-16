import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/lock_providers.dart';
import '../../providers/settings_providers.dart';
import '../../theme/app_background.dart';
import '../../theme/glass_card.dart';
import '../../theme/glass_input.dart';
import '../../theme/glass_theme.dart';
import '../../theme/icon_badge.dart';

/// Gates the app behind a PIN (first launch: set one up, along with a
/// display name), with biometric unlock offered as a shortcut where the
/// device supports it.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  static const _accentColor = Color(0xFF818CF8);

  final _nameController = TextEditingController();
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();
  final _pinFocusNode = FocusNode();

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
    final biometricsAvailable = hasPin ? await service.canUseBiometrics() : false;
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
    final ok = await ref.read(appLockServiceProvider).authenticateWithBiometrics();
    if (!mounted) return;
    if (ok) {
      _unlock();
      return;
    }
    setState(() => _authenticating = false);
    // A dismissed biometric prompt can leave Flutter's text-input
    // connection stale on iOS, so the PIN field silently stops accepting
    // taps/typing until focus is explicitly re-requested.
    _focusPinField();
  }

  void _focusPinField() {
    if (!mounted) return;
    _pinFocusNode.unfocus();
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) _pinFocusNode.requestFocus();
    });
  }

  void _unlock() {
    ref.read(isUnlockedProvider.notifier).state = true;
  }

  Future<void> _submitSetup() async {
    final name = _nameController.text.trim();
    final pin = _pinController.text.trim();
    final confirm = _confirmController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Please tell us your name');
      return;
    }
    if (pin.length < 4) {
      setState(() => _error = 'PIN must be at least 4 digits');
      return;
    }
    if (pin != confirm) {
      setState(() => _error = 'PINs do not match');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    await ref.read(settingsServiceProvider).setUserName(name);
    ref.read(userNameProvider.notifier).state = name;
    await ref.read(appLockServiceProvider).setPin(pin);
    _unlock();
  }

  Future<void> _submitUnlock() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await ref.read(appLockServiceProvider).verifyPin(_pinController.text.trim());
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
    });
    _pinController.clear();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _pinController.dispose();
    _confirmController.dispose();
    _pinFocusNode.dispose();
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

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: GlassCard(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconBadge(icon: Icons.shield_outlined, color: _accentColor, size: 64),
                      const SizedBox(height: 20),
                      Text(
                        isSetup ? 'Welcome to Veyra' : 'Enter your PIN',
                        style: TextStyle(
                          color: colors.text,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (isSetup) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Set up your name and a PIN to protect your documents if this '
                          'device is lost or unlocked.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: colors.textMuted),
                        ),
                        const SizedBox(height: 20),
                        TextField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          style: glassInputTextStyle(colors),
                          decoration: glassInputDecoration('Your name', colors),
                        ),
                      ],
                      if (_authenticating) ...[
                        const SizedBox(height: 20),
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
                            Text('Authenticating…', style: TextStyle(color: colors.textMuted)),
                          ],
                        ),
                      ],
                      const SizedBox(height: 20),
                      TextField(
                        controller: _pinController,
                        focusNode: _pinFocusNode,
                        autofocus: !_biometricsAvailable,
                        obscureText: true,
                        obscuringCharacter: '●',
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        style: glassInputTextStyle(colors).copyWith(fontSize: 24, letterSpacing: 8),
                        decoration: glassInputDecoration('PIN', colors),
                      ),
                      if (isSetup) ...[
                        const SizedBox(height: 16),
                        TextField(
                          controller: _confirmController,
                          obscureText: true,
                          obscuringCharacter: '●',
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          style:
                              glassInputTextStyle(colors).copyWith(fontSize: 24, letterSpacing: 8),
                          decoration: glassInputDecoration('Confirm PIN', colors),
                        ),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 16),
                        Text(_error!, style: const TextStyle(color: Colors.orangeAccent)),
                      ],
                      const SizedBox(height: 28),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _busy ? null : (isSetup ? _submitSetup : _submitUnlock),
                          style: FilledButton.styleFrom(
                            backgroundColor: _accentColor,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: Text(isSetup ? 'Get started' : 'Unlock'),
                        ),
                      ),
                      if (!isSetup && _biometricsAvailable) ...[
                        const SizedBox(height: 12),
                        TextButton.icon(
                          onPressed: _tryBiometricUnlock,
                          icon: const Icon(Icons.fingerprint, color: _accentColor),
                          label: const Text(
                            'Use biometrics',
                            style: TextStyle(color: _accentColor),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
