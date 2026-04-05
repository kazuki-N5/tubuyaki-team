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
class PresetIconOverrides extends _$PresetIconOverrides {
  @override
  Map<String, String> build() {
    final box = Hive.box('settingsBox');
    final Map<dynamic, dynamic> raw = box.get('presetIconOverrides', defaultValue: {});
    return Map<String, String>.from(raw);
  }

  Future<void> update(String id, String iconPath) async {
    final box = Hive.box('settingsBox');
    final newState = {...state, id: iconPath};
    await box.put('presetIconOverrides', newState);
    state = newState;
  }
}

@riverpod
class CharacterRepository extends _$CharacterRepository {
  @override
  Character build() {
    final box = Hive.box('settingsBox');
    final String? activeId = box.get('activeCharacterId');
    // オーバーライドとカスタムリストの両方を監視
    final overrides = ref.watch(presetIconOverridesProvider);
    final customList = ref.watch(customCharactersNotifierProvider);
    
    // 全キャラクターリストを取得
    final allChars = _getMergedCharacterList(customList, overrides);

    if (activeId == null) {
      return allChars.first;
    } else {
      return allChars.firstWhere(
        (c) => c.id == activeId,
        orElse: () => allChars.first,
      );
    }
  }

  /// プリセットとカスタムをマージし、オーバーライドを適用したリストを返す（内部用）
  List<Character> _getMergedCharacterList(List<Character> customList, Map<String, String> overrides) {
    // プリセットのうち、カスタムリストに同名IDがないものだけをベースにする
    final customIds = customList.map((c) => c.id).toSet();
    final basePresets = Character.presets.where((p) => !customIds.contains(p.id)).toList();
    
    final all = [...basePresets, ...customList];
    
    return all.map((char) {
      if (overrides.containsKey(char.id)) {
        return char.copyWith(iconPath: overrides[char.id]);
      }
      return char;
    }).toList();
  }

  void switchCharacter(Character character) {
    final box = Hive.box('settingsBox');
    box.put('activeCharacterId', character.id);
    state = character; // 状態を更新
  }

  /// キャラクターのアイコンを更新（プリセット・カスタム両対応）
  Future<void> updateIcon(String id, String iconPath) async {
    final customList = ref.read(customCharactersNotifierProvider);
    final isCustom = customList.any((c) => c.id == id);

    if (isCustom) {
      await ref.read(customCharactersNotifierProvider.notifier).updateIcon(id, iconPath);
    } else {
      await ref.read(presetIconOverridesProvider.notifier).update(id, iconPath);
    }
    
    // アイコン更新後、現在のアクティブキャラであれば再取得して反映
    // build() が overrides を watch しているので本来自動で再構築されるが、
    // 即時性を高めるために現在の state を手動更新または invalidate する。
    if (state.id == id) {
      ref.invalidateSelf();
    }
  }
}

@riverpod
List<Character> characterList(CharacterListRef ref) {
  // 依存関係を明示
  ref.watch(characterRepositoryProvider);
  final customList = ref.watch(customCharactersNotifierProvider);
  final overrides = ref.watch(presetIconOverridesProvider);

  final customIds = customList.map((c) => c.id).toSet();
  final basePresets = Character.presets.where((p) => !customIds.contains(p.id)).toList();
  
  final allChars = [...basePresets, ...customList];
  
  return allChars.map((char) {
    if (overrides.containsKey(char.id)) {
      return char.copyWith(iconPath: overrides[char.id]);
    }
    return char;
  }).toList();
}
