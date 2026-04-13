import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../ai/ai_service.dart';
import '../services/notification_service.dart';

// テーマ設定のプロバイダー
final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier();
});

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier() : super(ThemeMode.system) {
    _loadTheme();
  }

  void _loadTheme() {
    final box = Hive.box('appSettingsBox');
    final modeIndex = box.get('themeMode', defaultValue: ThemeMode.system.index);
    state = ThemeMode.values[modeIndex];
  }

  void setThemeMode(ThemeMode mode) {
    state = mode;
    final box = Hive.box('appSettingsBox');
    box.put('themeMode', mode.index);
  }
}

// チャットモデル設定のプロバイダー
final chatModelProvider = StateNotifierProvider<ChatModelNotifier, ChatModel>((ref) {
  return ChatModelNotifier();
});

class ChatModelNotifier extends StateNotifier<ChatModel> {
  ChatModelNotifier() : super(ChatModel.deepSeek) {
    _loadModel();
  }

  void _loadModel() {
    final box = Hive.box('appSettingsBox');
    final modelName = box.get('chatModel', defaultValue: ChatModel.deepSeek.name);
    state = ChatModel.values.firstWhere(
      (m) => m.name == modelName,
      orElse: () => ChatModel.deepSeek,
    );
  }

  void setChatModel(ChatModel model) {
    state = model;
    Hive.box('appSettingsBox').put('chatModel', model.name);
  }
}

// 通知設定（ふり返り時間など）のプロバイダー
final notificationSettingsProvider = StateNotifierProvider<NotificationSettingsNotifier, NotificationSettings>((ref) {
  return NotificationSettingsNotifier(ref);
});

class NotificationSettings {
  final bool isEnabled;
  final TimeOfDay summaryTime;

  NotificationSettings({required this.isEnabled, required this.summaryTime});

  NotificationSettings copyWith({bool? isEnabled, TimeOfDay? summaryTime}) {
    return NotificationSettings(
      isEnabled: isEnabled ?? this.isEnabled,
      summaryTime: summaryTime ?? this.summaryTime,
    );
  }
}

class NotificationSettingsNotifier extends StateNotifier<NotificationSettings> {
  final Ref _ref;

  NotificationSettingsNotifier(this._ref)
      : super(NotificationSettings(
          isEnabled: true,
          summaryTime: const TimeOfDay(hour: 22, minute: 0),
        )) {
    _loadSettings();
  }

  void _loadSettings() {
    final box = Hive.box('appSettingsBox');
    final isEnabled = box.get('notifEnabled', defaultValue: true);
    final hour = box.get('notifHour', defaultValue: 22);
    final minute = box.get('notifMinute', defaultValue: 0);

    state = NotificationSettings(
      isEnabled: isEnabled,
      summaryTime: TimeOfDay(hour: hour, minute: minute),
    );

    // 初期読み込み時にも通知を更新
    _updateNotification();
  }

  void setEnabled(bool value) {
    state = state.copyWith(isEnabled: value);
    Hive.box('appSettingsBox').put('notifEnabled', value);
    _updateNotification();
  }

  void setSummaryTime(TimeOfDay time) {
    state = state.copyWith(summaryTime: time);
    final box = Hive.box('appSettingsBox');
    box.put('notifHour', time.hour);
    box.put('notifMinute', time.minute);
    _updateNotification();
  }

  void _updateNotification() {
    final service = _ref.read(notificationServiceProvider);
    if (state.isEnabled) {
      service.requestPermissions();
      service.scheduleDailySummary(state.summaryTime);
    } else {
      service.cancelAll();
    }
  }
}
