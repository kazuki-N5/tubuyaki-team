import 'package:hive_flutter/hive_flutter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../domain/character.dart';

part 'character_repository.g.dart';

@riverpod
class CustomCharactersNotifier extends _$CustomCharactersNotifier {
  @override
  List<Character> build() {
    return _loadFromHive();
  }

  List<Character> _loadFromHive() {
    final box = Hive.box('settingsBox');
    final dynamic rawList = box.get('customList');
    if (rawList is List) {
      return List<Character>.from(rawList);
    }
    return [];
  }

  Future<void> save(Character character) async {
    final list = _loadFromHive();
    final index = list.indexWhere((c) => c.id == character.id);
    if (index >= 0) {
      list[index] = character;
    } else {
      list.add(character);
    }
    final box = Hive.box('settingsBox');
    await box.put('customList', list);
    state = list; // UIに通知
  }

  Future<void> delete(String id) async {
    final list = _loadFromHive();
    list.removeWhere((c) => c.id == id);
    final box = Hive.box('settingsBox');
    await box.put('customList', list);
    state = list; // UIに通知

    // 現在のアクティブキャラが削除された場合はデフォルトに戻す
    final activeChar = ref.read(characterRepositoryProvider);
    if (activeChar.id == id) {
      ref.read(characterRepositoryProvider.notifier).switchCharacter(Character.presets.first);
    }
  }

  Future<void> updateIcon(String id, String iconPath) async {
    final list = _loadFromHive();
    final index = list.indexWhere((c) => c.id == id);
    if (index >= 0) {
      list[index] = list[index].copyWith(iconPath: iconPath);
      final box = Hive.box('settingsBox');
      await box.put('customList', list);
      state = list; // UIに通知

      // アクティブキャラならそちらも更新
      final activeChar = ref.read(characterRepositoryProvider);
      if (activeChar.id == id) {
        ref.read(characterRepositoryProvider.notifier).switchCharacter(list[index]);
      }
    }
  }
}

@riverpod
class CharacterRepository extends _$CharacterRepository {
  @override
  Character build() {
    final box = Hive.box('settingsBox');
    final String? activeId = box.get('activeCharacterId');
    
    final customList = ref.watch(customCharactersNotifierProvider);
    final allChars = [...Character.presets, ...customList];

    if (activeId == null) return allChars.first;

    return allChars.firstWhere(
      (c) => c.id == activeId,
      orElse: () => allChars.first,
    );
  }

  void switchCharacter(Character character) {
    final box = Hive.box('settingsBox');
    box.put('activeCharacterId', character.id);
    state = character;
  }
}

@riverpod
List<Character> characterList(CharacterListRef ref) {
  // アクティブキャラの変更とカスタムリストの変更の両方を監視する
  ref.watch(characterRepositoryProvider);
  final customList = ref.watch(customCharactersNotifierProvider);
  return [...Character.presets, ...customList];
}
