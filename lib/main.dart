import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pill_reminder/app/app.dart';
import 'package:pill_reminder/core/notifications/index.dart';
import 'package:pill_reminder/core/state/app_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppStore.instance.initialize();
  unawaited(NotificationService.instance.initialize());
  runApp(const ProviderScope(child: WellnestApp()));
}
