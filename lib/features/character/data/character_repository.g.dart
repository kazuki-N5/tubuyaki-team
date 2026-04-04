// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'character_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$characterListHash() => r'5da4ae0b4e167a0201e3060c1d83cfcde8fb6187';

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
String _$characterRepositoryHash() =>
    r'19bf40769930591a19e2f871b99b74a82982fedf';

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
