import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'infrastructure/datasource/notification_schedule_datasource.dart';
import 'infrastructure/di/infrastructure_providers.dart';
import 'presentation/app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await initializeDateFormatting('ja');
  final prefs = await SharedPreferences.getInstance();

  // 通知の予約はここではしない。今日の記録（起動時の自動判定）が出揃ってから
  // MainScreen が予約し直す（記録済みの日に鳴らさないため）。
  await NotificationScheduleDatasource().initialize();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const App(),
    ),
  );
}
