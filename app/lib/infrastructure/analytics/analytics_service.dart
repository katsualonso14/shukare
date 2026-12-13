import 'package:firebase_analytics/firebase_analytics.dart';

class AnalyticsService {
  const AnalyticsService(this._analytics);
  final FirebaseAnalytics _analytics;

  Future<void> logWakeUpRecorded(String status) => _analytics.logEvent(
        name: 'wake_up_recorded',
        parameters: {'status': status},
      );

  Future<void> logWakeUpDeleted() =>
      _analytics.logEvent(name: 'wake_up_deleted');

  Future<void> logScreenView(String screenName) =>
      _analytics.logScreenView(screenName: screenName);

  Future<void> logWeeklyReportViewed() =>
      _analytics.logEvent(name: 'weekly_report_viewed');

  Future<void> logMonthlyReportViewed() =>
      _analytics.logEvent(name: 'monthly_report_viewed');

  /// 今日のモーダルを見せた。[status] は success / adjusted。
  ///
  /// status を持たせる理由: できた日と調整日で同じイベント名を使うので、
  /// これが無いと「調整日のモーダルが閉じられているだけ」なのか
  /// 「達成が続いている」のかが後から区別できない。
  Future<void> logDailyAchievementViewed({
    required String status,
    required int streak,
    required bool isMilestone,
  }) =>
      _analytics.logEvent(
        name: 'daily_achievement_viewed',
        parameters: {
          'status': status,
          'streak': streak,
          'is_milestone': isMilestone ? 1 : 0,
        },
      );

  // ── 設定の変更 ──
  // TechEnglish の select_category / start_quiz と同じく「ユーザーが選んだもの」を残す。
  // 目標時刻の変更は、達成率が変わったときに「時刻を緩めたから」なのかを切り分ける材料になる。

  Future<void> logTargetWakeUpTimeSet({required int hour, required int minute}) =>
      _analytics.logEvent(
        name: 'target_wake_up_time_set',
        parameters: {'hour': hour, 'minute': minute},
      );

  Future<void> logNotificationToggled({required bool enabled}) =>
      _analytics.logEvent(
        name: 'notification_toggled',
        parameters: {'enabled': enabled ? 1 : 0},
      );

  Future<void> logNotificationTimeSet({required int hour, required int minute}) =>
      _analytics.logEvent(
        name: 'notification_time_set',
        parameters: {'hour': hour, 'minute': minute},
      );

  Future<void> logPersonaSelected(String persona) => _analytics.logEvent(
        name: 'persona_selected',
        parameters: {'persona': persona},
      );

  /// [mbti] が null（未設定に戻した）なら 'none' で送る。
  Future<void> logMbtiSelected(String? mbti) => _analytics.logEvent(
        name: 'mbti_selected',
        parameters: {'mbti': mbti ?? 'none'},
      );

  Future<void> logWeekStartSelected({required bool sunday}) =>
      _analytics.logEvent(
        name: 'week_start_selected',
        parameters: {'day': sunday ? 'sunday' : 'monday'},
      );

  Future<void> logRecordsReset() =>
      _analytics.logEvent(name: 'records_reset');
}
