import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../../domain/models/song_project.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../account/views/account_credits_view.dart';
import '../../player/view_models/song_detail_view_model.dart';
import '../../player/views/song_studio_view.dart';
import '../view_models/studio_view_model.dart';

class HomeShellView extends StatefulWidget {
  const HomeShellView({
    super.key,
    required this.viewModel,
    required this.locale,
  });

  final StudioViewModel viewModel;
  final AppLocaleController locale;

  @override
  State<HomeShellView> createState() => _HomeShellViewState();
}

class _HomeShellViewState extends State<HomeShellView> {
  int _selectedTab = 0;
  final _linkController = TextEditingController();
  final _titleController = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.viewModel.initialize();
  }

  @override
  void dispose() {
    _linkController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadAudio() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'm4a', 'wav', 'aac', 'ogg', 'flac'],
    );
    if (result == null || result.files.single.path == null) return;

    final file = File(result.files.single.path!);
    final song = await widget.viewModel.uploadAudio(
      audioFile: file,
      title: _titleController.text.trim().isEmpty ? null : _titleController.text.trim(),
    );
    if (song != null && mounted) {
      _titleController.clear();
      _openSongStudio(song);
    }
  }

  Future<void> _submitLink() async {
    final url = _linkController.text.trim();
    if (url.isEmpty) return;
    final song = await widget.viewModel.createFromLink(
      url: url,
      title: _titleController.text.trim().isEmpty ? null : _titleController.text.trim(),
    );
    if (song != null && mounted) {
      _linkController.clear();
      _titleController.clear();
      _openSongStudio(song);
    }
  }

  void _openSongStudio(SongProject song) {
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => SongStudioView(
              viewModel: SongDetailViewModel(
                repository: widget.viewModel.repository,
                initialSong: song,
              ),
              locale: widget.locale,
            ),
          ),
        )
        .then((_) => widget.viewModel.refreshAll());
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.viewModel, widget.locale]),
      builder: (context, _) {
        final vm = widget.viewModel;
        final t = widget.locale.t;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primaryAmber, AppColors.accentViolet],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.graphic_eq_rounded,
                    color: Colors.black,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Text(t('app_title')),
              ],
            ),
            actions: [
              // Credits pill
              InkWell(
                onTap: () => setState(() => _selectedTab = 2),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.primaryAmber.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.bolt_rounded,
                        size: 16,
                        color: AppColors.primaryAmber,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${vm.profile?.credits ?? 0}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryAmber,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              // Quick KM / EN language toggle
              TextButton(
                onPressed: widget.locale.toggle,
                child: Text(
                  widget.locale.isKhmer ? 'EN' : 'ខ្មែរ',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: IndexedStack(
            index: _selectedTab,
            children: [
              _buildStudioTab(vm, t),
              _buildLibraryTab(vm, t),
              AccountCreditsView(viewModel: vm, locale: widget.locale),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedTab,
            onDestinationSelected: (idx) => setState(() => _selectedTab = idx),
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.auto_awesome_outlined),
                selectedIcon: const Icon(Icons.auto_awesome_rounded, color: AppColors.primaryAmber),
                label: t('nav_studio'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.library_music_outlined),
                selectedIcon: const Icon(Icons.library_music_rounded, color: AppColors.primaryAmber),
                label: t('nav_library'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.account_balance_wallet_outlined),
                selectedIcon: const Icon(Icons.account_balance_wallet_rounded, color: AppColors.primaryAmber),
                label: t('nav_account'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStudioTab(StudioViewModel vm, String Function(String) t) {
    return RefreshIndicator(
      onRefresh: vm.refreshAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Hero Banner
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF251E4D), Color(0xFF13192D)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: AppColors.accentViolet.withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t('tagline'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _FeatureBadge(
                      icon: Icons.lyrics_rounded,
                      label: t('singable_mode'),
                    ),
                    _FeatureBadge(
                      icon: Icons.mic_rounded,
                      label: 'AI Cover ខ្មែរ',
                    ),
                    _FeatureBadge(
                      icon: Icons.video_call_rounded,
                      label: 'TikTok 9:16',
                    ),
                    InkWell(
                      onTap: () => setState(() => _selectedTab = 2),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: (vm.isGeminiLive
                                  ? AppColors.accentTeal
                                  : AppColors.primaryAmber)
                              .withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: (vm.isGeminiLive
                                    ? AppColors.accentTeal
                                    : AppColors.primaryAmber)
                                .withValues(alpha: 0.55),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              vm.isGeminiLive
                                  ? Icons.verified_rounded
                                  : Icons.key_rounded,
                              size: 13,
                              color: vm.isGeminiLive
                                  ? AppColors.accentTeal
                                  : AppColors.primaryAmber,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              vm.isGeminiLive
                                  ? t('live_ai_active')
                                  : t('add_key_prompt'),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: vm.isGeminiLive
                                    ? AppColors.accentTeal
                                    : AppColors.primaryAmber,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (vm.errorMessage != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.danger.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      vm.errorMessage!,
                      style: const TextStyle(color: AppColors.danger, fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Upload Audio File Card
          Card(
            child: InkWell(
              onTap: vm.isSubmitting ? null : _pickAndUploadAudio,
              borderRadius: BorderRadius.circular(18),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.primaryAmber.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.upload_file_rounded,
                        color: AppColors.primaryAmber,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t('upload_song'),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            t('upload_hint'),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Paste YouTube / TikTok Link Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.link_rounded, color: AppColors.accentTeal),
                      const SizedBox(width: 8),
                      Text(
                        t('paste_link'),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _linkController,
                    keyboardType: TextInputType.url,
                    decoration: InputDecoration(
                      hintText: t('link_placeholder'),
                      prefixIcon: const Icon(Icons.ondemand_video_rounded, size: 20),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _titleController,
                    decoration: InputDecoration(
                      hintText: t('song_title_opt'),
                      prefixIcon: const Icon(Icons.music_note_rounded, size: 20),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: vm.isSubmitting ? null : _submitLink,
                      icon: vm.isSubmitting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.auto_fix_high_rounded),
                      label: Text(t('convert_now')),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Recent Songs
          Row(
            children: [
              Text(
                t('recent_songs'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              Text(
                '${vm.songs.length}',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (vm.songs.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(
                      Icons.queue_music_rounded,
                      size: 42,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      t('empty_library'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            )
          else
            for (final song in vm.songs.take(5))
              _SongListCard(
                song: song,
                onTap: () => _openSongStudio(song),
                onDelete: () => vm.deleteSong(song.id),
              ),
        ],
      ),
    );
  }

  Widget _buildLibraryTab(StudioViewModel vm, String Function(String) t) {
    return RefreshIndicator(
      onRefresh: vm.refreshAll,
      child: vm.songs.isEmpty
          ? ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 80),
                const Icon(Icons.library_music_rounded, size: 56, color: AppColors.textMuted),
                const SizedBox(height: 12),
                Text(
                  t('empty_library'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: vm.songs.length,
              itemBuilder: (context, idx) {
                final song = vm.songs[idx];
                return _SongListCard(
                  song: song,
                  onTap: () => _openSongStudio(song),
                  onDelete: () => vm.deleteSong(song.id),
                );
              },
            ),
    );
  }
}

class _FeatureBadge extends StatelessWidget {
  const _FeatureBadge({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.primaryAmber),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(fontSize: 11.5)),
        ],
      ),
    );
  }
}

class _SongListCard extends StatelessWidget {
  const _SongListCard({
    required this.song,
    required this.onTap,
    required this.onDelete,
  });

  final SongProject song;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  Color _statusColor(SongStatus status) {
    switch (status) {
      case SongStatus.completed:
        return AppColors.accentTeal;
      case SongStatus.lyricsReady:
        return AppColors.primaryAmber;
      case SongStatus.failed:
        return AppColors.danger;
      default:
        return AppColors.accentViolet;
    }
  }

  @override
  Widget build(BuildContext context) {
    final badgeColor = _statusColor(song.status);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(12),
          ),
          child: song.status.isProcessing
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  song.status == SongStatus.completed
                      ? Icons.music_note_rounded
                      : Icons.lyrics_rounded,
                  color: badgeColor,
                ),
        ),
        title: Text(
          song.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${song.sourceLanguage} • ${song.statusMessage}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.textMuted),
          onPressed: onDelete,
        ),
      ),
    );
  }
}
