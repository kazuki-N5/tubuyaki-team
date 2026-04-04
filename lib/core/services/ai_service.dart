import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'ai_service.g.dart';

// 設定用のクラス
class GeminiConfig {
  final String apiKey;
  final String modelName;
  GeminiConfig({required this.apiKey, required this.modelName});
}

@riverpod
GeminiConfig geminiConfig(GeminiConfigRef ref) {
    return GeminiConfig(
      apiKey: 'AIzaSyDUMMY_GEMINI_API_KEY',
      modelName: 'gemini-2.5-flash',
    );
}

/// Gemini API サービス
@riverpod
class AIService extends _$AIService {
  @override
  GenerativeModel build() {
    final config = ref.watch(geminiConfigProvider);
    
    return GenerativeModel(
      model: config.modelName,
      apiKey: config.apiKey,
    );
  }
}
