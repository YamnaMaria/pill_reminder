import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:pill_reminder/core/theme.dart';
import 'package:pill_reminder/core/routing/app_routes.dart';
import 'package:pill_reminder/core/l10n/app_strings.dart';
import 'package:pill_reminder/features/medicine/index.dart';
import 'package:pill_reminder/features/shell/index.dart';
import 'package:pill_reminder/features/settings/index.dart';
import 'package:pill_reminder/features/splash/index.dart';

import 'package:pill_reminder/core/widgets/app_text.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.splash,
  errorBuilder: (context, state) => const _InvalidMedicineRoute(),
  routes: [
    GoRoute(
      path: AppRoutes.splash,
      name: AppRoutes.splashName,
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: AppRoutes.home,
      name: AppRoutes.homeName,
      builder: (context, state) => const MainShell(),
    ),
    GoRoute(
      path: AppRoutes.settings,
      name: AppRoutes.settingsName,
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: AppRoutes.addMedicine,
      name: AppRoutes.addMedicineName,
      builder: (context, state) => const AddMedicineScreen(),
    ),
    GoRoute(
      path: AppRoutes.editMedicine,
      name: AppRoutes.editMedicineName,
      builder: (context, state) {
        final medicine = state.extra;
        if (medicine is! MedicineEntry) {
          return const _InvalidMedicineRoute();
        }
        return AddMedicineScreen(existingMedicine: medicine);
      },
    ),
  ],
);

class WellnestApp extends StatelessWidget {
  const WellnestApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: '${AppStrings.appName}: ${AppStrings.appSubtitle}',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: appRouter,
      );
}

class _InvalidMedicineRoute extends StatelessWidget {
  const _InvalidMedicineRoute();

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: () => appRouter.go(AppRoutes.home),
            child: const AppText('Return to home'),
          ),
        ),
      );
}
