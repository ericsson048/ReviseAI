import 'package:flutter/material.dart';

import 'package:reviseai_live/app/app_routes.dart';
import 'package:reviseai_live/core/revise_ai_design.dart';
import 'package:reviseai_live/l10n/app_localizations.dart';

class ReviseAiLiveApp extends StatelessWidget {
  const ReviseAiLiveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
          secondary: AppColors.secondary,
          surface: AppColors.surface,
        ),
        textSelectionTheme: const TextSelectionThemeData(
          selectionColor: AppColors.secondaryContainer,
        ),
      ),
      routes: AppRoutes.routes,
      initialRoute: AppRoutes.splash,
    );
  }
}
