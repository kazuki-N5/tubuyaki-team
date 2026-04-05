// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'character_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$characterListHash() => r'395a09450a30d133bb3e47e48029661c87830afd';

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
String _$characterRepositoryHash() =>
    r'95860ee5c3f0663faf2da246054109a37fceb035';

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
