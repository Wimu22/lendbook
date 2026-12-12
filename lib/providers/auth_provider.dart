import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../services/auth_exception.dart';
import '../services/auth_service.dart';

/// Holds the logged-in user and a loading flag for the screens.
/// Screens call these methods; this class calls AuthService and then
/// notifyListeners() so the screens rebuild.
class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  UserModel? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  bool _hasCheckedLogin = false;
  bool _needsUsername = false;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _currentUser != null;

  /// False until the app has checked for a saved login when it opens.
  /// Kept separate from [isLoading] so the start-up spinner does not
  /// replace the login screen while the user is logging in.
  bool get hasCheckedLogin => _hasCheckedLogin;

  /// True for a first-time Google user who is signed in but has not chosen
  /// a username yet. AuthGate then shows the Choose Username screen.
  bool get needsUsername => _needsUsername;

  /// The last friendly error message, or null if the last action worked.
  String? get errorMessage => _errorMessage;

  /// Registers a new user. Returns true if it worked; if not, the reason is
  /// in [errorMessage].
  Future<bool> register({
    required String email,
    required String password,
    required String username,
    required String displayName,
  }) async {
    return _run(() async {
      _currentUser = await _authService.register(
        email: email,
        password: password,
        username: username,
        displayName: displayName,
      );
    });
  }

  /// Logs in. Returns true if it worked; if not, the reason is in [errorMessage].
  Future<bool> login({required String email, required String password}) async {
    return _run(() async {
      _currentUser = await _authService.login(email: email, password: password);
    });
  }

  /// Signs in with Google. Returns true if it worked (check [needsUsername]
  /// afterwards); if not, the reason is in [errorMessage].
  Future<bool> signInWithGoogle() async {
    return _run(() async {
      final UserModel? user = await _authService.signInWithGoogle();
      _currentUser = user;
      // No profile yet means this is their first Google login.
      _needsUsername = user == null;
    });
  }

  /// Saves the username chosen by a first-time Google user.
  Future<bool> completeGoogleSignUp(String username) async {
    return _run(() async {
      _currentUser = await _authService.createGoogleUserProfile(username);
      _needsUsername = false;
    });
  }

  /// Logs out and forgets the current user. Also used when a first-time
  /// Google user presses Cancel on the Choose Username screen.
  Future<bool> logout() async {
    return _run(() async {
      await _authService.logout();
      _currentUser = null;
      _needsUsername = false;
    });
  }

  /// Called when the app opens, to restore a login remembered by Firebase.
  Future<void> loadCurrentUser() async {
    await _run(() async {
      _currentUser = await _authService.getCurrentUser();
      // Signed in to Firebase but no profile: a Google user who closed the
      // app before choosing a username. Ask them again.
      _needsUsername = _currentUser == null && _authService.isFirebaseSignedIn;
    });
    _hasCheckedLogin = true;
    notifyListeners();
  }

  /// Shared steps for every action: show loading, run the action,
  /// remember a friendly error if it fails, then hide loading.
  Future<bool> _run(Future<void> Function() action) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    bool success = false;
    try {
      await action();
      success = true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = 'Something went wrong. Please try again.';
    }

    _isLoading = false;
    notifyListeners();
    return success;
  }
}
