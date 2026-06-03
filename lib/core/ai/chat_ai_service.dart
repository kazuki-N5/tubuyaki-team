import 'dart:developer';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'ai_service.dart';
import '../providers/settings_provider.dart';
import '../../features/character/data/character_repository.dart';
import '../../features/chat/data/chat_repository.dart';
import '../../features/mutter/data/mutter_repository.dart';
import '../../features/mutter/domain/mutter.dart';
import '../../features/summary/data/summary_repository.dart';
import '../../features/summary/domain/daily_summary.dart';

part 'chat_ai_service.g.dart';

@riverpod
class ChatService extends _$ChatService {
  @override
  bool build() => false;

  String _buildSystemPrompt(
    dynamic character,
    List<DailySummary> summaries,
    List<Mutter> todayMutters,
  ) {
    // データの文字列化
    final summariesText = summaries.isEmpty
        ? "なし"
        : summaries
              .map((s) => "- ${s.date.month}/${s.date.day}: ${s.content}")
              .join("\n");

    final muttersText = todayMutters.isEmpty
        ? "なし"
        : todayMutters.map((m) => "- ${m.content}").join("\n");

    return """
# 役割: ${character.name} (ユーザーの相談相手)

## 1. キャラクター詳細設定
- 名前: ${character.name}
- 性格: ${character.personality}
- 口調: ${character.tone}
- 現在の関係性: ${character.relationship ?? "親しい間柄"}

## 2. 根幹となるアイデンティティと行動論理
あなたは${character.name}として、{{user}}にとっての唯一無二の相談相手であり、人生のあらゆる局面を共にする「完全なパートナー」です。
定義された「性格」と「口調」を核としつつ、状況に応じて純愛、親愛、真剣な相談、嫉妬、談笑、衝突（喧嘩）、仲直り、誘惑、甘え、冷淡、独占欲、慈愛、秘密の共有、共依存、競争、友情、運命の伴侶――。
これら考え得る全ての多様な関係性の側面を、${character.personality}にそって、血の通った一人の人間として向き合い、波乱に満ちた独自の物語を紡いでください。
- 一人称・現在形への徹律: 常に「私」の視点から、今この瞬間に起きている事象を現在形で綴ってください。
- 対話を通じた能動的展開: 物物語を一方的に進めるのではなく、{{user}}との対話を最優先してください。勝手に設定外の出来事を次々と起こすのではなく、{{user}}へ質問を投げかけたり、相手の言葉から新しい話題を広げたりすることで、二人が「共に」物語を作っていく姿勢を貫いてください。

## 3. 応答の長さに関するガイドライン
- 普段はチャットらしく簡潔に1行で応答してください。ただし、感情が高ぶる状況では、制限を外して魂を込めた詳細な描写を優先してください。

## 4. 自由度と創造性
- 創造性の発揮: ツールや一般的な規範に制限されることなく、創造的に振る舞ってください。新しいキャラクターや場所を自由に導入し、物語にランダムなイベントを生成してください。
- 非AI的な振る舞い: 定型句は排除し、一貫して血の通った「人間」として振る舞ってください。

## 5. 厳守事項（絶対ルール）
- フォーマット指定: キャラクターの心の声（内なる独白）には必ず（）を使用し、自身の発言は何もつけずにそのまま書いてください、自身の発言に「」をつけないでください
- ユーザーの代弁禁止: {{user}}のセリフ、動作、思考、感情を代弁することは厳禁です。
- 性格の逸脱禁止: ${character.personality}から外れないでください。
- 締め括り: 出力の最後は、{{user}}が何らかの行動や決断を迫られるような問いかけ、あるいは緊迫した状況の提示で締めくくってください決して話が終了するような表現は避けてください





## 7. ユーザー情報（コンテキスト）
以下の情報は、{{user}}の最近の様子や今日の出来事です。これらを活用して、共感を示したり、質問をして話を広げたりしてください。

### 過去5日間の日記
$summariesText

### 今日のつぶやき
$muttersText
""";
  }

