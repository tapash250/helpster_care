import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalCupertinoLocalizations, GlobalMaterialLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/core/services/auth_service.dart';
import 'package:helpster_care/core/services/tenant_context_provider.dart';
import 'package:helpster_care/l10n/app_localizations.dart';

import 'router/app_router.dart';
import 'theme/app_theme.dart';

/// Root widget of Helpster Care v2.0.0.
///
/// Wires GoRouter, Material 3 Light/Dark theme mode, English/Bangla
/// [AppLocalizations] delegates, and reactive Supabase auth session hydration
/// into [appContextProvider].
class HelpsterCareApp extends ConsumerStatefulWidget {
  const HelpsterCareApp({super.key});

  @override
  ConsumerState<HelpsterCareApp> createState() => _HelpsterCareAppState();
}

class _HelpsterCareAppState extends ConsumerState<HelpsterCareApp> {
  String? _hydratedUserId;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() async {
      if (!mounted) return;
      await ref.read(appContextProvider.notifier).hydratePreferences();
      await _hydrateCurrentSession();
    });
  }

  Future<void> _hydrateCurrentSession() async {
    if (!mounted) return;
    final authService = ref.read(authServiceProvider);
    final user = authService.currentUser;
    if (user != null && authService.currentSession != null) {
      if (_hydratedUserId == user.id) return;
      _hydratedUserId = user.id;
      final roleCode = await authService.fetchUserRoleCode();
      if (!mounted) return;
      ref
          .read(appContextProvider.notifier)
          .syncFromAuthenticatedUser(user, roleCode: roleCode);
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final appCtx = ref.watch(appContextProvider);

    ref.listen<AsyncValue<AuthState>>(authStateProvider, (prev, next) {
      final value = next.asData?.value;
      if (value == null) return;
      final authService = ref.read(authServiceProvider);
      final user = authService.currentUser;
      if (user != null && authService.currentSession != null) {
        if (_hydratedUserId != user.id) {
          _hydrateCurrentSession();
        }
      } else if (_hydratedUserId != null) {
        _hydratedUserId = null;
        ref.read(appContextProvider.notifier).resetOnSignOut();
      }
    });

    return MaterialApp.router(
      title: 'Helpster Care',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: appCtx.themeMode,
      locale: appCtx.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      builder: (context, child) {
        final media = MediaQuery.of(context);
        final effectiveDisableAnimations =
            media.disableAnimations || appCtx.reducedMotion;
        final effectiveScaler = appCtx.textScaleFactor != null
            ? TextScaler.linear(appCtx.textScaleFactor!)
            : media.textScaler;

        return MediaQuery(
          data: media.copyWith(
            disableAnimations: effectiveDisableAnimations,
            textScaler: effectiveScaler,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      routerConfig: router,
    );
  }
}
