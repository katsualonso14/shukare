/// 「今日の記録はつけましたか？」通知をいつ鳴らすかを決める（純粋ロジック）
///
/// ローカル通知は鳴る瞬間に記録を確認できない。そこで毎日リピートではなく
/// 今日から [days] 日分を1日ずつ予約し、記録済みの日は予約から外す。
/// [days] 日アプリを開かなければ通知は止まる（しつこく鳴らし続けない）。
class ReminderPlanner {
  const ReminderPlanner();

  static const int defaultDays = 14;

  /// 予約する日時の一覧（古い順）
  ///
  /// - 今日: 記録済み、または通知時刻を過ぎていれば含めない
  /// - 明日以降: 常に含める（その日になって記録されたら予約し直しで外れる）
  List<DateTime> plan({
    required DateTime now,
    required int hour,
    required int minute,
    required bool todayRecorded,
    int days = defaultDays,
  }) {
    final result = <DateTime>[];
    for (var i = 0; i < days; i++) {
      final at = DateTime(now.year, now.month, now.day + i, hour, minute);
      if (i == 0 && (todayRecorded || !at.isAfter(now))) continue;
      result.add(at);
    }
    return result;
  }
}
