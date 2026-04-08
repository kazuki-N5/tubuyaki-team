import 'dart:developer';
import 'dart:convert';
import 'package:dart_openai/dart_openai.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:intl/intl.dart';
import 'ai_service.dart';
import '../../features/mutter/data/mutter_repository.dart';
import '../../features/chat/data/chat_repository.dart';
import '../../features/summary/data/summary_repository.dart';
import '../../features/summary/domain/daily_summary.dart';

part 'summary_ai_service.g.dart';

@riverpod
class SummaryService extends _$SummaryService {
  @override
  bool build() => false;

  /// 今日の「日記」を作成する
  Future<void> generateSummary() async {
    state = true;

    try {
      final now = DateTime.now();
      final todayStr = DateFormat('yyyy-MM-dd').format(now);

      // 今日のつぶやきを取得
      final allMutters = ref.read(mutterRepositoryProvider);
      final todayMutters = allMutters
          .where(
            (m) => DateFormat('yyyy-MM-dd').format(m.createdAt) == todayStr,
          )
          .toList();

      if (todayMutters.isEmpty) {
        throw Exception('今日のつぶやきがまだありません。');
      }

      final config = ref.read(deepSeekConfigProvider);
      ref.read(deepSeekClientProvider);

      // --- プロンプト構築 ---
      final mutterList = todayMutters.map((m) => "- ${m.content}").join("\n");

      final tool = OpenAIToolModel(
        type: "function",
        function: OpenAIFunctionModel.withParameters(
          name: 'save_daily_summary',
          description: 'ユーザーの一日のつぶやきを元に、主観的な日記形式の振り返りを作成し、感情スコアを保存します。',
          parameters: [
            OpenAIFunctionProperty.string(
              name: 'summary',
              description: '今日の出来事や心の動きを、ユーザー自身の視点（一人称）で振り返った日記形式のテキスト。',
              isRequired: true,
            ),
            OpenAIFunctionProperty.integer(
              name: 'positive_score',
              description: '一日のポジティブ度の割合 (0-100)。残りの割合は自動的にネガティブ度として計算されます。',
              isRequired: true,
            ),
          ],
        ),
      );

      final prompt = """
あなたは、ユーザーの一日のつぶやきを元に、ユーザー自身が今日一日を振り返った日記を綴るアシスタントです。

以下のユーザーの「生のつぶやき」ログの内容に基づき、ユーザーの視点で今日一日を日記としてまとめてください。

【今日のつぶやきログ】
$mutterList

### 指針:
- **主観的な日記**: ユーザー自身の視点でつぶやきの内容に基づいた簡潔な日記を作成してください。
- **感情スコア**: 本日の全体的な傾向として、ポジティブな要素とネガティブな要素の比率を合計100になるように算出してください。
""";

      // デバッグログ
      log("--- SUMMARY PROMPT ---\n$prompt", name: 'AI_SUMMARY_PROMPT');

      final response = await OpenAI.instance.chat.create(
        model: config.modelName,
        tools: [tool],
        toolChoice: {
          "type": "function",
          "function": {"name": "save_daily_summary"},
        },
        messages: [
          OpenAIChatCompletionChoiceMessageModel(
            role: OpenAIChatMessageRole.user,
            content: [
              OpenAIChatCompletionChoiceMessageContentItemModel.text(prompt),
            ],
          ),
        ],
        temperature: 1.0,
      );

      final message = response.choices.first.message;
      final toolCalls = message.toolCalls;
      log(
        "--- SUMMARY TOOL CALLS ---\n$toolCalls",
        name: 'AI_SUMMARY_RESPONSE',
      );

      if (toolCalls != null && toolCalls.isNotEmpty) {
        final toolCall = toolCalls.first;
        if (toolCall.function.name == 'save_daily_summary') {
          final jsonMap =
              jsonDecode(toolCall.function.arguments) as Map<String, dynamic>;

          final summary = DailySummary(
            content: jsonMap['summary'] as String? ?? "今日もお疲れ様。",
            date: now,
            emotionScores: (() {
              final pos =
                  (jsonMap['positive_score'] as num?)?.toDouble() ?? 50.0;
              return {
                'positive': pos,
                'negative': (100.0 - pos).clamp(0.0, 100.0),
              };
            })(),
          );

          // 保存
          ref.read(summaryRepositoryProvider.notifier).saveSummary(summary);

          // チャットにも「日記」として表示
          ref.read(chatRepositoryProvider.notifier).addMessage(
            "【今日の日記】\n${summary.content}", 
            false,
          );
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
