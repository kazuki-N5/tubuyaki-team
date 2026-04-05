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
    final Map<dynamic, dynamic> overrides = box.get('presetIconOverrides', defaultValue: {});
    
    final customList = ref.watch(customCharactersNotifierProvider);
    final allChars = [...Character.presets, ...customList];

    Character activeChar;
    if (activeId == null) {
      activeChar = allChars.first;
    } else {
      activeChar = allChars.firstWhere(
        (c) => c.id == activeId,
        orElse: () => allChars.first,
      );
    }

    // アイコンのオーバーライドがあれば適用
    if (overrides.containsKey(activeChar.id)) {
      activeChar = activeChar.copyWith(iconPath: overrides[activeChar.id] as String);
    }

    return activeChar;
  }

  void switchCharacter(Character character) {
    final box = Hive.box('settingsBox');
    box.put('activeCharacterId', character.id);
    state = character; // 状態を更新
  }

  /// キャラクターのアイコンを更新（プリセット・カスタム両対応）
  Future<void> updateIcon(String id, String iconPath) async {
    final box = Hive.box('settingsBox');
    final customNotifier = ref.read(customCharactersNotifierProvider.notifier);
    final customList = ref.read(customCharactersNotifierProvider);
    final isCustom = customList.any((c) => c.id == id);

    if (isCustom) {
      // カスタムキャラの場合
      await customNotifier.updateIcon(id, iconPath);
    } else {
      // プリセットキャラの場合
      final Map<dynamic, dynamic> overrides = Map.from(box.get('presetIconOverrides', defaultValue: {}));
      overrides[id] = iconPath;
      await box.put('presetIconOverrides', overrides);
      
      // リストプロバイダーを無効化して再生成を促す
      ref.invalidate(characterListProvider);
      
      // アクティブキャラなら今の状態を更新
      if (state.id == id) {
        state = state.copyWith(iconPath: iconPath);
      }
    }
  }
}

@riverpod
List<Character> characterList(CharacterListRef ref) {
  // 変更を監視
  ref.watch(characterRepositoryProvider);
  final customList = ref.watch(customCharactersNotifierProvider);
  final box = Hive.box('settingsBox');
  final Map<dynamic, dynamic> overrides = box.get('presetIconOverrides', defaultValue: {});

  final allChars = [...Character.presets, ...customList];
  
  // プリセットのアイコンをオーバーライド
  return allChars.map((char) {
    if (overrides.containsKey(char.id)) {
      return char.copyWith(iconPath: overrides[char.id] as String);
    }
    return char;
  }).toList();
}
