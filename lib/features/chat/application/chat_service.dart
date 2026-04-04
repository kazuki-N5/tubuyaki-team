import 'dart:developer' as dev;
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../../core/services/ai_service.dart';
import '../../mutter/data/mutter_repository.dart';
import '../../character/data/character_repository.dart';
import '../data/chat_repository.dart';

part 'chat_service.g.dart';

@riverpod
class ChatService extends _$ChatService {
  @override
  bool build() => false;

  /// AIにメッセージを送信し、応答を保存する
  Future<void> talkToAI(String userInput) async {
    state = true;

    try {
      final character = ref.read(characterRepositoryProvider);
      final mutters = ref.read(mutterRepositoryProvider);
      final history = ref.read(chatRepositoryProvider);
      
      // APIキーなどの設定情報を取得
      final config = ref.read(geminiConfigProvider);

      // --- プロンプト構築 ---
      final mutterContext = mutters.take(10).map((m) => "- ${m.content}").join("\n");
      
      final systemPrompt = """
あなたは、ユーザーに寄り添うAIパートナーです。
名前: ${character.name}
性格: ${character.personality}
口調: ${character.tone}

【コンテキスト：ユーザーの最近のつぶやき】
$mutterContext

【指示】
- つぶやきからユーザーの気分を察して、親身になって会話してください。
- 返答は最大3文程度に短くまとめてください。
- 一度に多くのことを聞きすぎないでください。
""";

      // システムプロンプトを組み込んだモデルを一時的に作成
      final modelWithPersona = GenerativeModel(
        model: config.modelName,
        apiKey: config.apiKey,
        systemInstruction: Content.system(systemPrompt),
      );

      // 会話履歴をContentに変換
      final chatContents = history.map((msg) {
        return msg.isFromUser 
          ? Content.text(msg.text) 
          : Content.model([TextPart(msg.text)]);
      }).toList();

      // 現在の入力を追加
      chatContents.add(Content.text(userInput));

      // Gemini呼び出し
      final response = await modelWithPersona.generateContent(
        chatContents,
        generationConfig: GenerationConfig(maxOutputTokens: 200),
      );

      final aiReply = response.text ?? "ごめんね、うまく考えられなかったみたい。";
      dev.log("AI Response: $aiReply");

      // 応答を保存
      ref.read(chatRepositoryProvider.notifier).addMessage(aiReply, false);

    } catch (e) {
      ref.read(chatRepositoryProvider.notifier).addMessage("エラーが発生したみたい。通信を確認してみてね。", false);
    } finally {
      state = false;
    }
  }
}
