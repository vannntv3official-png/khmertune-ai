import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../domain/models/song_project.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../view_models/song_detail_view_model.dart';
import 'lyrics_editor_sheet.dart';

class SongStudioView extends StatefulWidget {
  const SongStudioView({
    super.key,
    required this.viewModel,
    required this.locale,
  });

  final SongDetailViewModel viewModel;
  final AppLocaleController locale;

  @override
  State<SongStudioView> createState() => _SongStudioViewState();
}

class _SongStudioViewState extends State<SongStudioView> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.initialize();
  }

  @override
  void dispose() {
    widget.viewModel.dispose();
    super.dispose();
  }

  String _fmtDuration(Duration d) {
    final total = d.inSeconds;
    final m = total ~/ 60;
    final s = total % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  Future<void> _openLyricsEditor() async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => LyricsEditorSheet(
        lyrics: widget.viewModel.song.lyrics,
        locale: widget.locale,
        onSave: widget.viewModel.saveEditedLyrics,
      ),
    );
  }

  Future<void> _openExportUrl(String url, String label) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label: $url'),
        action: SnackBarAction(
          label: 'Open',
          onPressed: () {
            launchUrl(uri, mode: LaunchMode.externalApplication);
          },
        ),
      ),
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.viewModel, widget.locale]),
      builder: (context, _) {
        final vm = widget.viewModel;
        final song = vm.song;
        final t = widget.locale.t;
        final activeIndex = vm.activeLyricIndex;

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  song.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                Text(
                  '${song.artist} • ${song.sourceLanguage}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: t('edit_lyrics'),
                onPressed: song.lyrics.isEmpty ? null : _openLyricsEditor,
                icon: const Icon(Icons.edit_note_rounded, color: AppColors.primaryAmber),
              ),
              IconButton(
                onPressed: vm.refreshSong,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                if (song.status.isProcessing)
                  _ProcessingBanner(song: song),
                if (vm.errorMessage != null)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.danger.withValues(alpha: 0.45)),
                    ),
                    child: Text(
                      vm.errorMessage!,
                      style: const TextStyle(color: AppColors.danger, fontSize: 13),
                    ),
                  ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    children: [
                      // Mode toggle bar
                      Row(
                        children: [
                          Expanded(
                            child: SegmentedButton<bool>(
                              segments: [
                                ButtonSegment(
                                  value: true,
                                  label: Text(t('singable_mode'), style: const TextStyle(fontSize: 12)),
                                  icon: const Icon(Icons.music_note_rounded, size: 16),
                                ),
                                ButtonSegment(
                                  value: false,
                                  label: Text(t('literal_mode'), style: const TextStyle(fontSize: 12)),
                                  icon: const Icon(Icons.translate_rounded, size: 16),
                                ),
                              ],
                              selected: {vm.showSingable},
                              onSelectionChanged: (set) => vm.toggleLyricMode(set.first),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Synced Dual-Language Karaoke Lyrics Panel
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF171C33), Color(0xFF101322)],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: song.lyrics.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.symmetric(vertical: 32),
                                child: Center(
                                  child: Text(
                                    song.statusMessage,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: AppColors.textSecondary),
                                  ),
                                ),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.lyrics_rounded,
                                        size: 18,
                                        color: AppColors.primaryAmber,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        vm.showSingable
                                            ? t('singable_mode')
                                            : t('literal_mode'),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primaryAmber,
                                        ),
                                      ),
                                      const Spacer(),
                                      TextButton.icon(
                                        onPressed: _openLyricsEditor,
                                        icon: const Icon(Icons.edit_rounded, size: 15),
                                        label: Text(
                                          t('edit_lyrics'),
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  for (var i = 0; i < song.lyrics.length; i++)
                                    _LyricTile(
                                      line: song.lyrics[i],
                                      isActive: i == activeIndex,
                                      showSingable: vm.showSingable,
                                      showOriginal: vm.showOriginalLyrics,
                                      onTap: () => vm.seekTo(
                                        Duration(
                                          milliseconds:
                                              (song.lyrics[i].startSec * 1000).round(),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                      ),
                      const SizedBox(height: 16),

                      // AI Khmer Vocal Cover Generator Card
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.auto_awesome_rounded,
                                    color: AppColors.accentViolet,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      vm.hasKhmerCover
                                          ? t('regenerate_cover')
                                          : t('generate_cover'),
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryAmber.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Text(
                                      '15 Credits',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primaryAmber,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _VoiceChip(
                                    label: t('voice_female'),
                                    selected: vm.selectedVoice == VoiceStyle.femaleKhmer,
                                    onSelected: () =>
                                        vm.setVoiceStyle(VoiceStyle.femaleKhmer),
                                  ),
                                  _VoiceChip(
                                    label: t('voice_male'),
                                    selected: vm.selectedVoice == VoiceStyle.maleKhmer,
                                    onSelected: () =>
                                        vm.setVoiceStyle(VoiceStyle.maleKhmer),
                                  ),
                                  _VoiceChip(
                                    label: t('voice_clone'),
                                    selected: vm.selectedVoice == VoiceStyle.cloneOriginal,
                                    onSelected: () =>
                                        vm.setVoiceStyle(VoiceStyle.cloneOriginal),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: (vm.isBusy || song.status.isProcessing)
                                      ? null
                                      : () async {
                                          await vm.generateAiCover();
                                        },
                                  icon: vm.isBusy
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        )
                                      : const Icon(Icons.mic_external_on_rounded),
                                  label: Text(
                                    vm.hasKhmerCover
                                        ? t('regenerate_cover')
                                        : t('generate_cover'),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Audio Mixer & Karaoke Controls
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.tune_rounded, color: AppColors.accentTeal),
                                  const SizedBox(width: 8),
                                  Text(
                                    t('mixer_title'),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  ActionChip(
                                    avatar: const Icon(Icons.mic_off_rounded, size: 16),
                                    label: Text(t('karaoke_preset'), style: const TextStyle(fontSize: 12)),
                                    onPressed: vm.applyKaraokePreset,
                                  ),
                                  if (vm.hasKhmerCover)
                                    ActionChip(
                                      avatar: const Icon(Icons.graphic_eq_rounded, size: 16),
                                      label: Text(t('ai_cover_preset'), style: const TextStyle(fontSize: 12)),
                                      onPressed: vm.applyKhmerCoverPreset,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              _MixerSlider(
                                label: t('inst_track'),
                                value: vm.instVolume,
                                activeColor: AppColors.accentTeal,
                                onChanged: vm.setInstVolume,
                              ),
                              _MixerSlider(
                                label: t('orig_vocal'),
                                value: vm.origVocalVolume,
                                activeColor: AppColors.textSecondary,
                                onChanged: vm.setOrigVocalVolume,
                              ),
                              _MixerSlider(
                                label: t('khmer_vocal'),
                                value: vm.khmerVocalVolume,
                                activeColor: AppColors.primaryAmber,
                                enabled: vm.hasKhmerCover,
                                onChanged: vm.setKhmerVocalVolume,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Export & Share (MP3 + 9:16 TikTok/Reels Lyric Video)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.ios_share_rounded, color: AppColors.primaryAmber),
                                  const SizedBox(width: 8),
                                  Text(
                                    t('export_title'),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: vm.isBusy
                                          ? null
                                          : () async {
                                              final url = await vm.exportCustomMp3();
                                              if (url != null && url.isNotEmpty) {
                                                await _openExportUrl(url, 'MP3');
                                              }
                                            },
                                      icon: const Icon(Icons.audiotrack_rounded, size: 18),
                                      label: Text(
                                        t('export_mp3'),
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton.tonalIcon(
                                  onPressed: vm.isBusy
                                      ? null
                                      : () async {
                                          final url = await vm.exportLyricVideo();
                                          if (url != null && url.isNotEmpty) {
                                            await _openExportUrl(url, '9:16 Video');
                                          }
                                        },
                                  icon: const Icon(Icons.video_file_rounded),
                                  label: Text(
                                    '${t('export_video')} (5 Credits)',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Sticky Bottom Audio Player Bar
                _StickyPlayerBar(
                  isPlaying: vm.isPlaying,
                  isLoading: vm.isAudioLoading,
                  position: vm.position,
                  duration: vm.duration,
                  fmtDuration: _fmtDuration,
                  onTogglePlay: vm.togglePlayPause,
                  onSeek: vm.seekTo,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ProcessingBanner extends StatelessWidget {
  const _ProcessingBanner({required this.song});
  final SongProject song;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.accentViolet.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.accentViolet.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  song.statusMessage,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
              Text(
                '${song.progress}%',
                style: const TextStyle(
                  color: AppColors.primaryAmber,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: (song.progress.clamp(0, 100)) / 100.0,
            borderRadius: BorderRadius.circular(6),
            color: AppColors.primaryAmber,
            backgroundColor: AppColors.surfaceElevated,
          ),
        ],
      ),
    );
  }
}

class _LyricTile extends StatelessWidget {
  const _LyricTile({
    required this.line,
    required this.isActive,
    required this.showSingable,
    required this.showOriginal,
    required this.onTap,
  });

  final LyricLine line;
  final bool isActive;
  final bool showSingable;
  final bool showOriginal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final khmer = showSingable ? line.khmerSingable : line.khmerLiteral;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.primaryAmber.withValues(alpha: 0.16)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isActive
                ? AppColors.primaryAmber.withValues(alpha: 0.7)
                : AppColors.border.withValues(alpha: 0.45),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              khmer,
              style: TextStyle(
                fontSize: isActive ? 17 : 15,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                color: isActive ? AppColors.primaryAmber : AppColors.textPrimary,
                height: 1.5,
              ),
            ),
            if (showOriginal && line.originalText.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                line.originalText,
                style: TextStyle(
                  fontSize: 12.5,
                  color: isActive
                      ? AppColors.textPrimary.withValues(alpha: 0.85)
                      : AppColors.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _VoiceChip extends StatelessWidget {
  const _VoiceChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: selected,
      selectedColor: AppColors.accentViolet.withValues(alpha: 0.35),
      onSelected: (_) => onSelected(),
    );
  }
}

class _MixerSlider extends StatelessWidget {
  const _MixerSlider({
    required this.label,
    required this.value,
    required this.activeColor,
    required this.onChanged,
    this.enabled = true,
  });

  final String label;
  final double value;
  final Color activeColor;
  final ValueChanged<double> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: enabled ? AppColors.textPrimary : AppColors.textMuted,
              ),
            ),
            const Spacer(),
            Text(
              '${(value * 100).round()}%',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: enabled ? activeColor : AppColors.textMuted,
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(0.0, 1.0),
          activeColor: activeColor,
          onChanged: enabled ? onChanged : null,
        ),
      ],
    );
  }
}

class _StickyPlayerBar extends StatelessWidget {
  const _StickyPlayerBar({
    required this.isPlaying,
    required this.isLoading,
    required this.position,
    required this.duration,
    required this.fmtDuration,
    required this.onTogglePlay,
    required this.onSeek,
  });

  final bool isPlaying;
  final bool isLoading;
  final Duration position;
  final Duration duration;
  final String Function(Duration) fmtDuration;
  final VoidCallback onTogglePlay;
  final ValueChanged<Duration> onSeek;

  @override
  Widget build(BuildContext context) {
    final maxMs = duration.inMilliseconds > 0 ? duration.inMilliseconds.toDouble() : 1.0;
    final posMs = position.inMilliseconds.clamp(0, maxMs.toInt()).toDouble();

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          FilledButton(
            onPressed: isLoading ? null : onTogglePlay,
            style: FilledButton.styleFrom(
              shape: const CircleBorder(),
              padding: const EdgeInsets.all(14),
              backgroundColor: AppColors.primaryAmber,
              foregroundColor: const Color(0xFF14110B),
            ),
            child: isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 26,
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 4,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                  ),
                  child: Slider(
                    value: posMs,
                    max: maxMs,
                    activeColor: AppColors.primaryAmber,
                    onChanged: (v) => onSeek(Duration(milliseconds: v.round())),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        fmtDuration(position),
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                      Text(
                        fmtDuration(duration),
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
