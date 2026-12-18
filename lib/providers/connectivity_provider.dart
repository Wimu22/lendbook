import 'dart:async';

import 'package:flutter/widgets.dart';

import '../services/connectivity_service.dart';

/// Knows whether the phone is offline, so OfflineBanner can show or hide
/// itself. Blocking actions while offline is done in LoanProvider and
/// NotificationProvider, which check the connection again themselves.
class ConnectivityProvider extends ChangeNotifier {
  final ConnectivityService _connectivityService = ConnectivityService();

  late final StreamSubscription<bool> _subscription;
  late final AppLifecycleListener _lifecycleListener;
  bool _isOffline = false;

  /// True while the phone has no network connection.
  bool get isOffline => _isOffline;

  ConnectivityProvider() {
    _subscription = _connectivityService.offlineChanges.listen(
      _setOffline,
      onError: (Object e) => debugPrint('Connectivity error: $e'),
    );
    // Android does not report changes while the app is in the background,
    // so check again when the user comes back to the app.
    _lifecycleListener = AppLifecycleListener(onResume: _checkNow);
    _checkNow();
  }

  Future<void> _checkNow() async {
    _setOffline(await _connectivityService.isOffline());
  }

  void _setOffline(bool offline) {
    if (offline == _isOffline) return; // nothing changed: no rebuild needed
    _isOffline = offline;
    notifyListeners();
  }

  @override
  void dispose() {
    // Stop listening when the provider is thrown away.
    _subscription.cancel();
    _lifecycleListener.dispose();
    super.dispose();
  }
}
