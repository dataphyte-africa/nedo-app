import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app/app.dart';
import 'core/storage/hive_service.dart';
import 'core/storage/shared_prefs_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SharedPrefsService.init();
  await Hive.initFlutter();
  HiveService.registerAdapters();
  await HiveService.openBoxes();
  runApp(const ProviderScope(child: ElectionContributorApp()));
}