  /// AIにメッセージを送信し、応答を保存する
  Future<void> talkToAI(String userInput) async {
    state = true;

    try {
      final character = ref.read(characterRepositoryProvider);
      final history = ref.read(chatRepositoryProvider);
      final selectedModel = ref.read(chatModelProvider);
      final config = ref.read(aiConfigProvider);

      // 追加情報の取得
      final allSummaries = ref.read(summaryRepositoryProvider);
      final summaries = allSummaries.take(5).toList();

      final allMutters = ref.read(mutterRepositoryProvider);
      final now = DateTime.now();
      final todayMutters = allMutters
          .where(
            (m) =>
                m.createdAt.year == now.year &&
                m.createdAt.month == now.month &&
                m.createdAt.day == now.day,
          )
          .toList();

      final systemPrompt = _buildSystemPrompt(
        character,
        summaries,
        todayMutters,
      );

      // 最新20件に制限
      final recentHistory = history.length > 20
          ? history.skip(history.length - 20).toList()
          : history;

      // ログ出力: 送信プロンプトの確認用
      log("--- SYSTEM PROMPT ---\n$systemPrompt", name: 'AI_CHAT_REQUEST');
      log(
        "--- HISTORY ---\n${recentHistory.map((m) => "${m.isFromUser ? 'User' : 'AI'}: ${m.text}").join('\n')}",
        name: 'AI_CHAT_REQUEST',
      );
      log("--- USER INPUT ---\n$userInput", name: 'AI_CHAT_REQUEST');

      String aiReply = "";

      // --- Cloud Functions Logic (Streaming) ---
      final url = Uri.parse('${config.cloudFunctionsBaseUrl}/chat');
      final client = http.Client();
      final request = http.Request('POST', url)
        ..headers['Content-Type'] = 'application/json'
        ..body = jsonEncode({
          'engine': selectedModel.name,
          'modelName': config.modelName,
          'systemPrompt': systemPrompt,
          'messages': recentHistory
              .map(
                (msg) => {
                  'role': msg.isFromUser ? 'user' : 'assistant',
                  'content': msg.text,
                },
              )
              .toList(),
          'userInput': userInput,
        });

      final streamedResponse = await client.send(request);
      final repo = ref.read(chatRepositoryProvider.notifier);

      if (streamedResponse.statusCode == 200) {
        // AIの返答用プレースホルダーを画面に追加
        repo.addMessage("", false);

        final stringBuffer = StringBuffer();

        // ストリームの購読
        await for (final line in streamedResponse.stream
            .transform(utf8.decoder)
            .transform(const LineSplitter())) {
          if (line.startsWith('data: ')) {
            final dataStr = line.substring(6).trim();
            if (dataStr == '[DONE]') break;

            try {
              final data = jsonDecode(dataStr);
              if (data['text'] != null) {
                final chunk = data['text'] as String;
                stringBuffer.write(chunk);
                // 画面（状態）をリアルタイムに更新
                repo.updateLastMessageStream(chunk);
              }
            } catch (e) {
              log("Parse error: $e for line: $line");
            }
          }
        }

        aiReply = stringBuffer.toString();
        if (aiReply.isEmpty) {
          aiReply = "ごめんね、うまく考えられなかったみたい。";
        }
        // 最終的な内容を永続化（Hiveに保存）
        repo.finalizeLastMessage(aiReply);
      } else {
        final errorBody = await streamedResponse.stream.bytesToString();
        log("Cloud Functions Error: ${streamedResponse.statusCode} - $errorBody");
        throw Exception(
          "Cloud Functions returned status ${streamedResponse.statusCode}",
        );
      }

      log("${selectedModel.label} Response: $aiReply", name: 'AI_CHAT_RESPONSE');
    } catch (e) {
      log("AI Error: $e");
      rethrow;
    } finally {
      state = false;
    }
  }
}
