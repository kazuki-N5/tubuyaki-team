// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'character.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class CharacterAdapter extends TypeAdapter<_$CharacterImpl> {
  @override
  final int typeId = 2;

  @override
  _$CharacterImpl read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return _$CharacterImpl(
      id: fields[0] as String,
      name: fields[1] as String,
      tone: fields[2] as String,
      personality: fields[3] as String,
      type: fields[4] as String,
      imageAssetPath: fields[5] as String?,
      iconPath: fields[6] as String?,
      relationship: fields[7] as String?,
      tags: (fields[8] as List?)?.cast<String>(),
    );
  }

  @override
  void write(BinaryWriter writer, _$CharacterImpl obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.tone)
      ..writeByte(3)
      ..write(obj.personality)
      ..writeByte(4)
      ..write(obj.type)
      ..writeByte(5)
      ..write(obj.imageAssetPath)
      ..writeByte(6)
      ..write(obj.iconPath)
      ..writeByte(7)
      ..write(obj.relationship)
      ..writeByte(8)
      ..write(obj.tags);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CharacterAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$CharacterImpl _$$CharacterImplFromJson(Map<String, dynamic> json) =>
    _$CharacterImpl(
      id: json['id'] as String,
      name: json['name'] as String,
      tone: json['tone'] as String,
      personality: json['personality'] as String,
      type: json['type'] as String,
      imageAssetPath: json['imageAssetPath'] as String?,
      iconPath: json['iconPath'] as String?,
      relationship: json['relationship'] as String?,
      tags: (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList(),
    );

Map<String, dynamic> _$$CharacterImplToJson(_$CharacterImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'tone': instance.tone,
      'personality': instance.personality,
      'type': instance.type,
      'imageAssetPath': instance.imageAssetPath,
      'iconPath': instance.iconPath,
      'relationship': instance.relationship,
      'tags': instance.tags,
    };
