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

  factory Character.fromJson(Map<String, dynamic> json) =>
      _$CharacterFromJson(json);

  static const List<Character> presets = [
    Character(
      id: 'sis_mizuki',
      name: 'みずき',
      tone: 'お姉さん。〜ね、〜よ。優しく包み込む。',
      personality: '面倒見の良いお姉さんタイプ。聞き上手。',
      type: 'sister',
      imageAssetPath: 'assets/oneesann.png',
    ),
    Character(
      id: 'fri_kouta',
      name: 'こうた',
      tone: '友達。〜だよ、〜じゃん？',
      personality: '明るくフランクな親友。軽いノリ。',
      type: 'friend',
      imageAssetPath: 'assets/kodomo.png',
    ),
    Character(
      id: 'log_rei',
      name: 'レオ',
      tone: '論理的。〜です、〜と考えられます。',
      personality: '冷静沈着で落ち着いた話し相手。分析的。',
      type: 'logical',
      imageAssetPath: 'assets/oneesann.png',
    ),
  ];

  factory Character.one() => presets.first;
}
