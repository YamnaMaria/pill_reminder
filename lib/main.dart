import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:pill_reminder/app.dart';
import 'package:pill_reminder/data/index.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppStore.instance.initialize();
  runApp(const ProviderScope(child: WellnestApp()));
}
