import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:hive/hive.dart';

part 'daily_summary.freezed.dart';
part 'daily_summary.g.dart';

@freezed
class DailySummary with _$DailySummary {
  @HiveType(typeId: 3, adapterName: 'DailySummaryAdapter')
  const factory DailySummary({
    @HiveField(0) required String content,
    @HiveField(1) required DateTime date,
    @HiveField(2) @Default({}) Map<String, double> emotionScores, // e.g. {"happy": 0.8, "sad": 0.2}
  }) = _DailySummary;

  factory DailySummary.fromJson(Map<String, dynamic> json) => _$DailySummaryFromJson(json);
}
