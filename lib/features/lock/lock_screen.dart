import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/lock_providers.dart';

/// Gates the app behind a PIN (first launch: set one up), with biometric
/// unlock offered as a shortcut where the device supports it.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();

  bool? _hasPin;
  bool _biometricsAvailable = false;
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
    if (hasPin && biometricsAvailable) _tryBiometricUnlock();
  }

  Future<void> _tryBiometricUnlock() async {
    final ok = await ref.read(appLockServiceProvider).authenticateWithBiometrics();
    if (ok) _unlock();
  }

  void _unlock() {
    ref.read(isUnlockedProvider.notifier).state = true;
  }

  Future<void> _submitSetup() async {
    final pin = _pinController.text.trim();
    final confirm = _confirmController.text.trim();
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
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasPin == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final isSetup = !_hasPin!;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline, size: 48, color: Theme.of(context).colorScheme.primary),
                const SizedBox(height: 16),
                Text(
                  isSetup ? 'Set up a PIN' : 'Enter your PIN',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (isSetup) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'This protects your documents if this device is lost or unlocked.',
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 24),
                TextField(
                  controller: _pinController,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  decoration: const InputDecoration(labelText: 'PIN'),
                ),
                if (isSetup) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _confirmController,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    decoration: const InputDecoration(labelText: 'Confirm PIN'),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _busy ? null : (isSetup ? _submitSetup : _submitUnlock),
                  child: Text(isSetup ? 'Set PIN' : 'Unlock'),
                ),
                if (!isSetup && _biometricsAvailable) ...[
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: _tryBiometricUnlock,
                    icon: const Icon(Icons.fingerprint),
                    label: const Text('Use biometrics'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
