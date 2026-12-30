import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'data/repositories/khmertune_repository.dart';
import 'data/services/firebase_auth_service.dart';
import 'data/services/khmertune_api_service.dart';
import 'ui/core/l10n/app_strings.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/features/home/view_models/studio_view_model.dart';
import 'ui/features/home/views/home_shell_view.dart';

String _defaultBackendUrl() {
  if (kIsWeb) return 'http://localhost:8000';
  if (Platform.isAndroid) return 'http://10.0.2.2:8000';
  return 'http://localhost:8000';
}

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
