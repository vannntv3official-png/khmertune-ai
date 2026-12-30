import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/song_project.dart';
import '../../domain/models/user_profile.dart';
import '../../firebase_options.dart';
import '../services/firebase_auth_service.dart';
import '../services/khmertune_api_service.dart';

class KhmerTuneRepository {
  KhmerTuneRepository({
    required KhmerTuneApiService apiService,
    required FirebaseAuthService authService,
  })  : _api = apiService,
        _auth = authService;

  static const _kServerUrlKey = 'khmertune_server_url';
  static const _kDemoUserKey = 'khmertune_demo_user';
  static const _kGeminiApiKeyKey = 'khmertune_gemini_api_key';

  final KhmerTuneApiService _api;
  final FirebaseAuthService _auth;

  KhmerTuneApiService get api => _api;
  FirebaseAuthService get auth => _auth;

  String get serverUrl => _api.baseUrl;
  String get geminiApiKey => _api.geminiApiKey;
  bool get hasGeminiApiKey => _api.geminiApiKey.isNotEmpty;

  Future<void> initialize() async {
    await _auth.tryInitialize(options: DefaultFirebaseOptions.currentPlatform);
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString(_kServerUrlKey);
    if (savedUrl != null && savedUrl.isNotEmpty) {
      _api.baseUrl = savedUrl;
    }
    final demoUser = prefs.getString(_kDemoUserKey) ?? 'khmertune_mobile_demo';
    final savedGeminiKey = prefs.getString(_kGeminiApiKeyKey) ?? '';
    if (savedGeminiKey.isNotEmpty) {
      _api.setGeminiApiKey(savedGeminiKey);
    }
    final token = await _auth.getIdToken();
    _api.setAuthCredentials(bearerToken: token, demoUserId: demoUser);
  }

  Future<void> updateGeminiApiKey(String key) async {
    final cleaned = key.trim();
    _api.setGeminiApiKey(cleaned);
    final prefs = await SharedPreferences.getInstance();
    if (cleaned.isEmpty) {
      await prefs.remove(_kGeminiApiKeyKey);
    } else {
      await prefs.setString(_kGeminiApiKeyKey, cleaned);
    }
  }

  Future<Map<String, dynamic>> testGeminiApiKey({String? overrideKey}) =>
      _api.testGeminiKey(overrideKey: overrideKey);

  Future<void> updateServerUrl(String url) async {
    _api.baseUrl = url;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kServerUrlKey, _api.baseUrl);
  }

  Future<void> syncAuthToken() async {
    final token = await _auth.getIdToken();
    _api.setAuthCredentials(bearerToken: token);
  }

  String resolveMediaUrl(String? path) => _api.resolveMediaUrl(path);

  Future<Map<String, dynamic>> checkHealth() => _api.fetchHealth();
  Future<UserProfile> getProfile() => _api.fetchMe();
  Future<List<CreditPackage>> getCreditPackages() => _api.fetchCreditPackages();

  Future<Map<String, dynamic>> topupCredits({
    required String packageId,
    required String paymentMethod,
  }) =>
      _api.createTopupIntent(
        packageId: packageId,
        paymentMethod: paymentMethod,
      );

  Future<List<SongProject>> listSongs() => _api.listSongs();
  Future<SongProject> getSong(String id) => _api.getSong(id);

  Future<SongProject> uploadSong({
    required File audioFile,
    String? title,
    String? artist,
  }) =>
      _api.uploadSong(audioFile: audioFile, title: title, artist: artist);

  Future<SongProject> createFromLink({
    required String url,
    String? title,
    String? artist,
  }) =>
      _api.createSongFromLink(url: url, title: title, artist: artist);

  Future<SongProject> saveLyrics({
    required String songId,
    required List<LyricLine> lyrics,
  }) =>
      _api.updateLyrics(songId: songId, lyrics: lyrics);

  Future<SongProject> generateCover({
    required String songId,
    required VoiceStyle voiceStyle,
    bool useSingableLyrics = true,
  }) =>
      _api.generateCover(
        songId: songId,
        voiceStyle: voiceStyle,
        useSingableLyrics: useSingableLyrics,
      );

  Future<SongProject> exportMp3({
    required String songId,
    required double originalVocalVolume,
    required double khmerVocalVolume,
    required double instrumentalVolume,
  }) =>
      _api.exportCustomMp3(
        songId: songId,
        originalVocalVolume: originalVocalVolume,
        khmerVocalVolume: khmerVocalVolume,
        instrumentalVolume: instrumentalVolume,
      );

  Future<SongProject> exportVideo({
    required String songId,
    required String aspectRatio,
    required String lyricMode,
    required bool showOriginalLyrics,
    required double originalVocalVolume,
    required double khmerVocalVolume,
    required double instrumentalVolume,
  }) =>
      _api.exportLyricVideo(
        songId: songId,
        aspectRatio: aspectRatio,
        lyricMode: lyricMode,
        showOriginalLyrics: showOriginalLyrics,
        originalVocalVolume: originalVocalVolume,
        khmerVocalVolume: khmerVocalVolume,
        instrumentalVolume: instrumentalVolume,
      );

  Future<void> deleteSong(String id) => _api.deleteSong(id);
}
