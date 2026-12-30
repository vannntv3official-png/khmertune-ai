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
  late final TextEditingController _geminiKeyController;
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscureKey = true;
  String? _keyTestMessage;
  bool? _keyTestValid;
  String? _authFeedback;

  @override
  void initState() {
    super.initState();
    _serverUrlController = TextEditingController(text: widget.viewModel.serverUrl);
    _geminiKeyController = TextEditingController(text: widget.viewModel.geminiApiKey);
  }

  @override
  void dispose() {
    _serverUrlController.dispose();
    _geminiKeyController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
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

          // Firebase Account Sign-In / Sign-Up Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.local_fire_department_rounded,
                        color: AppColors.primaryAmber,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          t('firebase_auth_title'),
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
                          color: (isFirebaseReady
                                  ? AppColors.accentTeal
                                  : AppColors.textMuted)
                              .withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          isFirebaseReady ? 'Connected' : 'Not Configured',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isFirebaseReady
                                ? AppColors.accentTeal
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (vm.isFirebaseSignedIn) ...[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.verified_user_rounded,
                        color: AppColors.accentTeal,
                      ),
                      title: Text(vm.firebaseUserEmail ?? 'Firebase User'),
                      subtitle: const Text(
                        'Signed in with Firebase Auth',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      trailing: OutlinedButton(
                        onPressed: vm.signOutFirebase,
                        child: Text(t('sign_out')),
                      ),
                    ),
                  ] else ...[
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        hintText: 'you@example.com',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Password',
                      ),
                    ),
                    if (_authFeedback != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _authFeedback!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.danger,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: vm.isSubmitting
                                ? null
                                : () async {
                                    final err = await vm.signInWithEmail(
                                      _emailController.text,
                                      _passwordController.text,
                                    );
                                    if (!mounted) return;
                                    setState(() => _authFeedback = err);
                                  },
                            child: Text(t('sign_in')),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: vm.isSubmitting
                                ? null
                                : () async {
                                    final err = await vm.registerWithEmail(
                                      _emailController.text,
                                      _passwordController.text,
                                    );
                                    if (!mounted) return;
                                    setState(() => _authFeedback = err);
                                  },
                            child: Text(t('register')),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          // In-App Gemini API Key Card (BYOK)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.key_rounded, color: AppColors.primaryAmber),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          t('gemini_key_title'),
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
                          color: (vm.isGeminiLive
                                  ? AppColors.accentTeal
                                  : AppColors.primaryAmber)
                              .withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          vm.isGeminiLive ? 'LIVE AI' : 'DEMO',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: vm.isGeminiLive
                                ? AppColors.accentTeal
                                : AppColors.primaryAmber,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t('gemini_key_desc'),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _geminiKeyController,
                    obscureText: _obscureKey,
                    maxLines: _obscureKey ? 1 : 3,
                    decoration: InputDecoration(
                      labelText: 'Gemini API Key',
                      hintText: 'AIzaSy... ឬ AQ.Ab8R...',
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureKey
                              ? Icons.visibility_rounded
                              : Icons.visibility_off_rounded,
                        ),
                        onPressed: () =>
                            setState(() => _obscureKey = !_obscureKey),
                      ),
                    ),
                  ),
                  if (_keyTestMessage != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: (_keyTestValid == true
                                ? AppColors.accentTeal
                                : AppColors.danger)
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: (_keyTestValid == true
                                  ? AppColors.accentTeal
                                  : AppColors.danger)
                              .withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        _keyTestMessage!,
                        style: TextStyle(
                          fontSize: 12,
                          color: _keyTestValid == true
                              ? AppColors.accentTeal
                              : AppColors.danger,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: vm.isSubmitting
                              ? null
                              : () async {
                                  final res = await vm.saveAndTestGeminiApiKey(
                                    _geminiKeyController.text,
                                  );
                                  if (!mounted) return;
                                  setState(() {
                                    _keyTestValid = res['valid'] == true;
                                    _keyTestMessage =
                                        (res['message'] ?? '').toString();
                                  });
                                },
                          icon: vm.isSubmitting
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.verified_rounded, size: 18),
                          label: Text(t('save_test_key')),
                        ),
                      ),
                      if (vm.hasGeminiApiKey) ...[
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: vm.isSubmitting
                              ? null
                              : () async {
                                  _geminiKeyController.clear();
                                  await vm.clearGeminiApiKey();
                                  if (!mounted) return;
                                  setState(() {
                                    _keyTestValid = null;
                                    _keyTestMessage = null;
                                  });
                                },
                          child: Text(t('clear_key')),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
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
