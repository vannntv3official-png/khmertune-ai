import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/khmertune_repository.dart';
import '../../../../domain/models/song_project.dart';
import '../../../../domain/models/user_profile.dart';

class StudioViewModel extends ChangeNotifier {
  StudioViewModel({required this.repository});

  final KhmerTuneRepository repository;

  UserProfile? _profile;
  List<SongProject> _songs = const [];
  List<CreditPackage> _packages = const [];
  Map<String, dynamic>? _serverHealth;

  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _infoMessage;
  Timer? _pollTimer;

  UserProfile? get profile => _profile;
  List<SongProject> get songs => _songs;
  List<CreditPackage> get packages => _packages;
  Map<String, dynamic>? get serverHealth => _serverHealth;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  String? get infoMessage => _infoMessage;
  bool get isConnected => _serverHealth != null;
  String get serverUrl => repository.serverUrl;
  String get geminiApiKey => repository.geminiApiKey;
  bool get hasGeminiApiKey => repository.hasGeminiApiKey;
  bool get isGeminiLive =>
      (_serverHealth?['providers'] as Map?)?['gemini_live'] == true;
  bool get isFirebaseConfigured => repository.auth.isFirebaseConfigured;
  bool get isFirebaseSignedIn => repository.auth.currentUser != null;
  String? get firebaseUserEmail => repository.auth.currentUser?.email;

  Future<void> initialize() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await repository.initialize();
      await refreshAll();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshAll() async {
    _errorMessage = null;
    try {
      final results = await Future.wait([
        repository.checkHealth(),
        repository.getProfile(),
        repository.listSongs(),
        repository.getCreditPackages(),
      ]);
      _serverHealth = results[0] as Map<String, dynamic>;
      _profile = results[1] as UserProfile;
      _songs = results[2] as List<SongProject>;
      _packages = results[3] as List<CreditPackage>;
      _syncPolling();
    } catch (e) {
      _serverHealth = null;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  void _syncPolling() {
    final hasActiveJob = _songs.any((s) => s.status.isProcessing);
    if (hasActiveJob && _pollTimer == null) {
      _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
        refreshAll();
      });
    } else if (!hasActiveJob && _pollTimer != null) {
      _pollTimer?.cancel();
      _pollTimer = null;
    }
  }

  Future<SongProject?> uploadAudio({
    required File audioFile,
    String? title,
    String? artist,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();
    try {
      final song = await repository.uploadSong(
        audioFile: audioFile,
        title: title,
        artist: artist,
      );
      await refreshAll();
      return song;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<SongProject?> createFromLink({
    required String url,
    String? title,
    String? artist,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();
    try {
      final song = await repository.createFromLink(
        url: url,
        title: title,
        artist: artist,
      );
      await refreshAll();
      return song;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> deleteSong(String songId) async {
    try {
      await repository.deleteSong(songId);
      await refreshAll();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<String?> topupCredits({
    required String packageId,
    required String paymentMethod,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final res = await repository.topupCredits(
        packageId: packageId,
        paymentMethod: paymentMethod,
      );
      _infoMessage = (res['message'] ?? '').toString();
      await refreshAll();
      return _infoMessage;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> updateServerUrl(String url) async {
    await repository.updateServerUrl(url);
    await refreshAll();
  }

  Future<Map<String, dynamic>> saveAndTestGeminiApiKey(String rawKey) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await repository.updateGeminiApiKey(rawKey);
      final result = await repository.testGeminiApiKey(overrideKey: rawKey);
      await refreshAll();
      return result;
    } catch (e) {
      return {
        'valid': false,
        'message': e.toString(),
      };
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> clearGeminiApiKey() async {
    await repository.updateGeminiApiKey('');
    await refreshAll();
  }

  Future<String?> signInWithEmail(String email, String password) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await repository.auth.signInWithEmail(email, password);
      await repository.syncAuthToken();
      await refreshAll();
      return null;
    } catch (e) {
      return e.toString();
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<String?> registerWithEmail(String email, String password) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await repository.auth.registerWithEmail(email, password);
      await repository.syncAuthToken();
      await refreshAll();
      return null;
    } catch (e) {
      return e.toString();
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> signOutFirebase() async {
    await repository.auth.signOut();
    await repository.syncAuthToken();
    await refreshAll();
  }

  void clearMessages() {
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }
}
