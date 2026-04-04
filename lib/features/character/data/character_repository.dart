import 'dart:io';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../domain/character.dart';

part 'character_repository.g.dart';

@riverpod
class CharacterRepository extends _$CharacterRepository {
  /// 初期プリセットの定義
  static final List<Character> presets = [
    const Character(
      id: 'sis_mizuki',
      name: 'みずき',
      tone: 'お姉さん。〜ね、〜よ。優しく包み込む。',
      personality: '面倒見の良いお姉さんタイプ。聞き上手。',
      type: 'sister',
      imageAssetPath: 'assets/oneesann.png',
    ),
    const Character(
      id: 'fri_kouta',
      name: 'こうた',
      tone: '友達。〜だよ、〜じゃん？',
      personality: '明るくフランクな親友。軽いノリ。',
      type: 'friend',
      imageAssetPath: 'assets/kodomo.png',
    ),
    const Character(
      id: 'log_rei',
      name: 'レオ',
      tone: '論理的。〜です、〜と考えられます。',
      personality: '冷静沈着で落ち着いた話し相手。分析的。',
      type: 'logical',
      imageAssetPath: 'assets/oneesann.png',
    ),
  ];

  @override
  Character build() {
    final box = Hive.box<Character>('settingsBox');
    
    // 現在保存されているキャラクター（キー：'active'）を取得
    final activeChar = box.get('active');
    if (activeChar != null) {
      return activeChar;
    }

    // 初回はデフォルトで「お姉さん」
    return presets.first;
  }

  /// キャラクターを切り替える
  Future<void> switchCharacter(Character char) async {
    final box = Hive.box<Character>('settingsBox');
    await box.put('active', char);
    state = char;
  }

  /// カスタムキャラクターを更新/追加する
  Future<void> updateCustomCharacter(Character customChar) async {
    final box = Hive.box<Character>('settingsBox');
    final customBox = Hive.box<Character>('customCharactersBox');
    
    // IDをキーにして保存
    await customBox.put(customChar.id, customChar);
    
    // もし今このキャラを使っているなら、サーバーのactive状態も更新
    if (state.id == customChar.id) {
      state = customChar;
      await box.put('active', customChar);
    }
    
    // 状態の変化を通知
    ref.invalidateSelf();
  }

  /// キャラクターを削除する
  Future<void> deleteCharacter(String id) async {
    final customBox = Hive.box<Character>('customCharactersBox');
    final char = customBox.get(id);
    if (char != null && char.iconPath != null) {
      try {
        final file = File(char.iconPath!);
        if (file.existsSync()) {
          await file.delete();
        }
      } catch (e) {
        // ファイルの削除ミスは無視
      }
    }
    await customBox.delete(id);

    // もし削除したキャラが現在アクティブなら、デフォルト（プリセット1）に切り替える
    if (state.id == id) {
      switchCharacter(presets.first);
    }

    ref.invalidateSelf();
  }

  /// キャラクターのアイコンを更新する
  Future<void> updateCharacterIcon(String localPath) async {
    state = state.copyWith(iconPath: localPath);
    final box = Hive.box<Character>('settingsBox');
    await box.put('active', state);

    // もしカスタムキャラなら customCharactersBox も更新しておく
    if (state.type == 'custom') {
      final customBox = Hive.box<Character>('customCharactersBox');
      await customBox.put(state.id, state);
    }
  }

  /// 全ての選択可能なリストを取得する
  List<Character> getAllSelectable() {
    final customBox = Hive.box<Character>('customCharactersBox');
    final customs = customBox.values.toList();
    return [...presets, ...customs];
  }
}

// 選択可能なリストをウォッチするためのプロバイダー
@riverpod
List<Character> characterList(CharacterListRef ref) {
  // CharacterRepositoryの変化を監視
  ref.watch(characterRepositoryProvider);
  return ref.read(characterRepositoryProvider.notifier).getAllSelectable();
}
