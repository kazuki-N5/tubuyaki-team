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
  void addMessage(String text, bool isFromUser) {
    if (text.isEmpty && !isFromUser) {
      // ストリーミング開始用の空メッセージをメモリ上の状態にのみ追加
      final activeCharacter = ref.read(characterRepositoryProvider);
      final message = ChatMessage(
        text: "",
        createdAt: DateTime.now(),
        isFromUser: false,
        characterId: activeCharacter.id,
      );
      state = [...state, message];
      return;
    }

    final activeCharacter = ref.read(characterRepositoryProvider);
    final box = Hive.box<ChatMessage>('chatBox');

    final message = ChatMessage(
      text: text,
      createdAt: DateTime.now(),
      isFromUser: isFromUser,
      characterId: activeCharacter.id, // 現在のキャラIDを記録
    );

    box.add(message);

    // 状態を現在のフィルタリングされたリストで更新
    state = box.values
        .where((m) => m.characterId == activeCharacter.id)
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  /// 最後のメッセージをストリーミング更新する（メモリのみ）
  void updateLastMessageStream(String chunk) {
    if (state.isEmpty) return;

    final lastMessage = state.last;
    if (lastMessage.isFromUser) return;

    final updatedMessage = lastMessage.copyWith(
      text: lastMessage.text + chunk,
    );

    state = [...state.sublist(0, state.length - 1), updatedMessage];
  }

  /// ストリーミングが完了したメッセージを永続化する
  void finalizeLastMessage(String finalText) {
    if (state.isEmpty) return;

    final lastMessage = state.last;
    if (lastMessage.isFromUser) return;

    final activeCharacter = ref.read(characterRepositoryProvider);
    final box = Hive.box<ChatMessage>('chatBox');

    final finalMessage = lastMessage.copyWith(
      text: finalText,
      createdAt: DateTime.now(), // 完了時点の時間にする
    );

    box.add(finalMessage);

    // 永続化されたデータで状態を同期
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
