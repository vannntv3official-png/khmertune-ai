import 'package:flutter/foundation.dart';

enum AppLanguage { km, en }

class AppLocaleController extends ChangeNotifier {
  AppLanguage _language = AppLanguage.km;
  AppLanguage get language => _language;
  bool get isKhmer => _language == AppLanguage.km;

  void setLanguage(AppLanguage lang) {
    if (_language == lang) return;
    _language = lang;
    notifyListeners();
  }

  void toggle() {
    _language = _language == AppLanguage.km ? AppLanguage.en : AppLanguage.km;
    notifyListeners();
  }

  String t(String key) => AppStrings.get(key, _language);
}

class AppStrings {
  static const Map<String, Map<AppLanguage, String>> _values = {
    'app_title': {
      AppLanguage.km: 'KhmerTune AI',
      AppLanguage.en: 'KhmerTune AI',
    },
    'tagline': {
      AppLanguage.km: 'បំលែងចម្រៀងអន្តរជាតិទៅជាភាសាខ្មែរដោយ AI',
      AppLanguage.en: 'Convert any song into Khmer lyrics & AI vocal covers',
    },
    'nav_studio': {
      AppLanguage.km: 'ស្ទូឌីយោ',
      AppLanguage.en: 'Studio',
    },
    'nav_library': {
      AppLanguage.km: 'បទរបស់ខ្ញុំ',
      AppLanguage.en: 'Library',
    },
    'nav_account': {
      AppLanguage.km: 'គណនី & Credit',
      AppLanguage.en: 'Account',
    },
    'upload_song': {
      AppLanguage.km: 'បញ្ចូលឯកសារសំឡេង',
      AppLanguage.en: 'Upload Audio File',
    },
    'upload_hint': {
      AppLanguage.km: 'ជ្រើសរើស MP3, M4A ឬ WAV ពីទូរស័ព្ទ (៥ Credits)',
      AppLanguage.en: 'Pick MP3, M4A, or WAV from your device (5 Credits)',
    },
    'paste_link': {
      AppLanguage.km: 'បិទភ្ជាប់ Link YouTube / TikTok',
      AppLanguage.en: 'Paste YouTube / TikTok Link',
    },
    'link_placeholder': {
      AppLanguage.km: 'https://www.youtube.com/watch?v=...',
      AppLanguage.en: 'https://www.youtube.com/watch?v=...',
    },
    'song_title_opt': {
      AppLanguage.km: 'ចំណងជើងបទ (ស្រេចចិត្ត)',
      AppLanguage.en: 'Song title (optional)',
    },
    'convert_now': {
      AppLanguage.km: 'ចាប់ផ្តើមបំលែងជាភាសាខ្មែរ',
      AppLanguage.en: 'Convert to Khmer',
    },
    'recent_songs': {
      AppLanguage.km: 'បទចម្រៀងថ្មីៗ',
      AppLanguage.en: 'Recent Projects',
    },
    'empty_library': {
      AppLanguage.km: 'មិនទាន់មានបទចម្រៀងទេ — សាកល្បងបញ្ចូលបទដំបូងរបស់អ្នក!',
      AppLanguage.en: 'No songs yet — upload or paste a link to get started!',
    },
    'credits_label': {
      AppLanguage.km: 'Credits',
      AppLanguage.en: 'Credits',
    },
    'singable_mode': {
      AppLanguage.km: 'កំណាព្យត្រូវចង្វាក់',
      AppLanguage.en: 'Singable Khmer',
    },
    'literal_mode': {
      AppLanguage.km: 'បកប្រែន័យដើម',
      AppLanguage.en: 'Literal Meaning',
    },
    'edit_lyrics': {
      AppLanguage.km: 'កែទំនុកច្រៀង',
      AppLanguage.en: 'Edit Lyrics',
    },
    'generate_cover': {
      AppLanguage.km: 'បង្កើត AI Cover ខ្មែរ',
      AppLanguage.en: 'Generate AI Khmer Cover',
    },
    'regenerate_cover': {
      AppLanguage.km: 'បង្កើត AI Cover ម្តងទៀត',
      AppLanguage.en: 'Regenerate AI Cover',
    },
    'mixer_title': {
      AppLanguage.km: 'ឧបករណ៍លាយសំឡេង & Karaoke',
      AppLanguage.en: 'Audio Mixer & Karaoke',
    },
    'inst_track': {
      AppLanguage.km: 'ភ្លេងដើម (Instrumental)',
      AppLanguage.en: 'Instrumental',
    },
    'orig_vocal': {
      AppLanguage.km: 'សំឡេងច្រៀងដើម',
      AppLanguage.en: 'Original Vocals',
    },
    'khmer_vocal': {
      AppLanguage.km: 'សំឡេងច្រៀង AI ខ្មែរ',
      AppLanguage.en: 'Khmer AI Vocals',
    },
    'karaoke_preset': {
      AppLanguage.km: 'បើក Karaoke (បិទសំឡេងច្រៀង)',
      AppLanguage.en: 'Karaoke Mode (Mute Vocals)',
    },
    'ai_cover_preset': {
      AppLanguage.km: 'ស្តាប់ AI Cover ខ្មែរ',
      AppLanguage.en: 'Khmer AI Cover',
    },
    'voice_female': {
      AppLanguage.km: 'សំឡេងស្រីខ្មែរ',
      AppLanguage.en: 'Khmer Female',
    },
    'voice_male': {
      AppLanguage.km: 'សំឡេងប្រុសខ្មែរ',
      AppLanguage.en: 'Khmer Male',
    },
    'voice_clone': {
      AppLanguage.km: 'សំឡេងដើម (Clone)',
      AppLanguage.en: 'Original Voice Clone',
    },
    'export_title': {
      AppLanguage.km: 'ទាញយក និងចែករំលែក',
      AppLanguage.en: 'Export & Share',
    },
    'export_mp3': {
      AppLanguage.km: 'Export ឯកសារសំឡេង MP3',
      AppLanguage.en: 'Export Custom MP3 Mix',
    },
    'export_video': {
      AppLanguage.km: 'Export វីដេអូទំនុកច្រៀង 9:16 (TikTok / Reels)',
      AppLanguage.en: 'Export 9:16 Lyric Video (TikTok / Reels)',
    },
    'save_lyrics': {
      AppLanguage.km: 'រក្សាទុកទំនុកច្រៀង',
      AppLanguage.en: 'Save Lyrics',
    },
    'server_settings': {
      AppLanguage.km: 'ការកំណត់ Server & ភាសា',
      AppLanguage.en: 'Server & Language Settings',
    },
    'topup_title': {
      AppLanguage.km: 'បញ្ចូល Credits បន្ថែម',
      AppLanguage.en: 'Top Up Credits',
    },
    'tx_history': {
      AppLanguage.km: 'ប្រវត្តិការប្រើប្រាស់ Credit',
      AppLanguage.en: 'Credit History',
    },
    'demo_mode_badge': {
      AppLanguage.km: 'Demo Mode',
      AppLanguage.en: 'Demo Mode',
    },
    'gemini_key_title': {
      AppLanguage.km: 'កំណត់ Gemini API Key (Live AI)',
      AppLanguage.en: 'Gemini API Key (Live AI)',
    },
    'gemini_key_desc': {
      AppLanguage.km:
          'បញ្ចូល Key ពី Google AI Studio (AIza...) ឬ Vertex Express (AQ...) — រក្សាទុកតែលើទូរស័ព្ទអ្នកប៉ុណ្ណោះ។ អាចដាក់ច្រើន Key កាត់ដោយក្បៀស (,)។',
      AppLanguage.en:
          'Enter a Google AI Studio (AIza...) or Vertex Express (AQ...) key — saved locally on your device only. Separate multiple keys with commas.',
    },
    'save_test_key': {
      AppLanguage.km: 'រក្សាទុក និងតេស្ត Key',
      AppLanguage.en: 'Save & Test Key',
    },
    'clear_key': {
      AppLanguage.km: 'លុប Key',
      AppLanguage.en: 'Clear',
    },
    'live_ai_active': {
      AppLanguage.km: 'Live Gemini AI កំពុងដំណើរការ',
      AppLanguage.en: 'Live Gemini AI Active',
    },
    'add_key_prompt': {
      AppLanguage.km: 'Demo Mode • ចុចដាក់ Gemini Key',
      AppLanguage.en: 'Demo Mode • Add Gemini Key',
    },
    'firebase_auth_title': {
      AppLanguage.km: 'គណនី Firebase (Sign In / Sign Up)',
      AppLanguage.en: 'Firebase Account',
    },
    'sign_in': {
      AppLanguage.km: 'ចូលគណនី',
      AppLanguage.en: 'Sign In',
    },
    'register': {
      AppLanguage.km: 'បង្កើតគណនីថ្មី',
      AppLanguage.en: 'Create Account',
    },
    'sign_out': {
      AppLanguage.km: 'ចាកចេញ',
      AppLanguage.en: 'Sign Out',
    },
  };

  static String get(String key, AppLanguage lang) {
    return _values[key]?[lang] ?? key;
  }
}
