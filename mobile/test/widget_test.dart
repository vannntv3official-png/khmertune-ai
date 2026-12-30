import 'package:flutter_test/flutter_test.dart';
import 'package:khmertune_ai/domain/models/song_project.dart';
import 'package:khmertune_ai/ui/core/l10n/app_strings.dart';

void main() {
  test('SongProject parses synced Khmer lyrics and tracks from API JSON', () {
    final json = <String, dynamic>{
      'id': 'song_001',
      'user_id': 'demo_user',
      'title': 'Midnight Star',
      'artist': 'Demo Artist',
      'source_type': 'upload',
      'source_language': 'English',
      'duration_sec': 180.5,
      'status': 'completed',
      'progress': 100,
      'status_message': 'បង្កើត AI Khmer Cover រួចរាល់!',
      'voice_style': 'female_khmer',
      'credits_spent': 20,
      'created_at': '2026-12-30T09:00:00Z',
      'lyrics': [
        {
          'id': 'line_1',
          'start_sec': 1.5,
          'end_sec': 5.2,
          'original_text': 'Under the starlit midnight sky',
          'khmer_literal': 'នៅក្រោមមេឃរាត្រីពេញដោយផ្កាយ',
          'khmer_singable': 'ក្រោមមេឃផ្កាយរះរាត្រីស្ងាត់',
          'syllable_count': 8,
        }
      ],
      'tracks': {
        'instrumental_url': '/media/songs/song_001/instrumental.wav',
        'khmer_vocal_url': '/media/songs/song_001/khmer_vocals.wav',
      },
    };

    final project = SongProject.fromJson(json);
    expect(project.id, 'song_001');
    expect(project.status, SongStatus.completed);
    expect(project.voiceStyle, VoiceStyle.femaleKhmer);
    expect(project.lyrics.length, 1);
    expect(project.lyrics.first.khmerSingable, 'ក្រោមមេឃផ្កាយរះរាត្រីស្ងាត់');
    expect(project.tracks.instrumentalUrl, contains('instrumental.wav'));
  });

  test('AppLocaleController switches between Khmer and English', () {
    final locale = AppLocaleController();
    expect(locale.isKhmer, isTrue);
    expect(locale.t('nav_studio'), 'ស្ទូឌីយោ');

    locale.toggle();
    expect(locale.isKhmer, isFalse);
    expect(locale.t('nav_studio'), 'Studio');
  });
}
