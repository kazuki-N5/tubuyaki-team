import 'dart:developer' as dev;
import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:intl/intl.dart';
import 'ai_service.dart';
import '../../features/mutter/data/mutter_repository.dart';
import '../../features/character/data/character_repository.dart';
import '../../features/summary/data/summary_repository.dart';
import '../../features/summary/domain/daily_summary.dart';

part 'summary_ai_service.g.dart';

@riverpod
class SummaryService extends _$SummaryService {
  @override
  bool build() => false;

  /// 今日の「まとめ」を作成する
  Future<void> generateSummary() async {
    state = true;
    
    try {
      final now = DateTime.now();
      final todayStr = DateFormat('yyyy-MM-dd').format(now);
      
      // 今日のつぶやきを取得
      final allMutters = ref.read(mutterRepositoryProvider);
      final todayMutters = allMutters.where((m) => 
        DateFormat('yyyy-MM-dd').format(m.createdAt) == todayStr
      ).toList();

      if (todayMutters.isEmpty) {
        throw Exception('今日のつぶやきがまだありません。');
      }

      final character = ref.read(characterRepositoryProvider);
      final config = ref.read(geminiConfigProvider);
      
      // --- プロンプト構築 ---
      final mutterList = todayMutters.map((m) => "- ${m.content}").join("\n");
      
      final prompt = """
あなたは、ユーザーの一日を振り返るAIパートナーです。
名前: ${character.name}
性格: ${character.personality}
口調: ${character.tone}

以下のユーザーの一日のつぶやきを元に、今日という日を優しく振り返り、手紙形式で5行程度のメッセージを作成してください。
また、一日の感情を分析し、各感情（喜び、悲しみ、怒り、穏やか）の度合いを0.0〜1.0の間で数値化してください。

【今日のつぶやき】
$mutterList

【出力形式】
必ず以下のJSON形式でのみ出力してください。他の説明文は不要です。
{
  "summary": "（手紙形式のメッセージ）",
  "emotions": {
    "happy": 0.0,
    "sad": 0.0,
    "angry": 0.0,
    "calm": 0.0
  }
}
""";

      final model = GenerativeModel(
        model: config.modelName,
        apiKey: config.apiKey,
      );

      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text;
      dev.log("Summary Result: $text");

      if (text != null) {
        // JSON部分を抽出
        final jsonMatch = RegExp(r"\{[\s\S]*\}").firstMatch(text);
        if (jsonMatch != null) {
          final jsonMap = json.decode(jsonMatch.group(0)!) as Map<String, dynamic>;
          
          final summary = DailySummary(
            content: jsonMap['summary'] ?? "今日もお疲れ様。",
            date: now,
            emotionScores: Map<String, double>.from(jsonMap['emotions'] ?? {}),
          );

          // 保存
          ref.read(summaryRepositoryProvider.notifier).saveSummary(summary);
        }
      }

    } catch (e) {
      rethrow;
    } finally {
      state = false;
    }
  }
}
