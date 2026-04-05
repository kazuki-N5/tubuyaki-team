// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'character_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$characterListHash() => r'4639e00cc51d1b76e26fb4aacd7d0a52f77e8966';

/// See also [characterList].
@ProviderFor(characterList)
final characterListProvider = AutoDisposeProvider<List<Character>>.internal(
  characterList,
  name: r'characterListProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$characterListHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef CharacterListRef = AutoDisposeProviderRef<List<Character>>;
String _$customCharactersNotifierHash() =>
    r'a21d2a9f2900d4e6024d22a48d4cce5c9209ed24';

/// See also [CustomCharactersNotifier].
@ProviderFor(CustomCharactersNotifier)
final customCharactersNotifierProvider = AutoDisposeNotifierProvider<
    CustomCharactersNotifier, List<Character>>.internal(
  CustomCharactersNotifier.new,
  name: r'customCharactersNotifierProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$customCharactersNotifierHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$CustomCharactersNotifier = AutoDisposeNotifier<List<Character>>;
String _$presetIconOverridesHash() =>
    r'26468779f0d70ca0e0bbfc7b6bf0be2798aebe8d';

/// See also [PresetIconOverrides].
@ProviderFor(PresetIconOverrides)
final presetIconOverridesProvider = AutoDisposeNotifierProvider<
    PresetIconOverrides, Map<String, String>>.internal(
  PresetIconOverrides.new,
  name: r'presetIconOverridesProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$presetIconOverridesHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$PresetIconOverrides = AutoDisposeNotifier<Map<String, String>>;
String _$characterRepositoryHash() =>
    r'fe8325f8df5dfdfff6a6058faf7075b2de70dd18';

/// See also [CharacterRepository].
@ProviderFor(CharacterRepository)
final characterRepositoryProvider =
    AutoDisposeNotifierProvider<CharacterRepository, Character>.internal(
  CharacterRepository.new,
  name: r'characterRepositoryProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$characterRepositoryHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$CharacterRepository = AutoDisposeNotifier<Character>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member
