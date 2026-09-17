import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/app_lock_service.dart';

final appLockServiceProvider = Provider<AppLockService>(
  (ref) => AppLockService.instance,
);

/// True once the user has passed the lock screen for this app session.
final isUnlockedProvider = StateProvider<bool>((ref) => false);
