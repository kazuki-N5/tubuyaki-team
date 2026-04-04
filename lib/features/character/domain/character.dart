import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:hive/hive.dart';

part 'character.freezed.dart';
part 'character.g.dart';

@freezed
class Character with _$Character {
  @HiveType(typeId: 2, adapterName: 'CharacterAdapter')
  const factory Character({
    @HiveField(0) required String id,
    @HiveField(1) required String name,
    @HiveField(2) required String tone,
    @HiveField(3) required String personality,
    @HiveField(4) required String type, // sister, friend, logical, custom
    @HiveField(5) String? imageAssetPath,
    @HiveField(6) String? iconPath,
    @HiveField(7) String? relationship,
    @HiveField(8) List<String>? tags,
  }) = _Character;

  factory Character.fromJson(Map<String, dynamic> json) => _$CharacterFromJson(json);
}
