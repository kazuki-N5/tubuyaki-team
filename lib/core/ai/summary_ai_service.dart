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
あなたは、ユーザーの一日のつぶやきを元に、ユーザー視点で今日を振り返る日記を作成するアシスタントです。

以下の「今日のつぶやきログ」に記載されている事実と感情のみを使用して、日記を作成してください。
ログに書かれていない出来事を想像したり、勝手に情報を追加したりすることは絶対にしないでください。

【禁止事項・重要ルール】
- つぶやきログに無い具体的な理由や出来事を勝手に補完して書かないでください。
- ログに「だるい」としか書かれていない場合は、理由を推測せず「今日はなんだかだるい一日だった」という事実のみを反映させてください。
- ユーザーの視点（一人称）で、事実に基づいた日記にしてください。

【今日のつぶやきログ】
$mutterList

### 指針:
- **主観的な日記**: ログの内容のみに基づき、ユーザー自身の言葉のように自然で簡潔な日記を作成してください。
- **感情スコア**: ログに基づいたポジティブ度とネガティブ度の比率を算出してください。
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

          // チャットにも「日記」として表示（トークン情報付き）
          final usage = response.usage;
          ref.read(chatRepositoryProvider.notifier).addMessage(
                "【今日の日記】\n${summary.content}",
                false,
                promptTokens: usage?.promptTokens,
                responseTokens: usage?.completionTokens,
                totalTokens: usage?.totalTokens,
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
