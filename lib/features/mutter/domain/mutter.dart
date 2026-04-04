import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:hive/hive.dart';

part 'mutter.freezed.dart';
part 'mutter.g.dart';

@freezed
class Mutter with _$Mutter {
  @HiveType(typeId: 0, adapterName: 'MutterAdapter')
  const factory Mutter({
    @HiveField(0) required String id,
    @HiveField(1) required String content,
    @HiveField(2) required DateTime createdAt,
  }) = _Mutter;

  factory Mutter.fromJson(Map<String, dynamic> json) => _$MutterFromJson(json);
}
