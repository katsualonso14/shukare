import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/domain/entity/persona_type.dart';
import 'package:mobile/domain/entity/wake_up_status.dart';
import 'package:mobile/domain/service/daily_achievement_service.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/presentation/pages/calendar/widgets/confetti_burst.dart';
import 'package:mobile/presentation/pages/calendar/widgets/daily_achievement_dialog.dart';
import 'package:mobile/presentation/pages/calendar/widgets/waking_mascot.dart';

void main() {
  // 2024-01-17 は水曜日
  final wednesday = DateTime(2024, 1, 17);
  final weekStart = DateTime(2024, 1, 15); // 月曜

  DailyAchievement achievementOf(WakeUpStatus status, {int streak = 0}) {
    return DailyAchievement(
      date: wednesday,
      status: status,
      streak: streak,
      weekStart: weekStart,
      weekStatuses: [
        WakeUpStatus.success,
        WakeUpStatus.success,
        status,
        null,
        null,
        null,
        null,
      ],
      todayIndex: 2,
      monthSuccessDays: 12,
    );
  }

  Widget hostOf(
    DailyAchievement achievement, {
    bool disableAnimations = false,
  }) {
    return MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(disableAnimations: disableAnimations),
        child: child!,
      ),
      locale: const Locale('ja'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: DailyAchievementDialog(
        achievement: achievement,
        personaType: PersonaType.gentle,
        message: 'テストメッセージ',
      ),
    );
  }

  /// 週ストリップ側（＝今日）の雲を包む FadeTransition の不透明度。
  /// 見出しの雲より後ろにあるので .last で取る
  double todayCloudOpacity(WidgetTester tester) {
    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.text(WakeUpStatus.adjusted.emoji).last,
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    return fade.opacity.value;
  }

  testWidgets('調整日は雲の見出しと「また明日」を出す', (tester) async {
    await tester.pumpWidget(hostOf(achievementOf(WakeUpStatus.adjusted)));
    await tester.pumpAndSettle();

    expect(find.text('今日は調整日'), findsOneWidget);
    expect(find.text('また明日'), findsOneWidget);
    // できた日の見出し・ボタンは出さない
    expect(find.text('はじめの1日'), findsNothing);
    expect(find.text('今日もいい朝'), findsNothing);
    // 見出しと週ストリップの2箇所に雲が出る
    expect(find.text(WakeUpStatus.adjusted.emoji), findsNWidgets(2));
  });

  testWidgets('できた日は従来どおり達成側の文言を出す', (tester) async {
    await tester
        .pumpWidget(hostOf(achievementOf(WakeUpStatus.success, streak: 3)));
    await tester.pumpAndSettle();

    expect(find.text('3日達成'), findsOneWidget); // streak 3 は節目
    expect(find.text('今日もいい朝'), findsOneWidget);
    expect(find.text('今日は調整日'), findsNothing);
  });

  testWidgets('調整日の今日のマークは遅れて入る（開いた瞬間はまだ無い）', (tester) async {
    await tester.pumpWidget(hostOf(achievementOf(WakeUpStatus.adjusted)));

    // 見出しの雲が流れ込んでいる間、今日のマークはまだ置かれていない
    await tester.pump(const Duration(milliseconds: 100));
    expect(todayCloudOpacity(tester), 0);

    await tester.pumpAndSettle();
    expect(todayCloudOpacity(tester), 1);
  });

  group('連続日数のめくれ', () {
    testWidgets('できた日は前日の見出しから今日の見出しへめくれる', (tester) async {
      await tester
          .pumpWidget(hostOf(achievementOf(WakeUpStatus.success, streak: 8)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('7日連続'), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.text('8日連続'), findsOneWidget);
      expect(find.text('7日連続'), findsNothing);
    });

    testWidgets('2日目は「はじめの1日」からめくれる', (tester) async {
      await tester
          .pumpWidget(hostOf(achievementOf(WakeUpStatus.success, streak: 2)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('はじめの1日'), findsOneWidget);
      expect(find.text('1日連続'), findsNothing);

      await tester.pumpAndSettle();
      expect(find.text('2日連続'), findsOneWidget);
      expect(find.text('はじめの1日'), findsNothing);
    });

    testWidgets('節目は達成見出しへめくれる', (tester) async {
      await tester
          .pumpWidget(hostOf(achievementOf(WakeUpStatus.success, streak: 7)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('6日連続'), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.text('7日達成'), findsOneWidget);
      expect(find.text('6日連続'), findsNothing);
    });

    testWidgets('1日目はめくれない', (tester) async {
      await tester
          .pumpWidget(hostOf(achievementOf(WakeUpStatus.success, streak: 1)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('はじめの1日'), findsOneWidget);
    });

    testWidgets('視差効果を減らす設定では最初から今日の見出し', (tester) async {
      await tester.pumpWidget(hostOf(
        achievementOf(WakeUpStatus.success, streak: 8),
        disableAnimations: true,
      ));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('8日連続'), findsOneWidget);
      expect(find.text('7日連続'), findsNothing);
    });
  });

  group('紙吹雪', () {
    testWidgets('できた日は紙吹雪を出す', (tester) async {
      await tester
          .pumpWidget(hostOf(achievementOf(WakeUpStatus.success, streak: 5)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(ConfettiBurst), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('調整日は紙吹雪を出さない', (tester) async {
      await tester.pumpWidget(hostOf(achievementOf(WakeUpStatus.adjusted)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(ConfettiBurst), findsNothing);
      await tester.pumpAndSettle();
    });

    testWidgets('視差効果を減らす設定では出さない', (tester) async {
      await tester.pumpWidget(hostOf(
        achievementOf(WakeUpStatus.success, streak: 5),
        disableAnimations: true,
      ));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(ConfettiBurst), findsNothing);
      await tester.pumpAndSettle();
    });

    testWidgets('紙吹雪中でも閉じるボタンが押せる', (tester) async {
      await tester.pumpWidget(MaterialApp(
        locale: const Locale('ja'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => DailyAchievementDialog.show(
              context: context,
              achievement: achievementOf(WakeUpStatus.success, streak: 5),
              personaType: PersonaType.gentle,
              message: 'テストメッセージ',
            ),
            child: const Text('開く'),
          ),
        ),
      ));
      await tester.tap(find.text('開く'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(ConfettiBurst), findsOneWidget);

      // 紙吹雪がまだ舞っている間に押す
      await tester.tap(find.text('今日もいい朝'));
      await tester.pumpAndSettle();
      expect(find.byType(DailyAchievementDialog), findsNothing);
    });
  });

  group('今日のドットの光の輪', () {
    const glow = Key('today-glow');

    testWidgets('できた日は今日のドットに光の輪が出る', (tester) async {
      await tester
          .pumpWidget(hostOf(achievementOf(WakeUpStatus.success, streak: 5)));
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.byKey(glow), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('調整日は光の輪を出さない', (tester) async {
      await tester.pumpWidget(hostOf(achievementOf(WakeUpStatus.adjusted)));
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.byKey(glow), findsNothing);
      await tester.pumpAndSettle();
    });

    testWidgets('視差効果を減らす設定では光の輪を出さない', (tester) async {
      await tester.pumpWidget(hostOf(
        achievementOf(WakeUpStatus.success, streak: 5),
        disableAnimations: true,
      ));
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.byKey(glow), findsNothing);
      await tester.pumpAndSettle();
    });
  });

  group('祝うキャラクター', () {
    testWidgets('できた日は絵文字でなくキャラクターが出る', (tester) async {
      await tester
          .pumpWidget(hostOf(achievementOf(WakeUpStatus.success, streak: 7)));
      await tester.pumpAndSettle();
      expect(find.byType(WakingMascot), findsOneWidget);
      expect(find.textContaining('🎉'), findsNothing);
      expect(find.text('🌿'), findsNothing);
    });

    testWidgets('調整日はキャラクターを出さず雲のまま', (tester) async {
      await tester.pumpWidget(hostOf(achievementOf(WakeUpStatus.adjusted)));
      await tester.pumpAndSettle();
      expect(find.byType(WakingMascot), findsNothing);
      expect(find.text(WakeUpStatus.adjusted.emoji), findsNWidgets(2));
    });
  });
}
