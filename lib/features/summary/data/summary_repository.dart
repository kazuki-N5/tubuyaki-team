import 'package:hive_flutter/hive_flutter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../domain/daily_summary.dart';

part 'summary_repository.g.dart';

@riverpod
class SummaryRepository extends _$SummaryRepository {
  @override
  List<DailySummary> build() {
    final box = Hive.box<DailySummary>('summaryBox');
    return box.values.toList()..sort((a, b) => b.date.compareTo(a.date));
  }

  /// まとめを保存する
  void saveSummary(DailySummary summary) {
    final box = Hive.box<DailySummary>('summaryBox');
    // 日付を文字列キーとして保存（一日に一つだけ）
    final key = "${summary.date.year}-${summary.date.month}-${summary.date.day}";
    box.put(key, summary);
    state = box.values.toList()..sort((a, b) => b.date.compareTo(a.date));
  }

  /// 特定の日付のまとめを取得する
  DailySummary? getSummaryByDate(DateTime date) {
    for (var s in state) {
      if (s.date.year == date.year && s.date.month == date.month && s.date.day == date.day) {
        return s;
      }
    }
    return null;
  }
}
