import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:hive/hive.dart';

part 'chat_message.freezed.dart';
part 'chat_message.g.dart';

@freezed
class ChatMessage with _$ChatMessage {
  @HiveType(typeId: 1, adapterName: 'ChatMessageAdapter')
  const factory ChatMessage({
    @HiveField(0) required String text,
    @HiveField(1) required DateTime createdAt,
    @HiveField(2) @Default(true) bool isFromUser,
    @HiveField(3) String? characterId,
    @HiveField(4) int? promptTokens,
    @HiveField(5) int? responseTokens,
    @HiveField(6) int? totalTokens,
  }) = _ChatMessage;

  factory ChatMessage.fromJson(Map<String, dynamic> json) =>
      _$ChatMessageFromJson(json);
}
