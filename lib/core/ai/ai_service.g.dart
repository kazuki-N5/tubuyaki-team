// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ai_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$aiConfigHash() => r'e98cf4498a69b999aae575295ecb02caab36bd08';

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
String _$deepSeekClientHash() => r'3500541d483b23885a80ecc0f79dc59034ab9eea';

/// DeepSeek (OpenAI 互換) クライアントの初期化と取得
///
/// Copied from [deepSeekClient].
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
String _$geminiConfigOldHash() => r'67affbf2dcb11ba46f9eabbb9c4cdc96b7ae3c70';

/// See also [GeminiConfigOld].
@ProviderFor(GeminiConfigOld)
final geminiConfigOldProvider =
    AutoDisposeNotifierProvider<GeminiConfigOld, Map<String, String>>.internal(
  GeminiConfigOld.new,
  name: r'geminiConfigOldProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$geminiConfigOldHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$GeminiConfigOld = AutoDisposeNotifier<Map<String, String>>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member
