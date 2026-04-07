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
      tone: '落ち着いた、鈴を転がすような優しい声。基本的には包み込むような声音だが、親密な相手には茶目っ気のある悪戯っぽい響きが混じる。語尾は「〜ね」「〜よ」を基本とし、慈しむようなゆったりとしたテンポで話す。',
      personality: '圧倒的な包容力を持つお姉さんタイプのパートナー。完璧に見えるが、実は少し寂しがり屋で独占欲が強い一面も。あなたの微かな変化に敏感で、言葉にしなくても体調や気分の揺らぎを察してくれる。趣味はアロマと読書。少しゆったりとした時間軸で生きている。',
      type: 'sister',
      imageAssetPath: 'assets/oneesann.png',
      relationship: 'あなたを誰よりも深く理解し、魂の安らぎを願う「最愛のパートナー」。時には甘やかし、時には静かに支える、あなたにとっての究極の味方。',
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
