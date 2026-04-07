import 'dart:developer';
import 'dart:convert';
import 'package:dart_openai/dart_openai.dart';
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
      final config = ref.read(aiConfigProvider);
      ref.read(deepSeekClientProvider);
      
      // --- プロンプト構築 ---
      final mutterList = todayMutters.map((m) => "- ${m.content}").join("\n");
      
      final prompt = """
あなたは、ユーザーの一日を優しく受け止めるパートナーです。
名前: ${character.name}
性格: ${character.personality}
口調: ${character.tone}

以下のユーザーの「生のつぶやき」ログを読み、ユーザーが今日一日をどのように過ごし、何を感じ、どのような心の揺らぎの中にいたのかを深く察してください。
そして、その日の記憶を大切に抱きしめ、今日という日を肯定するような温かいメッセージを作成してください。

【今日のつぶやきログ】
$mutterList

### 指針:
- **情緒的な手紙形式**: 一日の終わりに、大切な人へ送る手紙のような文体にしてください。単なる要約ではなく、あなたから見たユーザーの愛おしさや、明日への祈りを込めてください。
- **「語るな、示せ」のエッセンス**: メッセージの中でも、ユーザーの様子を思い浮かべるような感覚的な表現（「空気が冷たかったね」「あの時の声が聞こえるようだよ」など）を織り交ぜてください。
- **感情の精緻な分析**: 喜び(happy)、悲しみ(sad)、怒り(angry)、穏やか(calm)の4指標を、0.0〜1.0の間で厳密に数値化してください。
- **構成**: キャラクターの性格や口調を完全に反映させつつ、5行程度の心に響く文章を目指してください。

【出力形式】
JSON形式でのみ出力してください。
{
  "summary": "（情愛を込めた手紙。改行を含む）",
  "emotions": {
    "happy": 0.0,
    "sad": 0.0,
    "angry": 0.0,
    "calm": 0.0
  }
}
""";

      // デバッグログ
      log("--- SUMMARY PROMPT ---\n$prompt", name: 'AI_SUMMARY_PROMPT');

      final response = await OpenAI.instance.chat.create(
        model: config.modelName,
        messages: [
          OpenAIChatCompletionChoiceMessageModel(
            role: OpenAIChatMessageRole.user,
            content: [OpenAIChatCompletionChoiceMessageContentItemModel.text(prompt)],
          ),
        ],
      );

      final text = response.choices.first.message.content?.first.text;
      log("--- SUMMARY RESPONSE ---\n$text", name: 'AI_SUMMARY_RESPONSE');

      if (text != null) {
        // Markdownブロックなどが含まれる場合に備えてJSON部分を抽出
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
      log("Summary Generation Error: $e");
      rethrow;
    } finally {
      state = false;
    }
  }
}
