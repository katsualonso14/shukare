import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile/l10n/app_localizations.dart';
import '../../../../core/haptics/app_haptics.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../infrastructure/di/infrastructure_providers.dart';
import '../../di/presentation_providers.dart';
import '../../providers/wake_up_records_provider.dart';
import '../calendar/calendar_screen.dart';
import '../report/report_screen.dart';

// 2枚目は 1.1.7 で「データ（今週の記録）」から「レポート」に変わった。
// 画面名を変えると Analytics の系列が切れるので weekly_stats のまま送る。
const _screenNames = ['calendar', 'weekly_stats'];

class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({super.key});

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen>
    with WidgetsBindingObserver {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 起動直後の calendar を数える。タブ切替時だけだと最初の画面が抜ける。
    ref.read(analyticsServiceProvider).logScreenView(_screenNames[_currentIndex]);

    // 記録が出揃ったとき・変わったときに「今日の記録はつけましたか？」を予約し直す。
    // 起動時の自動判定で今日が記録されれば、今日の分はここで外れる。
    ref.listenManual(wakeUpRecordsProvider, (prev, next) {
      if (next.hasValue) _rescheduleReminder();
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 日付をまたいでバックグラウンドから戻ったときも、今日の分を正しく積み直す
    if (state == AppLifecycleState.resumed) _rescheduleReminder();
  }

  Future<void> _rescheduleReminder() async {
    try {
      await ref.read(rescheduleReminderUsecaseProvider)();
    } catch (e) {
      // 通知の予約に失敗しても画面は止めない
      debugPrint('reschedule reminder failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: const [
          CalendarScreen(),
          ReportScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) {
          AppHaptics.selection();
          ref.read(analyticsServiceProvider).logScreenView(_screenNames[i]);
          setState(() => _currentIndex = i);
        },
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.primary.withValues(alpha: 0.15),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.calendar_month_outlined),
            selectedIcon: const Icon(Icons.calendar_month),
            label: l10n.navCalendar,
          ),
          NavigationDestination(
            icon: const Icon(Icons.insert_chart_outlined_rounded),
            selectedIcon: const Icon(Icons.insert_chart_rounded),
            label: l10n.navStats,
          ),
        ],
      ),
    );
  }
}
