# 計画: レポート画面とリマインド通知（1.1.7）

設計: `docs/superpowers/specs/2026-12-17-report-screen-design.md`

1. domain `ReminderPlanner`（今日から N 日の予約日時を返す）＋テスト
2. `NotificationScheduleDatasource.scheduleReminders(dates, title, body)` / `cancelAll`（旧 id 0 も消す）
3. `NotificationSettingsRepository.reschedule(todayRecorded)`、setEnabled/setTime も日別予約に切り替え。main 起動時も同じ経路
4. presentation: `MainScreen` で記録の変化とフォアグラウンド復帰を拾って予約し直す
5. domain: 新設 `MonthlyProgressService`（`generateCurrentMonth` / `generateSamePeriodLastMonth` / `buildTrend` / `wakeMinutesOfMonth`）と今月の文面（ja/en・ペルソナ別）＋テスト
6. presentation: `ReportScreen`（今月カード・起床時刻チャート・曜日別チャート・今週セクション）。`WeeklyStatsScreen` の部品を流用して置き換え
7. l10n: タブ名「レポート」ほか文言を ja/en に足して gen-l10n
8. iOS 最低 15.0、version 1.1.7+1
9. analyze / test → checker → PR(develop) → マージ → ビルド → ASC
