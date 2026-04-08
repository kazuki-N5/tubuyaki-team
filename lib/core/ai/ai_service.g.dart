// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ai_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$aiConfigHash() => r'ab3f30bd2b010e437f6b00fac78ba94d4c8ef633';

/// See also [aiConfig].
@ProviderFor(aiConfig)
final aiConfigProvider = AutoDisposeProvider<AIConfig>.internal(
  aiConfig,
  name: r'aiConfigProvider',
  debugGetCreateSourceHash:
      const bool.fromEnvironment('dart.vm.product') ? null : _$aiConfigHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef AiConfigRef = AutoDisposeProviderRef<AIConfig>;
String _$deepSeekConfigHash() => r'44618228032ae2e1613d75776fdaa9646f09ed38';

/// See also [deepSeekConfig].
@ProviderFor(deepSeekConfig)
final deepSeekConfigProvider = AutoDisposeProvider<AIConfig>.internal(
  deepSeekConfig,
  name: r'deepSeekConfigProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$deepSeekConfigHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef DeepSeekConfigRef = AutoDisposeProviderRef<AIConfig>;
String _$deepSeekClientHash() => r'594feb30f78949fef64fc087efed2dc657cae738';

/// See also [deepSeekClient].
@ProviderFor(deepSeekClient)
final deepSeekClientProvider = AutoDisposeProvider<OpenAI>.internal(
  deepSeekClient,
  name: r'deepSeekClientProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$deepSeekClientHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef DeepSeekClientRef = AutoDisposeProviderRef<OpenAI>;
String _$openAiClientHash() => r'284f6f853e0d50c32528971a508a6176f4f08994';

/// OpenAI 互換クライアント (DeepSeek, GLM用) の初期化と取得
///
/// Copied from [openAiClient].
@ProviderFor(openAiClient)
final openAiClientProvider = AutoDisposeProvider<OpenAI>.internal(
  openAiClient,
  name: r'openAiClientProvider',
  debugGetCreateSourceHash:
      const bool.fromEnvironment('dart.vm.product') ? null : _$openAiClientHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef OpenAiClientRef = AutoDisposeProviderRef<OpenAI>;
String _$geminiClientHash() => r'befb003fc44d5449068bf018d8c44f68f0d36091';

/// Gemini クライアントの取得
///
/// Copied from [geminiClient].
@ProviderFor(geminiClient)
final geminiClientProvider = AutoDisposeProvider<GenerativeModel>.internal(
  geminiClient,
  name: r'geminiClientProvider',
  debugGetCreateSourceHash:
      const bool.fromEnvironment('dart.vm.product') ? null : _$geminiClientHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef GeminiClientRef = AutoDisposeProviderRef<GenerativeModel>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member
