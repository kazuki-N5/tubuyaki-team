import 'package:hive_flutter/hive_flutter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../domain/mutter.dart';

part 'mutter_repository.g.dart';

@riverpod
class MutterRepository extends _$MutterRepository {
  @override
  List<Mutter> build() {
    // すでにmain.dartで開いているBoxを取得
    final box = Hive.box<Mutter>('mutterBox');
    return box.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  /// つぶやきを追加する
  void addMutter(String content) {
    final box = Hive.box<Mutter>('mutterBox');
    final mutter = Mutter(
      id: DateTime.now().toIso8601String(),
      content: content,
      createdAt: DateTime.now(),
    );
    box.put(mutter.id, mutter);
    // stateを更新してUIに通知
    state = box.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  /// 特定の日付のつぶやきを取得する（簡易フィルタ）
  List<Mutter> getMuttersByDate(DateTime date) {
    return state.where((m) => 
      m.createdAt.year == date.year &&
      m.createdAt.month == date.month &&
      m.createdAt.day == date.day
    ).toList();
  }
}
