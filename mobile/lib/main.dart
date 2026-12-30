import 'package:flutter/material.dart';

import 'data/repositories/khmertune_repository.dart';
import 'data/services/firebase_auth_service.dart';
import 'data/services/khmertune_api_service.dart';
import 'ui/core/l10n/app_strings.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/features/home/view_models/studio_view_model.dart';
import 'ui/features/home/views/home_shell_view.dart';

const String _kDefaultBackendUrl = String.fromEnvironment(
  'BACKEND_URL',
  defaultValue: 'https://khmertune-ai-backend.onrender.com',
);

String _defaultBackendUrl() => _kDefaultBackendUrl;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(KhmerTuneApp());
}

class KhmerTuneApp extends StatelessWidget {
  KhmerTuneApp({
    super.key,
    StudioViewModel? viewModel,
    AppLocaleController? localeController,
  })  : _locale = localeController ?? AppLocaleController(),
        _viewModel = viewModel ??
            StudioViewModel(
              repository: KhmerTuneRepository(
                apiService: KhmerTuneApiService(baseUrl: _defaultBackendUrl()),
                authService: FirebaseAuthService(),
              ),
            );

  final AppLocaleController _locale;
  final StudioViewModel _viewModel;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KhmerTune AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.buildDarkStudioTheme(),
      home: HomeShellView(
        viewModel: _viewModel,
        locale: _locale,
      ),
    );
  }
}
