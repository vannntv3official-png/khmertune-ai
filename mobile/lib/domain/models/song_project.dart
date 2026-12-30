enum SongStatus {
  queued,
  ingesting,
  separatingStems,
  translatingLyrics,
  lyricsReady,
  generatingCover,
  completed,
  failed;

  static SongStatus fromApi(String? value) {
    switch (value) {
      case 'queued':
        return SongStatus.queued;
      case 'ingesting':
        return SongStatus.ingesting;
      case 'separating_stems':
        return SongStatus.separatingStems;
      case 'translating_lyrics':
        return SongStatus.translatingLyrics;
      case 'lyrics_ready':
        return SongStatus.lyricsReady;
      case 'generating_cover':
        return SongStatus.generatingCover;
      case 'completed':
        return SongStatus.completed;
      case 'failed':
        return SongStatus.failed;
      default:
        return SongStatus.queued;
    }
  }

  bool get isProcessing =>
      this == SongStatus.queued ||
      this == SongStatus.ingesting ||
      this == SongStatus.separatingStems ||
      this == SongStatus.translatingLyrics ||
      this == SongStatus.generatingCover;
}

enum VoiceStyle {
  femaleKhmer('female_khmer'),
  maleKhmer('male_khmer'),
  cloneOriginal('clone_original');

  const VoiceStyle(this.apiValue);
  final String apiValue;

  static VoiceStyle fromApi(String? value) {
    for (final v in VoiceStyle.values) {
      if (v.apiValue == value) return v;
    }
    return VoiceStyle.femaleKhmer;
  }
}

class LyricLine {
  const LyricLine({
    required this.id,
    required this.startSec,
    required this.endSec,
    required this.originalText,
    required this.khmerLiteral,
    required this.khmerSingable,
    required this.syllableCount,
  });

  final String id;
  final double startSec;
  final double endSec;
  final String originalText;
  final String khmerLiteral;
  final String khmerSingable;
  final int syllableCount;

  factory LyricLine.fromJson(Map<String, dynamic> json) {
    return LyricLine(
      id: (json['id'] ?? '').toString(),
      startSec: (json['start_sec'] as num?)?.toDouble() ?? 0.0,
      endSec: (json['end_sec'] as num?)?.toDouble() ?? 0.0,
      originalText: (json['original_text'] ?? '').toString(),
      khmerLiteral: (json['khmer_literal'] ?? '').toString(),
      khmerSingable: (json['khmer_singable'] ?? '').toString(),
      syllableCount: (json['syllable_count'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'start_sec': startSec,
        'end_sec': endSec,
        'original_text': originalText,
        'khmer_literal': khmerLiteral,
        'khmer_singable': khmerSingable,
        'syllable_count': syllableCount,
      };

  LyricLine copyWith({
    String? khmerLiteral,
    String? khmerSingable,
    int? syllableCount,
  }) {
    return LyricLine(
      id: id,
      startSec: startSec,
      endSec: endSec,
      originalText: originalText,
      khmerLiteral: khmerLiteral ?? this.khmerLiteral,
      khmerSingable: khmerSingable ?? this.khmerSingable,
      syllableCount: syllableCount ?? this.syllableCount,
    );
  }
}

class SongTracks {
  const SongTracks({
    this.originalUrl,
    this.vocalsUrl,
    this.instrumentalUrl,
    this.khmerVocalUrl,
    this.khmerMixUrl,
    this.exportedMp3Url,
    this.exportedVideoUrl,
  });

  final String? originalUrl;
  final String? vocalsUrl;
  final String? instrumentalUrl;
  final String? khmerVocalUrl;
  final String? khmerMixUrl;
  final String? exportedMp3Url;
  final String? exportedVideoUrl;

  factory SongTracks.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const SongTracks();
    return SongTracks(
      originalUrl: json['original_url'] as String?,
      vocalsUrl: json['vocals_url'] as String?,
      instrumentalUrl: json['instrumental_url'] as String?,
      khmerVocalUrl: json['khmer_vocal_url'] as String?,
      khmerMixUrl: json['khmer_mix_url'] as String?,
      exportedMp3Url: json['exported_mp3_url'] as String?,
      exportedVideoUrl: json['exported_video_url'] as String?,
    );
  }
}

class SongProject {
  const SongProject({
    required this.id,
    required this.userId,
    required this.title,
    required this.artist,
    required this.sourceType,
    this.sourceUrl,
    required this.sourceLanguage,
    required this.durationSec,
    required this.status,
    required this.progress,
    required this.statusMessage,
    this.errorMessage,
    required this.voiceStyle,
    required this.lyrics,
    required this.tracks,
    required this.creditsSpent,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String title;
  final String artist;
  final String sourceType;
  final String? sourceUrl;
  final String sourceLanguage;
  final double durationSec;
  final SongStatus status;
  final int progress;
  final String statusMessage;
  final String? errorMessage;
  final VoiceStyle voiceStyle;
  final List<LyricLine> lyrics;
  final SongTracks tracks;
  final int creditsSpent;
  final DateTime createdAt;

  factory SongProject.fromJson(Map<String, dynamic> json) {
    final rawLyrics = (json['lyrics'] as List<dynamic>?) ?? const [];
    return SongProject(
      id: (json['id'] ?? '').toString(),
      userId: (json['user_id'] ?? '').toString(),
      title: (json['title'] ?? 'Untitled Song').toString(),
      artist: (json['artist'] ?? 'Unknown Artist').toString(),
      sourceType: (json['source_type'] ?? 'upload').toString(),
      sourceUrl: json['source_url'] as String?,
      sourceLanguage: (json['source_language'] ?? 'Auto').toString(),
      durationSec: (json['duration_sec'] as num?)?.toDouble() ?? 0.0,
      status: SongStatus.fromApi(json['status'] as String?),
      progress: (json['progress'] as num?)?.toInt() ?? 0,
      statusMessage: (json['status_message'] ?? '').toString(),
      errorMessage: json['error_message'] as String?,
      voiceStyle: VoiceStyle.fromApi(json['voice_style'] as String?),
      lyrics: rawLyrics
          .whereType<Map<String, dynamic>>()
          .map(LyricLine.fromJson)
          .toList(),
      tracks: SongTracks.fromJson(json['tracks'] as Map<String, dynamic>?),
      creditsSpent: (json['credits_spent'] as num?)?.toInt() ?? 0,
      createdAt:
          DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}
