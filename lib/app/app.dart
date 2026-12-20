import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pill_reminder/core/l10n/app_strings.dart';
import 'package:pill_reminder/core/routing/app_routes.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';
import 'package:pill_reminder/features/medicine/index.dart';
import 'package:pill_reminder/features/settings/index.dart';
import 'package:pill_reminder/features/health/index.dart';
import 'package:pill_reminder/features/shell/index.dart';
import 'package:pill_reminder/features/water/index.dart';
import 'package:pill_reminder/features/splash/index.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.splash,
  errorBuilder: (_, __) => const _InvalidMedicineRoute(),
  routes: [
    GoRoute(
      path: AppRoutes.splash,
      name: AppRoutes.splashName,
      builder: (_, __) => const SplashScreen(),
    ),
    GoRoute(
      path: AppRoutes.home,
      name: AppRoutes.homeName,
      builder: (_, __) => const MainShell(),
    ),
    GoRoute(
      path: AppRoutes.settings,
      name: AppRoutes.settingsName,
      builder: (_, __) => const SettingsScreen(),
    ),
    GoRoute(
        path: AppRoutes.notificationSettings,
        builder: (_, __) => const NotificationSettingsScreen()),
    GoRoute(
      path: AppRoutes.waterSchedule,
      builder: (_, __) => const WaterScheduleScreen(),
    ),
    GoRoute(
        path: AppRoutes.waterSettings,
        builder: (_, __) => const WaterSettingsScreen()),
    GoRoute(
        path: AppRoutes.medicationSettings,
        builder: (_, __) => const MedicationSettingsScreen()),
    GoRoute(
        path: AppRoutes.healthSettings,
        builder: (_, __) => const HealthScreen()),
    GoRoute(
        path: AppRoutes.appDataSettings,
        builder: (_, __) => const AppDataSettingsScreen()),
    GoRoute(
      path: AppRoutes.addMedicine,
      name: AppRoutes.addMedicineName,
      builder: (_, __) => const AddMedicineScreen(),
    ),
    GoRoute(
      path: AppRoutes.editMedicine,
      name: AppRoutes.editMedicineName,
      builder: (_, state) {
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
          child: AppButton.primary(
            'Return to home',
            expand: false,
            onPressed: () => appRouter.go(AppRoutes.home),
          ),
        ),
      );
}
