import 'dart:async';

import 'package:just_audio/just_audio.dart';

/// Synchronized 3-stem audio playback engine for Karaoke & AI Cover mixing:
/// - Track 1: Instrumental stem
/// - Track 2: Original vocal stem
/// - Track 3: Khmer AI vocal stem (optional until Stage 2 completes)
class AudioMixerService {
  final AudioPlayer _instPlayer = AudioPlayer();
  final AudioPlayer _origVocalPlayer = AudioPlayer();
  final AudioPlayer _khmerVocalPlayer = AudioPlayer();

  bool _hasInst = false;
  bool _hasOrigVocal = false;
  bool _hasKhmerVocal = false;

  double _instVolume = 0.9;
  double _origVocalVolume = 0.8;
  double _khmerVocalVolume = 0.0;

  double get instVolume => _instVolume;
  double get origVocalVolume => _origVocalVolume;
  double get khmerVocalVolume => _khmerVocalVolume;

  bool get hasKhmerVocal => _hasKhmerVocal;
  bool get isReady => _hasInst;

  Stream<Duration> get positionStream => _instPlayer.positionStream;
  Stream<Duration?> get durationStream => _instPlayer.durationStream;
  Stream<PlayerState> get playerStateStream => _instPlayer.playerStateStream;

  Duration get position => _instPlayer.position;
  Duration get duration => _instPlayer.duration ?? Duration.zero;
  bool get isPlaying => _instPlayer.playing;

  Future<void> loadStems({
    required String instrumentalUrl,
    String? originalVocalUrl,
    String? khmerVocalUrl,
  }) async {
    await stop();
    _hasInst = false;
    _hasOrigVocal = false;
    _hasKhmerVocal = false;

    if (instrumentalUrl.isNotEmpty) {
      await _instPlayer.setUrl(instrumentalUrl);
      _hasInst = true;
    }
    if (originalVocalUrl != null && originalVocalUrl.isNotEmpty) {
      await _origVocalPlayer.setUrl(originalVocalUrl);
      _hasOrigVocal = true;
    }
    if (khmerVocalUrl != null && khmerVocalUrl.isNotEmpty) {
      await _khmerVocalPlayer.setUrl(khmerVocalUrl);
      _hasKhmerVocal = true;
      // Default to AI Khmer cover balance when Khmer vocal stem exists
      _instVolume = 0.9;
      _origVocalVolume = 0.0;
      _khmerVocalVolume = 1.0;
    } else {
      _instVolume = 0.95;
      _origVocalVolume = 0.85;
      _khmerVocalVolume = 0.0;
    }

    await _applyVolumes();
  }

  Future<void> _applyVolumes() async {
    if (_hasInst) await _instPlayer.setVolume(_instVolume.clamp(0.0, 1.0));
    if (_hasOrigVocal) {
      await _origVocalPlayer.setVolume(_origVocalVolume.clamp(0.0, 1.0));
    }
    if (_hasKhmerVocal) {
      await _khmerVocalPlayer.setVolume(_khmerVocalVolume.clamp(0.0, 1.0));
    }
  }

  Future<void> setVolumes({
    double? instrumental,
    double? originalVocal,
    double? khmerVocal,
  }) async {
    if (instrumental != null) _instVolume = instrumental;
    if (originalVocal != null) _origVocalVolume = originalVocal;
    if (khmerVocal != null) _khmerVocalVolume = khmerVocal;
    await _applyVolumes();
  }

  Future<void> play() async {
    if (!_hasInst) return;
    final pos = _instPlayer.position;
    await Future.wait([
      if (_hasOrigVocal) _origVocalPlayer.seek(pos),
      if (_hasKhmerVocal) _khmerVocalPlayer.seek(pos),
    ]);
    await Future.wait([
      _instPlayer.play(),
      if (_hasOrigVocal) _origVocalPlayer.play(),
      if (_hasKhmerVocal) _khmerVocalPlayer.play(),
    ]);
  }

  Future<void> pause() async {
    await Future.wait([
      if (_hasInst) _instPlayer.pause(),
      if (_hasOrigVocal) _origVocalPlayer.pause(),
      if (_hasKhmerVocal) _khmerVocalPlayer.pause(),
    ]);
  }

  Future<void> seek(Duration position) async {
    await Future.wait([
      if (_hasInst) _instPlayer.seek(position),
      if (_hasOrigVocal) _origVocalPlayer.seek(position),
      if (_hasKhmerVocal) _khmerVocalPlayer.seek(position),
    ]);
  }

  Future<void> stop() async {
    await Future.wait([
      _instPlayer.stop(),
      _origVocalPlayer.stop(),
      _khmerVocalPlayer.stop(),
    ]);
  }

  Future<void> dispose() async {
    await _instPlayer.dispose();
    await _origVocalPlayer.dispose();
    await _khmerVocalPlayer.dispose();
  }
}
