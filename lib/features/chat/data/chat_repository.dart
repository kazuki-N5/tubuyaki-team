import 'package:hive_flutter/hive_flutter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../domain/chat_message.dart';

part 'chat_repository.g.dart';

@riverpod
class ChatRepository extends _$ChatRepository {
  @override
  List<ChatMessage> build() {
    final box = Hive.box<ChatMessage>('chatBox');
    return box.values.toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  /// メッセージを追加する
  void addMessage(String text, bool isFromUser) {
    final box = Hive.box<ChatMessage>('chatBox');
    final message = ChatMessage(
      text: text,
      createdAt: DateTime.now(),
      isFromUser: isFromUser,
    );
    box.add(message);
    state = box.values.toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  /// 履歴をクリアする（リセット機能など）
  void clearHistory() {
    final box = Hive.box<ChatMessage>('chatBox');
    box.clear();
    state = [];
  }
}
