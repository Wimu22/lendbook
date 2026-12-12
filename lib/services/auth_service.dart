import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';
import 'auth_exception.dart';

/// Talks to Firebase Authentication and the Firestore users collection.
/// Every method throws an [AuthException] with a friendly message when
/// something goes wrong.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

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
      await _users.doc(user.uid).set(user.toMap());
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

  /// Logs the current user out.
  Future<void> logout() async {
    try {
      await _auth.signOut();
    } catch (e) {
      throw _toAuthException(e);
    }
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
      await _users.doc(user.uid).set(user.toMap());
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
          .get();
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
        default:
          return AuthException('Something went wrong. Please try again.');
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
