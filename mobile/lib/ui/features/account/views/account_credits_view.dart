import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../home/view_models/studio_view_model.dart';

class AccountCreditsView extends StatefulWidget {
  const AccountCreditsView({
    super.key,
    required this.viewModel,
    required this.locale,
  });

  final StudioViewModel viewModel;
  final AppLocaleController locale;

  @override
  State<AccountCreditsView> createState() => _AccountCreditsViewState();
}

class _AccountCreditsViewState extends State<AccountCreditsView> {
  late final TextEditingController _serverUrlController;

  @override
  void initState() {
    super.initState();
    _serverUrlController = TextEditingController(text: widget.viewModel.serverUrl);
  }

  @override
  void dispose() {
    _serverUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final profile = vm.profile;
    final t = widget.locale.t;
    final isFirebaseReady = vm.repository.auth.isFirebaseConfigured;

    return RefreshIndicator(
      onRefresh: vm.refreshAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Profile & Credits Hero Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF231D46), Color(0xFF14182B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.accentViolet.withValues(alpha: 0.45)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.primaryAmber.withValues(alpha: 0.2),
                      child: const Icon(
                        Icons.person_rounded,
                        color: AppColors.primaryAmber,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile?.displayName ?? 'KhmerTune Creator',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            profile?.email ?? 'Demo Guest Session',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Chip(
                      label: Text(
                        isFirebaseReady ? 'Firebase Auth' : t('demo_mode_badge'),
                        style: const TextStyle(fontSize: 11),
                      ),
                      backgroundColor: AppColors.surfaceElevated,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Divider(color: AppColors.border),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t('credits_label'),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          '${profile?.credits ?? 0}',
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryAmber,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Server: ${vm.isConnected ? 'Online' : 'Offline'}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: vm.isConnected
                                ? AppColors.accentTeal
                                : AppColors.danger,
                          ),
                        ),
                        if (vm.serverHealth != null)
                          Text(
                            'Mode: ${vm.serverHealth!['mode']}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Top-up Credit Packages
          Text(
            t('topup_title'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          for (final pkg in vm.packages)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.surfaceElevated,
                  child: Icon(Icons.bolt_rounded, color: AppColors.primaryAmber),
                ),
                title: Text(
                  '+${pkg.credits} Credits',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '\$${pkg.priceUsd.toStringAsFixed(2)} • ABA KHQR / Google Play',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                trailing: ElevatedButton(
                  onPressed: vm.isSubmitting
                      ? null
                      : () async {
                          final msg = await vm.topupCredits(
                            packageId: pkg.id,
                            paymentMethod: 'demo_bonus',
                          );
                          if (msg != null && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(msg)),
                            );
                          }
                        },
                  child: const Text('Add'),
                ),
              ),
            ),

          const SizedBox(height: 16),

          // Server URL & Language Settings
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t('server_settings'),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.language_rounded, color: AppColors.accentTeal),
                      const SizedBox(width: 10),
                      const Expanded(child: Text('ភាសាកម្មវិធី / App Language')),
                      SegmentedButton<AppLanguage>(
                        segments: const [
                          ButtonSegment(value: AppLanguage.km, label: Text('ខ្មែរ')),
                          ButtonSegment(value: AppLanguage.en, label: Text('EN')),
                        ],
                        selected: {widget.locale.language},
                        onSelectionChanged: (s) => widget.locale.setLanguage(s.first),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _serverUrlController,
                    decoration: const InputDecoration(
                      labelText: 'FastAPI Backend URL',
                      hintText: 'https://khmertune-ai-backend.onrender.com',
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await vm.updateServerUrl(_serverUrlController.text);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                vm.isConnected
                                    ? 'Connected to ${vm.serverUrl}'
                                    : 'Could not reach ${vm.serverUrl}',
                              ),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.cloud_done_rounded),
                      label: const Text('Save & Test Connection'),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          // Credit Transaction History
          Text(
            t('tx_history'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (profile == null || profile.transactions.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'No credit transactions yet.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            for (final tx in profile.transactions.take(12))
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  dense: true,
                  leading: Icon(
                    tx.amount >= 0 ? Icons.add_circle_rounded : Icons.remove_circle_rounded,
                    color: tx.amount >= 0 ? AppColors.accentTeal : AppColors.primaryAmber,
                  ),
                  title: Text(tx.reason, style: const TextStyle(fontSize: 13)),
                  trailing: Text(
                    '${tx.amount >= 0 ? '+' : ''}${tx.amount}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: tx.amount >= 0 ? AppColors.accentTeal : AppColors.primaryAmber,
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
