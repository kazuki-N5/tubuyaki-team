import 'package:hive_flutter/hive_flutter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../domain/chat_message.dart';
import '../../character/data/character_repository.dart';

part 'chat_repository.g.dart';

@riverpod
class ChatRepository extends _$ChatRepository {
  @override
  List<ChatMessage> build() {
    final activeCharacter = ref.watch(characterRepositoryProvider);
    final box = Hive.box<ChatMessage>('chatBox');
    
    // 現在のキャラクタIDに一致するメッセージのみをフィルタリング
    // ※ 既に保存されているIDなしのメッセージは一旦表示しない（必要なら .where((m) => m.characterId == activeCharacter.id || m.characterId == '') 等に調整可能）
    return box.values
        .where((m) => m.characterId == activeCharacter.id)
        .toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  /// メッセージを追加する
  void addMessage(
    String text,
    bool isFromUser, {
    int? promptTokens,
    int? responseTokens,
    int? totalTokens,
  }) {
    final activeCharacter = ref.read(characterRepositoryProvider);
    final box = Hive.box<ChatMessage>('chatBox');

    final message = ChatMessage(
      text: text,
      createdAt: DateTime.now(),
      isFromUser: isFromUser,
      characterId: activeCharacter.id,
      promptTokens: promptTokens,
      responseTokens: responseTokens,
      totalTokens: totalTokens,
    );

    box.add(message);

    // 状態を現在のフィルタリングされたリストで更新
    state = box.values
        .where((m) => m.characterId == activeCharacter.id)
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  /// 履歴をクリアする（リセット機能など）
  void clearHistory() {
    final box = Hive.box<ChatMessage>('chatBox');
    box.clear();
    state = [];
  }
}
