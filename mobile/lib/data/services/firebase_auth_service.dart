import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

/// Safe Firebase Auth wrapper that degrades gracefully into Demo Guest Mode
/// when `google-services.json` / `GoogleService-Info.plist` has not been added yet.
class FirebaseAuthService {
  bool _initialized = false;
  bool get isFirebaseConfigured => _initialized;

  Future<void> tryInitialize() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _initialized = true;
    } catch (_) {
      // Expected in local dev before running `flutterfire configure`
      _initialized = false;
    }
  }

  User? get currentUser {
    if (!_initialized) return null;
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null;
    }
  }

  Future<String?> getIdToken() async {
    final user = currentUser;
    if (user == null) return null;
    try {
      return await user.getIdToken();
    } catch (_) {
      return null;
    }
  }

  Future<User?> signInWithEmail(String email, String password) async {
    if (!_initialized) {
      throw StateError(
        'Firebase is not configured yet. Add google-services.json or run flutterfire configure.',
      );
    }
    final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return cred.user;
  }

  Future<User?> registerWithEmail(String email, String password) async {
    if (!_initialized) {
      throw StateError(
        'Firebase is not configured yet. Add google-services.json or run flutterfire configure.',
      );
    }
    final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return cred.user;
  }

  Future<void> signOut() async {
    if (!_initialized) return;
    await FirebaseAuth.instance.signOut();
  }
}
