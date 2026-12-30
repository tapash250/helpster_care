import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:helpster_care/core/services/tenant_context_provider.dart';

import 'router/app_router.dart';
import 'theme/app_theme.dart';

/// Root widget of Helpster Care v2.0.0.
///
/// Wires GoRouter, Material 3 Light/Dark theme mode, and English/Bangla
/// localization from [appContextProvider]. Contains zero business logic.
class HelpsterCareApp extends ConsumerWidget {
  const HelpsterCareApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final appCtx = ref.watch(appContextProvider);

    return MaterialApp.router(
      title: 'Helpster Care',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: appCtx.themeMode,
      locale: appCtx.locale,
      supportedLocales: const <Locale>[Locale('en'), Locale('bn')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
    );
  }
}
