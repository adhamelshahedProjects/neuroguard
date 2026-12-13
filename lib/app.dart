import 'package:flutter/material.dart';

import 'core/constants/neuroguard_constants.dart';
import 'core/theme/clinical_theme.dart';
import 'state/neuroguard_controller.dart';
import 'ui/shell/adaptive_shell.dart';

/// Root NeuroGuard MaterialApp wired to high-contrast light/dark clinical themes.
class NeuroGuardApp extends StatelessWidget {
  const NeuroGuardApp({super.key, required this.controller});

  final NeuroGuardController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return MaterialApp(
          title: NeuroGuardConstants.appName,
          debugShowCheckedModeBanner: false,
          theme: ClinicalTheme.light(),
          darkTheme: ClinicalTheme.dark(),
          themeMode: controller.themeMode,
          home: AdaptiveShell(controller: controller),
        );
      },
    );
  }
}
