import 'dart:developer';
import 'dart:convert';
import 'package:dart_openai/dart_openai.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:intl/intl.dart';
import 'ai_service.dart';
import '../../features/mutter/data/mutter_repository.dart';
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

      final config = ref.read(aiConfigProvider);
      ref.read(deepSeekClientProvider);
      
      // --- プロンプト構築 ---
      final mutterList = todayMutters.map((m) => "- ${m.content}").join("\n");

      final tool = OpenAIToolModel(
        type: "function",
        function: OpenAIFunctionModel.withParameters(
          name: 'save_daily_summary',
          description: 'ユーザーの一日のつぶやきを要約し、感情スコアを保存します。',
          parameters: [
            OpenAIFunctionProperty.string(
              name: 'summary',
              description: '今日の出来事やユーザーの様子を簡潔・的確にまとめたテキスト。客観的な視点で作成してください。',
              isRequired: true,
            ),
            OpenAIFunctionProperty.integer(
              name: 'positive_score',
              description: '一日のポジティブ度の割合 (0-100)。positive_score + negative_score = 100 となるようにしてください。',
              isRequired: true,
            ),
            OpenAIFunctionProperty.integer(
              name: 'negative_score',
              description: '一日のネガティブ度の割合 (0-100)。positive_score + negative_score = 100 となるようにしてください。',
              isRequired: true,
            ),
          ],
        ),
      );

      final prompt = """
あなたは、ユーザーの一日のつぶやきを冷静かつ的確に分析し、集約するアシスタントです。

以下のユーザーの「生のつぶやき」ログを読み、ユーザーが今日一日をどのように過ごし、何を感じ、どのような心の揺らぎの中にいたのかを深く察してください。
そして、その内容を要約し、ポジティブ・ネガティブの比率を分析してください。

【今日のつぶやきログ】
$mutterList

### 指針:
- **客観的な要約**: 第三者的な視点で、何があったのか、どのような感情の傾向があったのかを簡潔にまとめてください。
- **感情スコア**: 本日の全体的な傾向として、ポジティブな要素とネガティブな要素の比率を合計100になるように算出してください。
""";

      // デバッグログ
      log("--- SUMMARY PROMPT ---\n$prompt", name: 'AI_SUMMARY_PROMPT');

      final response = await OpenAI.instance.chat.create(
        model: config.modelName,
        tools: [tool],
        toolChoice: "auto",
        messages: [
          OpenAIChatCompletionChoiceMessageModel(
            role: OpenAIChatMessageRole.user,
            content: [OpenAIChatCompletionChoiceMessageContentItemModel.text(prompt)],
          ),
        ],
        temperature: 1.0,
      );

      final message = response.choices.first.message;
      final toolCalls = message.toolCalls;
      log("--- SUMMARY TOOL CALLS ---\n$toolCalls", name: 'AI_SUMMARY_RESPONSE');

      if (toolCalls != null && toolCalls.isNotEmpty) {
        final toolCall = toolCalls.first;
        if (toolCall.function.name == 'save_daily_summary') {
          final jsonMap = jsonDecode(toolCall.function.arguments) as Map<String, dynamic>;
          
          final summary = DailySummary(
            content: jsonMap['summary'] as String? ?? "今日もお疲れ様。",
            date: now,
            emotionScores: {
              'positive': (jsonMap['positive_score'] as num?)?.toDouble() ?? 50.0,
              'negative': (jsonMap['negative_score'] as num?)?.toDouble() ?? 50.0,
            },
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
