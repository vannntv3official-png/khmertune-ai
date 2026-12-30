import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

/// Safe Firebase Auth wrapper that degrades gracefully into Demo Guest Mode
/// when `google-services.json` / `firebase_options.dart` has not been configured yet.
class FirebaseAuthService {
  bool _initialized = false;
  bool get isFirebaseConfigured => _initialized;

  Future<void> tryInitialize({FirebaseOptions? options}) async {
    try {
      if (Firebase.apps.isEmpty) {
        if (options != null) {
          await Firebase.initializeApp(options: options);
        } else {
          await Firebase.initializeApp();
        }
      }
      _initialized = true;
    } catch (_) {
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

  Stream<User?> get authStateChanges {
    if (!_initialized) return const Stream.empty();
    return FirebaseAuth.instance.authStateChanges();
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
        'Firebase មិនទាន់បានភ្ជាប់ config ទេ។ សូមរត់ flutterfire configure ឬដាក់ google-services.json។',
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
        'Firebase មិនទាន់បានភ្ជាប់ config ទេ។ សូមរត់ flutterfire configure ឬដាក់ google-services.json។',
      );
    }
    final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return cred.user;
  }

  Future<User?> signInAnonymously() async {
    if (!_initialized) {
      throw StateError('Firebase is not configured yet.');
    }
    final cred = await FirebaseAuth.instance.signInAnonymously();
    return cred.user;
  }

  Future<void> signOut() async {
    if (!_initialized) return;
    await FirebaseAuth.instance.signOut();
  }
}
