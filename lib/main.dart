import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pill_reminder/app/app.dart';

Future<void> main() async {
  // Bind plugins, but don't block the first Flutter frame on disk I/O.
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: WellnestApp()));
}
