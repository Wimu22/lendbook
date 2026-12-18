import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/user_model.dart';
import '../utils/network_constants.dart';
import 'auth_exception.dart';

/// Talks to Firebase Authentication and the Firestore users collection.
/// Every method throws an [AuthException] with a friendly message when
/// something goes wrong.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // google_sign_in 7.x: initialize() must be called exactly once per app run.
  // static, so it stays true even if a second AuthService is ever created.
  static bool _googleInitialised = false;

  /// Shortcut to the users collection.
  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  /// Creates a new account and saves the user document in users/{uid}.
  Future<UserModel> register({
    required String email,
    required String password,
    required String username,
    required String displayName,
  }) async {
    final String cleanUsername = username.trim().toLowerCase();
    User? firebaseUser;

    try {
      // 1. Create the login account first. Our security rules only let
      //    logged-in users read the users collection, so we cannot check the
      //    username before this step.
      final UserCredential credential =
          await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw AuthException('Could not create the account. Please try again.');
      }

      // 2. Make sure nobody else already uses this username.
      if (await isUsernameTaken(cleanUsername)) {
        throw AuthException(
            'The username "$cleanUsername" is already taken. Please choose another.');
      }

      // 3. Save the user document.
      final UserModel user = UserModel(
        uid: firebaseUser.uid,
        username: cleanUsername,
        displayName: displayName.trim(),
        email: email.trim(),
        createdAt: DateTime.now(),
      );
      await _users
          .doc(user.uid)
          .set(user.toMap())
          .timeout(NetworkConstants.saveTimeout);
      return user;
    } catch (e) {
      // If step 2 or 3 failed, remove the half-created account so the
      // person can try again with the same email.
      if (firebaseUser != null) {
        try {
          await firebaseUser.delete();
        } catch (_) {
          // Ignore: the original error below is more useful to the user.
        }
      }
      throw _toAuthException(e);
    }
  }

  /// Logs in with email and password, then loads the user document.
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final UserModel? user = await loadUser(credential.user!.uid);
      if (user == null) {
        throw AuthException('Your profile was not found. Please register again.');
      }
      return user;
    } catch (e) {
      throw _toAuthException(e);
    }
  }

  /// Signs in with a Google account.
  /// Returns the user if they already have a LendBook profile, or null if this
  /// is their first Google login. In that case they are logged in to Firebase
  /// but still need to choose a username (see [createGoogleUserProfile]).
  Future<UserModel?> signInWithGoogle() async {
    try {
      await _initialiseGoogle();

      // Shows Google's account picker. Throws GoogleSignInException if the
      // user closes it or something fails.
      final GoogleSignInAccount account =
          await GoogleSignIn.instance.authenticate();

      // The ID token proves to Firebase who the user is.
      final String? idToken = account.authentication.idToken;
      if (idToken == null) {
        throw AuthException('Google sign-in failed. Please try again.');
      }

      final OAuthCredential credential =
          GoogleAuthProvider.credential(idToken: idToken);
      final UserCredential result = await _auth.signInWithCredential(credential);

      // null here means "first Google login, no profile yet".
      return await loadUser(result.user!.uid);
    } catch (e) {
      throw _toAuthException(e);
    }
  }

  /// Saves the profile for a first-time Google user with the username they chose.
  /// The user is already logged in to Firebase, so our security rules allow
  /// the username check.
  Future<UserModel> createGoogleUserProfile(String username) async {
    try {
      final User? firebaseUser = _auth.currentUser;
      if (firebaseUser == null) {
        throw AuthException('Your Google sign-in expired. Please sign in again.');
      }

      final String cleanUsername = username.trim().toLowerCase();
      if (await isUsernameTaken(cleanUsername)) {
        throw AuthException(
            'The username "$cleanUsername" is already taken. Please choose another.');
      }

      final String googleName = firebaseUser.displayName ?? '';
      final UserModel user = UserModel(
        uid: firebaseUser.uid,
        username: cleanUsername,
        // Use the name from the Google account if there is one.
        displayName: googleName.isNotEmpty ? googleName : cleanUsername,
        email: firebaseUser.email ?? '',
        createdAt: DateTime.now(),
      );
      await _users
          .doc(user.uid)
          .set(user.toMap())
          .timeout(NetworkConstants.saveTimeout);
      return user;
    } catch (e) {
      throw _toAuthException(e);
    }
  }

  /// True if someone is logged in to Firebase, even without a LendBook profile
  /// (a Google user who closed the app before choosing a username).
  bool get isFirebaseSignedIn => _auth.currentUser != null;

  /// Logs the current user out.
  Future<void> logout() async {
    try {
      await _auth.signOut();
    } catch (e) {
      throw _toAuthException(e);
    }

    // Also sign out of Google, so next time the account picker is shown
    // again instead of silently reusing the last Google account.
    // In its own try/catch: the user is already logged out of Firebase here,
    // so a Google problem must not be shown as "log out failed".
    try {
      await _initialiseGoogle();
      await GoogleSignIn.instance.signOut();
    } catch (e) {
      debugPrint('Could not sign out of Google: $e');
    }
  }

  /// Calls GoogleSignIn.initialize() the first time only.
  /// No client ID is passed: on Android it is read from google-services.json.
  Future<void> _initialiseGoogle() async {
    if (_googleInitialised) {
      return;
    }
    await GoogleSignIn.instance.initialize();
    _googleInitialised = true;
  }

  /// Returns the logged-in user (e.g. when the app opens), or null if
  /// nobody is logged in. Firebase remembers the login between app starts.
  Future<UserModel?> getCurrentUser() async {
    final User? firebaseUser = _auth.currentUser;
    if (firebaseUser == null) {
      return null;
    }
    return loadUser(firebaseUser.uid);
  }

  /// Saves (creates or replaces) the user document in users/{uid}.
  Future<void> saveUser(UserModel user) async {
    try {
      await _users
          .doc(user.uid)
          .set(user.toMap())
          .timeout(NetworkConstants.saveTimeout);
    } catch (e) {
      throw _toAuthException(e);
    }
  }

  /// Loads the user document from users/{uid}. Returns null if it does not exist.
  Future<UserModel?> loadUser(String uid) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc =
          await _users.doc(uid).get();
      if (!doc.exists || doc.data() == null) {
        return null;
      }
      return UserModel.fromMap(doc.data()!);
    } catch (e) {
      throw _toAuthException(e);
    }
  }

  /// True if another user document already has this username.
  Future<bool> isUsernameTaken(String username) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> result = await _users
          .where('username', isEqualTo: username.trim().toLowerCase())
          .limit(1)
          // Ask the server only: offline, the phone's own copy would wrongly
          // say that nobody uses this username.
          .get(const GetOptions(source: Source.server));
      return result.docs.isNotEmpty;
    } catch (e) {
      throw _toAuthException(e);
    }
  }

  /// Turns any error into an [AuthException] with a message a user understands.
  AuthException _toAuthException(Object error) {
    // Already friendly (thrown by our own code above).
    if (error is AuthException) {
      return error;
    }

    // Saving the profile took too long (see NetworkConstants).
    if (error is TimeoutException) {
      return AuthException(
          'This is taking too long. Please check your internet connection and try again.');
    }

    // Errors from Firebase Authentication.
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return AuthException('Please enter a valid email address.');
        case 'user-disabled':
          return AuthException('This account has been disabled.');
        case 'user-not-found':
          return AuthException('No account found with this email.');
        case 'wrong-password':
          return AuthException('Incorrect password. Please try again.');
        case 'invalid-credential':
          // Newer Firebase versions use this one code for both wrong email
          // and wrong password, so attackers can't tell which emails exist.
          return AuthException('Incorrect email or password.');
        case 'email-already-in-use':
          return AuthException('An account already exists with this email.');
        case 'weak-password':
          return AuthException('Password is too weak. Use at least 6 characters.');
        case 'network-request-failed':
          return AuthException('No internet connection. Please check your connection and try again.');
        case 'too-many-requests':
          return AuthException('Too many attempts. Please wait a moment and try again.');
        case 'operation-not-allowed':
          return AuthException('This sign-in method is not enabled.');
        case 'account-exists-with-different-credential':
          return AuthException(
              'This email already has an account. Please log in with email and password.');
        default:
          return AuthException('Something went wrong. Please try again.');
      }
    }

    // Errors from the Google account picker.
    if (error is GoogleSignInException) {
      switch (error.code) {
        case GoogleSignInExceptionCode.canceled:
          return AuthException('Google sign-in was cancelled.');
        case GoogleSignInExceptionCode.interrupted:
          return AuthException('Google sign-in was interrupted. Please try again.');
        case GoogleSignInExceptionCode.uiUnavailable:
          return AuthException('Could not open Google sign-in on this device.');
        case GoogleSignInExceptionCode.clientConfigurationError:
        case GoogleSignInExceptionCode.providerConfigurationError:
          return AuthException('Google sign-in is not set up correctly for this app.');
        default:
          // The Google picker does not report "no internet" clearly,
          // so mention the connection as the most likely cause.
          return AuthException(
              'Google sign-in failed. Please check your internet connection and try again.');
      }
    }

    // Errors from Firestore (reading or saving the user document).
    if (error is FirebaseException) {
      switch (error.code) {
        case 'unavailable':
          return AuthException('No internet connection. Please check your connection and try again.');
        case 'permission-denied':
          return AuthException('You do not have permission to do this.');
        default:
          return AuthException('Could not save or load your profile. Please try again.');
      }
    }

    return AuthException('Something went wrong. Please try again.');
  }
}
