import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/infrastructure/analytics/analytics_service.dart';
import 'package:mobile/infrastructure/di/infrastructure_providers.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/presentation/pages/settings/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAnalytics implements FirebaseAnalytics {
  final names = <String>[];
  final params = <Map<String, Object>?>[];

  @override
  Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
    AnalyticsCallOptions? callOptions,
  }) async {
    names.add(name);
    params.add(parameters);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeAnalytics fake;

  Future<void> pumpSettings(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    fake = _FakeAnalytics();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          analyticsServiceProvider.overrideWithValue(AnalyticsService(fake)),
        ],
        child: MaterialApp(
          locale: const Locale('ja'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('ペルソナを選ぶと persona_selected を送る', (tester) async {
    await pumpSettings(tester);
    await tester.tap(find.text('💪 厳しい'));
    await tester.pump();
    expect(fake.names, ['persona_selected']);
    expect(fake.params.single, {'persona': 'strict'});
  });

  testWidgets('週の始まりを選ぶと week_start_selected を送る', (tester) async {
    await pumpSettings(tester);
    await tester.scrollUntilVisible(find.text('月曜日'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('月曜日'));
    await tester.pump();
    expect(fake.names, ['week_start_selected']);
    expect(fake.params.single, {'day': 'monday'});
  });

  testWidgets('MBTI を選ぶと mbti_selected を MBTI コードで送る', (tester) async {
    await pumpSettings(tester);
    await tester.scrollUntilVisible(find.text('性格タイプ（MBTI）'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('性格タイプ（MBTI）'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('INTJ'));
    await tester.pumpAndSettle();
    expect(fake.names, ['mbti_selected']);
    // 表示名（建築家）ではなく保存にも使うコードで送る。文言が変わっても集計が割れない
    expect(fake.params.single, {'mbti': 'INTJ'});
  });
}
