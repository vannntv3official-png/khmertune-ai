import 'package:flutter/material.dart';

import '../../../../domain/models/song_project.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';

class LyricsEditorSheet extends StatefulWidget {
  const LyricsEditorSheet({
    super.key,
    required this.lyrics,
    required this.locale,
    required this.onSave,
  });

  final List<LyricLine> lyrics;
  final AppLocaleController locale;
  final Future<bool> Function(List<LyricLine> updated) onSave;

  @override
  State<LyricsEditorSheet> createState() => _LyricsEditorSheetState();
}

class _LyricsEditorSheetState extends State<LyricsEditorSheet> {
  late final List<TextEditingController> _singableControllers;
  late final List<TextEditingController> _literalControllers;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _singableControllers = widget.lyrics
        .map((line) => TextEditingController(text: line.khmerSingable))
        .toList();
    _literalControllers = widget.lyrics
        .map((line) => TextEditingController(text: line.khmerLiteral))
        .toList();
  }

  @override
  void dispose() {
    for (final c in _singableControllers) {
      c.dispose();
    }
    for (final c in _literalControllers) {
      c.dispose();
    }
    super.dispose();
  }

  String _fmtSec(double s) {
    final total = s.round();
    final min = total ~/ 60;
    final sec = total % 60;
    return '$min:${sec.toString().padLeft(2, '0')}';
  }

  Future<void> _handleSave() async {
    setState(() => _saving = true);
    final updated = <LyricLine>[];
    for (var i = 0; i < widget.lyrics.length; i++) {
      updated.add(
        widget.lyrics[i].copyWith(
          khmerSingable: _singableControllers[i].text.trim(),
          khmerLiteral: _literalControllers[i].text.trim(),
        ),
      );
    }
    final ok = await widget.onSave(updated);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.locale.t;
    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 16, 12),
                child: Row(
                  children: [
                    const Icon(Icons.edit_note_rounded, color: AppColors.primaryAmber),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        t('edit_lyrics'),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: _saving ? null : _handleSave,
                      icon: _saving
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check_rounded, size: 18),
                      label: Text(t('save_lyrics')),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.border),
              Expanded(
                child: ListView.separated(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: widget.lyrics.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final line = widget.lyrics[index];
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.accentViolet.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${_fmtSec(line.startSec)} - ${_fmtSec(line.endSec)}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.accentViolet,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              if (line.syllableCount > 0)
                                Text(
                                  '~${line.syllableCount} ព្យាង្គ',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            line.originalText,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _singableControllers[index],
                            maxLines: 2,
                            decoration: InputDecoration(
                              labelText: t('singable_mode'),
                              isDense: true,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _literalControllers[index],
                            maxLines: 2,
                            decoration: InputDecoration(
                              labelText: t('literal_mode'),
                              isDense: true,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
