import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../data/repositories/khmertune_repository.dart';
import '../../../../data/services/audio_mixer_service.dart';
import '../../../../domain/models/song_project.dart';

class SongDetailViewModel extends ChangeNotifier {
  SongDetailViewModel({
    required this.repository,
    required SongProject initialSong,
    AudioMixerService? mixerService,
  })  : _song = initialSong,
        _mixer = mixerService ?? AudioMixerService() {
    _attachAudioStreams();
  }

  final KhmerTuneRepository repository;
  final AudioMixerService _mixer;

  SongProject _song;
  bool _showSingable = true;
  bool _showOriginalLyrics = true;
  VoiceStyle _selectedVoice = VoiceStyle.femaleKhmer;

  bool _isBusy = false;
  bool _isAudioLoading = false;
  bool _isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  double _instVolume = 0.9;
  double _origVocalVolume = 0.8;
  double _khmerVocalVolume = 0.0;

  String? _statusBanner;
  String? _errorMessage;

  Timer? _pollTimer;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration?>? _durSub;
  StreamSubscription<PlayerState>? _stateSub;
  String? _loadedTracksKey;

  SongProject get song => _song;
  bool get showSingable => _showSingable;
  bool get showOriginalLyrics => _showOriginalLyrics;
  VoiceStyle get selectedVoice => _selectedVoice;
  bool get isBusy => _isBusy;
  bool get isAudioLoading => _isAudioLoading;
  bool get isPlaying => _isPlaying;
  Duration get position => _position;
  Duration get duration => _duration;

  double get instVolume => _instVolume;
  double get origVocalVolume => _origVocalVolume;
  double get khmerVocalVolume => _khmerVocalVolume;
  bool get hasKhmerCover =>
      _song.tracks.khmerVocalUrl != null && _song.tracks.khmerVocalUrl!.isNotEmpty;

  String? get statusBanner => _statusBanner;
  String? get errorMessage => _errorMessage;

  String resolveMediaUrl(String? path) => repository.resolveMediaUrl(path);

  int get activeLyricIndex {
    final sec = _position.inMilliseconds / 1000.0;
    for (var i = 0; i < _song.lyrics.length; i++) {
      final line = _song.lyrics[i];
      if (sec >= line.startSec && sec <= line.endSec + 0.35) {
        return i;
      }
    }
    return -1;
  }

  void _attachAudioStreams() {
    _posSub = _mixer.positionStream.listen((pos) {
      _position = pos;
      notifyListeners();
    });
    _durSub = _mixer.durationStream.listen((dur) {
      if (dur != null) {
        _duration = dur;
        notifyListeners();
      }
    });
    _stateSub = _mixer.playerStateStream.listen((state) {
      _isPlaying = state.playing;
      if (state.processingState == ProcessingState.completed) {
        _mixer.pause();
        _mixer.seek(Duration.zero);
      }
      notifyListeners();
    });
  }

  Future<void> initialize() async {
    _selectedVoice = _song.voiceStyle;
    await refreshSong();
  }

  Future<void> refreshSong() async {
    try {
      final latest = await repository.getSong(_song.id);
      _song = latest;
      _syncPolling();
      await _ensureAudioLoaded();
    } catch (e) {
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  void _syncPolling() {
    if (_song.status.isProcessing && _pollTimer == null) {
      _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
        refreshSong();
      });
    } else if (!_song.status.isProcessing && _pollTimer != null) {
      _pollTimer?.cancel();
      _pollTimer = null;
    }
  }

