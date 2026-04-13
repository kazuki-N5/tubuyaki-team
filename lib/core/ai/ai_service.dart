import 'package:dart_openai/dart_openai.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../providers/settings_provider.dart';

part 'ai_service.g.dart';

enum ChatModel { deepSeek, gemini, glm }

extension ChatModelX on ChatModel {
  String get nickname {
    switch (this) {
      case ChatModel.deepSeek:
        return 'zeta';
      case ChatModel.gemini:
        return 'koji';
      case ChatModel.glm:
        return 'luca';
    }
  }

  String get description {
    switch (this) {
      case ChatModel.deepSeek:
        return 'やめられない、zetaならではの会話体験';
      case ChatModel.gemini:
        return '卓越した記憶力で生み出す、圧倒的な没入感';
      case ChatModel.glm:
        return '細かな設定も逃さない、賢いストーリーテリング';
    }
  }

  int get cost {
    switch (this) {
      case ChatModel.deepSeek:
        return 0;
      case ChatModel.gemini:
        return 4;
      case ChatModel.glm:
        return 8;
    }
  }

  String get label {
    switch (this) {
      case ChatModel.deepSeek:
        return 'DeepSeek-V3';
      case ChatModel.gemini:
        return 'Gemini 1.5 Flash';
      case ChatModel.glm:
        return 'GLM-4.7';
    }
  }
}

// 共通設定用のクラス
class AIConfig {
  final String apiKey;
  final String modelName;
  final String baseUrl;
  final String cloudFunctionsBaseUrl;
  AIConfig({
    required this.apiKey,
    required this.modelName,
    required this.baseUrl,
    required this.cloudFunctionsBaseUrl,
  });
}

@riverpod
AIConfig aiConfig(AiConfigRef ref) {
  final selectedModel = ref.watch(chatModelProvider);
  // 実機(Galaxy)から接続するためにPCのIPアドレスを指定
  const cloudFunctionsBaseUrl = 'http://192.168.11.10:5002/tubuyaki-nikki/asia-northeast1';
  // iOSシミュレータやWeb、実機の場合は localhost や IPアドレスに変更が必要

  switch (selectedModel) {
    case ChatModel.deepSeek:
      return AIConfig(
        apiKey: 'sk-DUMMY_DEEPSEEK_API_KEY',
        modelName: 'deepseek-chat',
        baseUrl: 'https://api.deepseek.com',
        cloudFunctionsBaseUrl: cloudFunctionsBaseUrl,
      );
    case ChatModel.gemini:
      return AIConfig(
        apiKey: 'AIzaSyDUMMY_GEMINI_API_KEY',
        modelName: 'gemini-2.5-flash',
        baseUrl: '', // Gemini uses google_generative_ai
        cloudFunctionsBaseUrl: cloudFunctionsBaseUrl,
      );
    case ChatModel.glm:
      return AIConfig(
        apiKey: 'DUMMY_GLM_API_KEY.DUMMY',
        modelName: 'glm-4.7',
        baseUrl: 'https://open.bigmodel.cn/api/paas/v4',
        cloudFunctionsBaseUrl: cloudFunctionsBaseUrl,
      );
  }
}

@riverpod
AIConfig deepSeekConfig(DeepSeekConfigRef ref) {
  return AIConfig(
    apiKey: 'sk-DUMMY_DEEPSEEK_API_KEY',
    modelName: 'deepseek-chat',
    baseUrl: 'https://api.deepseek.com',
    cloudFunctionsBaseUrl: 'http://192.168.11.10:5002/tubuyaki-nikki/asia-northeast1',
  );
}

@riverpod
OpenAI deepSeekClient(DeepSeekClientRef ref) {
  final config = ref.watch(deepSeekConfigProvider);
  OpenAI.apiKey = config.apiKey;
  OpenAI.baseUrl = config.baseUrl;
  return OpenAI.instance;
}

/// OpenAI 互換クライアント (DeepSeek, GLM用) の初期化と取得
@riverpod
OpenAI openAiClient(OpenAiClientRef ref) {
  final config = ref.watch(aiConfigProvider);

  OpenAI.apiKey = config.apiKey;
  if (config.baseUrl.isNotEmpty) {
    OpenAI.baseUrl = config.baseUrl;
  }

  return OpenAI.instance;
}

@riverpod
GenerativeModel geminiClient(GeminiClientRef ref) {
  final config = ref.watch(aiConfigProvider);
  return GenerativeModel(
    model: config.modelName,
    apiKey: config.apiKey,
    safetySettings: [
      SafetySetting(HarmCategory.harassment, HarmBlockThreshold.none),
      SafetySetting(HarmCategory.hateSpeech, HarmBlockThreshold.none),
      SafetySetting(HarmCategory.sexuallyExplicit, HarmBlockThreshold.none),
      SafetySetting(HarmCategory.dangerousContent, HarmBlockThreshold.none),
    ],
  );
}
