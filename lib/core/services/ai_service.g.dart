// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ai_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$geminiConfigHash() => r'71df123070b7a8168eb23f81d5028431d1ef2f13';

/// See also [geminiConfig].
@ProviderFor(geminiConfig)
final geminiConfigProvider = AutoDisposeProvider<GeminiConfig>.internal(
  geminiConfig,
  name: r'geminiConfigProvider',
  debugGetCreateSourceHash:
      const bool.fromEnvironment('dart.vm.product') ? null : _$geminiConfigHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef GeminiConfigRef = AutoDisposeProviderRef<GeminiConfig>;
String _$aIServiceHash() => r'6a851613726be61f8159d9b41cef61b71bddb002';

/// Gemini API サービス
///
/// Copied from [AIService].
@ProviderFor(AIService)
final aIServiceProvider =
    AutoDisposeNotifierProvider<AIService, GenerativeModel>.internal(
  AIService.new,
  name: r'aIServiceProvider',
  debugGetCreateSourceHash:
      const bool.fromEnvironment('dart.vm.product') ? null : _$aIServiceHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$AIService = AutoDisposeNotifier<GenerativeModel>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member
