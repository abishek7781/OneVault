import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The selected tab in [HomeShell] (0=Dashboard, 1=Documents, 2=Backup).
/// Lifted out of HomeShell's local state so other screens (e.g. a
/// dashboard quick action) can switch tabs.
final homeTabIndexProvider = StateProvider<int>((ref) => 0);
