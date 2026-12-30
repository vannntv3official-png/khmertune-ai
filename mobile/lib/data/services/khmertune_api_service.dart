import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../domain/models/song_project.dart';
import '../../domain/models/user_profile.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class KhmerTuneApiService {
  KhmerTuneApiService({
    required String baseUrl,
    http.Client? client,
  })  : _baseUrl = _normalizeBaseUrl(baseUrl),
        _client = client ?? http.Client();

  String _baseUrl;
  final http.Client _client;
  String? _authToken;
  String _demoUserId = 'demo_user';
  String _geminiApiKey = '';

  String get baseUrl => _baseUrl;
  String get geminiApiKey => _geminiApiKey;

  set baseUrl(String value) {
    _baseUrl = _normalizeBaseUrl(value);
  }

  void setGeminiApiKey(String key) {
    _geminiApiKey = key.trim();
  }

  void setAuthCredentials({String? bearerToken, String? demoUserId}) {
    _authToken = bearerToken;
    if (demoUserId != null && demoUserId.trim().isNotEmpty) {
      _demoUserId = demoUserId.trim();
    }
  }

  static String _normalizeBaseUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  String resolveMediaUrl(String? relativeOrAbsolute) {
    if (relativeOrAbsolute == null || relativeOrAbsolute.isEmpty) return '';
    if (relativeOrAbsolute.startsWith('http://') ||
        relativeOrAbsolute.startsWith('https://')) {
      return relativeOrAbsolute;
    }
    return '$_baseUrl$relativeOrAbsolute';
  }

  Map<String, String> _headers({bool jsonContent = true}) {
    final map = <String, String>{
      'X-Demo-User': _demoUserId,
    };
    if (jsonContent) {
      map['Content-Type'] = 'application/json; charset=utf-8';
    }
    if (_authToken != null && _authToken!.isNotEmpty) {
      map['Authorization'] = 'Bearer $_authToken';
    }
    if (_geminiApiKey.isNotEmpty) {
      map['X-Gemini-Api-Key'] = _geminiApiKey;
    }
    return map;
  }

  dynamic _decodeResponse(http.Response res) {
    final bodyText = utf8.decode(res.bodyBytes);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (bodyText.isEmpty) return null;
      return jsonDecode(bodyText);
    }
    String detail = 'Server error (${res.statusCode})';
    try {
      final parsed = jsonDecode(bodyText);
      if (parsed is Map && parsed['detail'] != null) {
        detail = parsed['detail'].toString();
      }
    } catch (_) {
      if (bodyText.isNotEmpty) detail = bodyText;
    }
    throw ApiException(detail, statusCode: res.statusCode);
  }

  Future<Map<String, dynamic>> fetchHealth() async {
    final res = await _client
        .get(Uri.parse('$_baseUrl/api/health'), headers: _headers(jsonContent: false))
        .timeout(const Duration(seconds: 10));
    return (_decodeResponse(res) as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> testGeminiKey({String? overrideKey}) async {
    final headers = _headers(jsonContent: false);
    if (overrideKey != null && overrideKey.trim().isNotEmpty) {
      headers['X-Gemini-Api-Key'] = overrideKey.trim();
    }
    final res = await _client
        .post(Uri.parse('$_baseUrl/api/ai/test-key'), headers: headers)
        .timeout(const Duration(seconds: 30));
    return (_decodeResponse(res) as Map).cast<String, dynamic>();
  }

  Future<UserProfile> fetchMe() async {
    final res = await _client
        .get(Uri.parse('$_baseUrl/api/me'), headers: _headers(jsonContent: false))
        .timeout(const Duration(seconds: 15));
    final data = (_decodeResponse(res) as Map).cast<String, dynamic>();
    return UserProfile.fromJson(data);
  }

  Future<List<CreditPackage>> fetchCreditPackages() async {
    final res = await _client
        .get(
          Uri.parse('$_baseUrl/api/credits/packages'),
          headers: _headers(jsonContent: false),
        )
        .timeout(const Duration(seconds: 15));
    final data = (_decodeResponse(res) as Map).cast<String, dynamic>();
    final list = (data['packages'] as List<dynamic>? ?? const []);
    return list
        .whereType<Map<String, dynamic>>()
        .map(CreditPackage.fromJson)
        .toList();
  }

  Future<Map<String, dynamic>> createTopupIntent({
    required String packageId,
    required String paymentMethod,
  }) async {
    final res = await _client
        .post(
          Uri.parse('$_baseUrl/api/credits/topup-intent'),
          headers: _headers(),
          body: jsonEncode({
            'package_id': packageId,
            'payment_method': paymentMethod,
          }),
        )
        .timeout(const Duration(seconds: 20));
    return (_decodeResponse(res) as Map).cast<String, dynamic>();
  }

  Future<List<SongProject>> listSongs() async {
    final res = await _client
        .get(Uri.parse('$_baseUrl/api/songs'), headers: _headers(jsonContent: false))
        .timeout(const Duration(seconds: 15));
    final data = _decodeResponse(res) as List<dynamic>;
    return data
        .whereType<Map<String, dynamic>>()
        .map(SongProject.fromJson)
        .toList();
  }

  Future<SongProject> getSong(String songId) async {
    final res = await _client
        .get(
          Uri.parse('$_baseUrl/api/songs/$songId'),
          headers: _headers(jsonContent: false),
        )
        .timeout(const Duration(seconds: 15));
    final data = (_decodeResponse(res) as Map).cast<String, dynamic>();
    return SongProject.fromJson(data);
  }

  Future<SongProject> uploadSong({
    required File audioFile,
    String? title,
    String? artist,
  }) async {
    final uri = Uri.parse('$_baseUrl/api/songs/upload');
    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll(_headers(jsonContent: false));
    if (title != null && title.trim().isNotEmpty) {
      request.fields['title'] = title.trim();
    }
    if (artist != null && artist.trim().isNotEmpty) {
      request.fields['artist'] = artist.trim();
    }
    request.files.add(
      await http.MultipartFile.fromPath('file', audioFile.path),
    );
    final streamed = await request.send().timeout(const Duration(minutes: 2));
    final res = await http.Response.fromStream(streamed);
    final data = (_decodeResponse(res) as Map).cast<String, dynamic>();
    return SongProject.fromJson(data);
  }

  Future<SongProject> createSongFromLink({
    required String url,
    String? title,
    String? artist,
  }) async {
    final res = await _client
        .post(
          Uri.parse('$_baseUrl/api/songs/from-link'),
          headers: _headers(),
          body: jsonEncode({
            'url': url.trim(),
            if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
            if (artist != null && artist.trim().isNotEmpty) 'artist': artist.trim(),
          }),
        )
        .timeout(const Duration(seconds: 30));
    final data = (_decodeResponse(res) as Map).cast<String, dynamic>();
    return SongProject.fromJson(data);
  }

  Future<SongProject> updateLyrics({
    required String songId,
    required List<LyricLine> lyrics,
  }) async {
    final res = await _client
        .put(
          Uri.parse('$_baseUrl/api/songs/$songId/lyrics'),
          headers: _headers(),
          body: jsonEncode({
            'lyrics': lyrics.map((e) => e.toJson()).toList(),
          }),
        )
        .timeout(const Duration(seconds: 20));
    final data = (_decodeResponse(res) as Map).cast<String, dynamic>();
    return SongProject.fromJson(data);
  }

  Future<SongProject> generateCover({
    required String songId,
    required VoiceStyle voiceStyle,
    bool useSingableLyrics = true,
  }) async {
    final res = await _client
        .post(
          Uri.parse('$_baseUrl/api/songs/$songId/generate-cover'),
          headers: _headers(),
          body: jsonEncode({
            'voice_style': voiceStyle.apiValue,
            'use_singable_lyrics': useSingableLyrics,
          }),
        )
        .timeout(const Duration(seconds: 30));
    final data = (_decodeResponse(res) as Map).cast<String, dynamic>();
    return SongProject.fromJson(data);
  }

  Future<SongProject> exportCustomMp3({
    required String songId,
    required double originalVocalVolume,
    required double khmerVocalVolume,
    required double instrumentalVolume,
  }) async {
    final res = await _client
        .post(
          Uri.parse('$_baseUrl/api/songs/$songId/export/mp3'),
          headers: _headers(),
          body: jsonEncode({
            'original_vocal_volume': originalVocalVolume,
            'khmer_vocal_volume': khmerVocalVolume,
            'instrumental_volume': instrumentalVolume,
          }),
        )
        .timeout(const Duration(minutes: 2));
    final data = (_decodeResponse(res) as Map).cast<String, dynamic>();
    return SongProject.fromJson(data);
  }

  Future<SongProject> exportLyricVideo({
    required String songId,
    required String aspectRatio,
    required String lyricMode,
    required bool showOriginalLyrics,
    required double originalVocalVolume,
    required double khmerVocalVolume,
    required double instrumentalVolume,
  }) async {
    final res = await _client
        .post(
          Uri.parse('$_baseUrl/api/songs/$songId/export/video'),
          headers: _headers(),
          body: jsonEncode({
            'aspect_ratio': aspectRatio,
            'lyric_mode': lyricMode,
            'show_original_lyrics': showOriginalLyrics,
            'original_vocal_volume': originalVocalVolume,
            'khmer_vocal_volume': khmerVocalVolume,
            'instrumental_volume': instrumentalVolume,
          }),
        )
        .timeout(const Duration(minutes: 3));
    final data = (_decodeResponse(res) as Map).cast<String, dynamic>();
    return SongProject.fromJson(data);
  }

  Future<void> deleteSong(String songId) async {
    final res = await _client
        .delete(
          Uri.parse('$_baseUrl/api/songs/$songId'),
          headers: _headers(jsonContent: false),
        )
        .timeout(const Duration(seconds: 15));
    _decodeResponse(res);
  }
}
