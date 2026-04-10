// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_message.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ChatMessageAdapter extends TypeAdapter<_$ChatMessageImpl> {
  @override
  final int typeId = 1;

  @override
  _$ChatMessageImpl read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return _$ChatMessageImpl(
      text: fields[0] as String,
      createdAt: fields[1] as DateTime,
      isFromUser: fields[2] as bool,
      characterId: fields[3] as String?,
      promptTokens: fields[4] as int?,
      responseTokens: fields[5] as int?,
      totalTokens: fields[6] as int?,
    );
  }

  @override
  void write(BinaryWriter writer, _$ChatMessageImpl obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.text)
      ..writeByte(1)
      ..write(obj.createdAt)
      ..writeByte(2)
      ..write(obj.isFromUser)
      ..writeByte(3)
      ..write(obj.characterId)
      ..writeByte(4)
      ..write(obj.promptTokens)
      ..writeByte(5)
      ..write(obj.responseTokens)
      ..writeByte(6)
      ..write(obj.totalTokens);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChatMessageAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ChatMessageImpl _$$ChatMessageImplFromJson(Map<String, dynamic> json) =>
    _$ChatMessageImpl(
      text: json['text'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      isFromUser: json['isFromUser'] as bool? ?? true,
      characterId: json['characterId'] as String?,
      promptTokens: (json['promptTokens'] as num?)?.toInt(),
      responseTokens: (json['responseTokens'] as num?)?.toInt(),
      totalTokens: (json['totalTokens'] as num?)?.toInt(),
    );

Map<String, dynamic> _$$ChatMessageImplToJson(_$ChatMessageImpl instance) =>
    <String, dynamic>{
      'text': instance.text,
      'createdAt': instance.createdAt.toIso8601String(),
      'isFromUser': instance.isFromUser,
      'characterId': instance.characterId,
      'promptTokens': instance.promptTokens,
      'responseTokens': instance.responseTokens,
      'totalTokens': instance.totalTokens,
    };
