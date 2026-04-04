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
  void switchCharacter(Character char) {
    final box = Hive.box<Character>('settingsBox');
    box.put('active', char);
    state = char;
  }

  /// カスタムキャラクターを更新する
  void updateCustomCharacter(Character customChar) {
    final box = Hive.box<Character>('settingsBox');
    box.put('custom', customChar);
    
    // もし今カスタムを使ってたなら、stateも更新
    if (state.id == customChar.id || state.type == 'custom') {
      state = customChar;
      box.put('active', customChar);
    } else {
      // 状態を強制的に再通知してリストの更新を知らせる
      ref.invalidateSelf();
    }
  }

  /// キャラクターのアイコンを更新する
  void updateCharacterIcon(String localPath) {
    // iconPathに保存し、元のimageAssetPathはそのまま残す
    state = state.copyWith(iconPath: localPath);
    final box = Hive.box<Character>('settingsBox');
    box.put('active', state);

    // もしカスタムキャラなら 'custom' も更新しておく
    if (state.type == 'custom') {
      box.put('custom', state);
    }
  }

  /// 全ての選択可能なリストを取得する
  List<Character> getAllSelectable() {
    final box = Hive.box<Character>('settingsBox');
    final custom = box.get('custom');
    return [...presets, if (custom != null) custom];
  }
}

// 選択可能なリストをウォッチするためのプロバイダー
@riverpod
List<Character> characterList(CharacterListRef ref) {
  // CharacterRepositoryの変化を監視
  ref.watch(characterRepositoryProvider);
  return ref.read(characterRepositoryProvider.notifier).getAllSelectable();
}
