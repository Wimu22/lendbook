import 'package:connectivity_plus/connectivity_plus.dart';

/// Asks the phone whether it has a network connection (Wi-Fi, mobile data...).
///
/// Note: this only knows if the phone is CONNECTED, not if the internet
/// really works (e.g. Wi-Fi with no data left). That is why the Firestore
/// services still handle "no internet" errors and slow saves themselves.
class ConnectivityService {
  final Connectivity _connectivity = Connectivity();

  /// True if the phone has no connection at all right now.
  Future<bool> isOffline() async {
    try {
      return _hasNoConnection(await _connectivity.checkConnectivity());
    } catch (e) {
      // If we can't find out, don't block the user: let Firestore try.
      return false;
    }
  }

  /// Sends true (offline) or false (online) each time the connection changes.
  Stream<bool> get offlineChanges =>
      _connectivity.onConnectivityChanged.map(_hasNoConnection);

  /// The package gives a list, because a phone can use Wi-Fi and mobile data
  /// at the same time. With no connection, the list contains "none".
  bool _hasNoConnection(List<ConnectivityResult> results) {
    return results.contains(ConnectivityResult.none);
  }
}