  Future<void> _ensureAudioLoaded() async {
    final inst = _song.tracks.instrumentalUrl;
    if (inst == null || inst.isEmpty) return;
    final key =
        '${inst}_${_song.tracks.vocalsUrl ?? ''}_${_song.tracks.khmerVocalUrl ?? ''}';
    if (_loadedTracksKey == key) return;

    _isAudioLoading = true;
    notifyListeners();
    try {
      await _mixer.loadStems(
        instrumentalUrl: repository.resolveMediaUrl(inst),
        originalVocalUrl: repository.resolveMediaUrl(_song.tracks.vocalsUrl),
        khmerVocalUrl: repository.resolveMediaUrl(_song.tracks.khmerVocalUrl),
      );
      _instVolume = _mixer.instVolume;
      _origVocalVolume = _mixer.origVocalVolume;
      _khmerVocalVolume = _mixer.khmerVocalVolume;
      _loadedTracksKey = key;
    } catch (e) {
      _errorMessage = 'Audio load error: $e';
    } finally {
      _isAudioLoading = false;
      notifyListeners();
    }
  }

  void toggleLyricMode(bool singable) {
    _showSingable = singable;
    notifyListeners();
  }

  void toggleShowOriginal(bool show) {
    _showOriginalLyrics = show;
    notifyListeners();
  }

  void setVoiceStyle(VoiceStyle style) {
    _selectedVoice = style;
    notifyListeners();
  }

  Future<void> togglePlayPause() async {
    if (!_mixer.isReady) return;
    if (_isPlaying) {
      await _mixer.pause();
    } else {
      await _mixer.play();
    }
  }

  Future<void> seekTo(Duration pos) async {
    await _mixer.seek(pos);
  }

  Future<void> setInstVolume(double value) async {
    _instVolume = value;
    await _mixer.setVolumes(instrumental: value);
    notifyListeners();
  }

  Future<void> setOrigVocalVolume(double value) async {
    _origVocalVolume = value;
    await _mixer.setVolumes(originalVocal: value);
    notifyListeners();
  }

  Future<void> setKhmerVocalVolume(double value) async {
    _khmerVocalVolume = value;
    await _mixer.setVolumes(khmerVocal: value);
    notifyListeners();
  }

  Future<void> applyKaraokePreset() async {
    _instVolume = 1.0;
    _origVocalVolume = 0.0;
    _khmerVocalVolume = 0.0;
    await _mixer.setVolumes(instrumental: 1.0, originalVocal: 0.0, khmerVocal: 0.0);
    notifyListeners();
  }

  Future<void> applyKhmerCoverPreset() async {
    _instVolume = 0.9;
    _origVocalVolume = 0.0;
    _khmerVocalVolume = hasKhmerCover ? 1.0 : 0.0;
    await _mixer.setVolumes(
      instrumental: _instVolume,
      originalVocal: _origVocalVolume,
      khmerVocal: _khmerVocalVolume,
    );
    notifyListeners();
  }

  Future<bool> saveEditedLyrics(List<LyricLine> updated) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _song = await repository.saveLyrics(songId: _song.id, lyrics: updated);
      _statusBanner = _song.statusMessage;
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> generateAiCover() async {
    _isBusy = true;
    _errorMessage = null;
    _statusBanner = null;
    notifyListeners();
    try {
      _song = await repository.generateCover(
        songId: _song.id,
        voiceStyle: _selectedVoice,
        useSingableLyrics: _showSingable,
      );
      _statusBanner = _song.statusMessage;
      _syncPolling();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<String?> exportCustomMp3() async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _song = await repository.exportMp3(
        songId: _song.id,
        originalVocalVolume: _origVocalVolume,
        khmerVocalVolume: _khmerVocalVolume,
        instrumentalVolume: _instVolume,
      );
      _statusBanner = _song.statusMessage;
      return resolveMediaUrl(_song.tracks.exportedMp3Url);
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<String?> exportLyricVideo({String aspectRatio = '9:16'}) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _song = await repository.exportVideo(
        songId: _song.id,
        aspectRatio: aspectRatio,
        lyricMode: _showSingable ? 'singable' : 'literal',
        showOriginalLyrics: _showOriginalLyrics,
        originalVocalVolume: _origVocalVolume,
        khmerVocalVolume: _khmerVocalVolume,
        instrumentalVolume: _instVolume,
      );
      _statusBanner = _song.statusMessage;
      return resolveMediaUrl(_song.tracks.exportedVideoUrl);
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
    _stateSub?.cancel();
    _mixer.dispose();
    super.dispose();
  }
}
