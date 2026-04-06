import 'package:dart_openai/dart_openai.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'ai_service.g.dart';

// 共通設定用のクラス
class AIConfig {
  final String apiKey;
  final String modelName;
  final String baseUrl;
  AIConfig({required this.apiKey, required this.modelName, required this.baseUrl});
}

@riverpod
AIConfig aiConfig(AiConfigRef ref) {
    return AIConfig(
      apiKey: 'sk-DUMMY_DEEPSEEK_API_KEY',
      modelName: 'deepseek-chat', // V3 (Non-thinking) はこのモデル名でアクセスします
      baseUrl: 'https://api.deepseek.com',
    );
}

/// DeepSeek (OpenAI 互換) クライアントの初期化と取得
@riverpod
OpenAI deepSeekClient(DeepSeekClientRef ref) {
  final config = ref.watch(aiConfigProvider);
  
  OpenAI.apiKey = config.apiKey;
  OpenAI.baseUrl = config.baseUrl;
  
  return OpenAI.instance;
}

// 移行期間中の互換性のため Gemini 側も残すが、基本は DeepSeek を使用
@riverpod
class GeminiConfigOld extends _$GeminiConfigOld {
  @override
  Map<String, String> build() => {
    'apiKey': 'AIzaSyDUMMY_GEMINI_API_KEY',
    'modelName': 'gemini-1.5-flash',
  };
}
