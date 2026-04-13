import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tubuyaki/core/ai/summary_ai_service.dart';
import 'package:tubuyaki/core/providers/settings_provider.dart';
import '../data/summary_repository.dart';
import '../domain/daily_summary.dart';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class SummaryPage extends HookConsumerWidget {
  const SummaryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaries = ref.watch(summaryRepositoryProvider);
    final today = DateTime.now();
    final todayStr = DateFormat('yyyy-MM-dd').format(today);

    final summary = summaries.cast<DailySummary?>().firstWhere(
      (s) => s != null && DateFormat('yyyy-MM-dd').format(s.date) == todayStr,
      orElse: () => null,
    );

    final contentController = useTextEditingController(text: summary?.content ?? '');
    final positiveScore = useState(50.0);
    final isEditing = useState(false);
    final lastSummary = useState<DailySummary?>(null);

    // summaryが変わった時にコントローラーとスコアを同期
    useEffect(() {
      if (summary != null && lastSummary.value?.date != summary.date) {
        contentController.text = summary.content;
        positiveScore.value = summary.emotionScores['positive'] ?? 50.0;
        lastSummary.value = summary;
      }
      return null;
    }, [summary?.date]);

    final isLoading = ref.watch(summaryServiceProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    void saveEdits() {
      if (lastSummary.value == null) return;

      final updatedSummary = lastSummary.value!.copyWith(
        content: contentController.text,
        emotionScores: {
          'positive': positiveScore.value,
          'negative': (100.0 - positiveScore.value).clamp(0.0, 100.0),
        },
      );

      ref.read(summaryRepositoryProvider.notifier).saveSummary(updatedSummary);
      isEditing.value = false;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('日記を保存しました')),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('今日の日記', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          if (summary != null && !isEditing.value)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => isEditing.value = true,
            ),
          if (isEditing.value)
            TextButton(
              onPressed: saveEdits,
              child: const Text('保存', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
        ],
      ),
      body: summary == null
          ? Padding(
              padding: const EdgeInsets.only(bottom: 110),
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: _buildEmptyState(context, ref, isLoading, isDark),
                ),
              ),
            )
          : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 110),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                   _buildSummaryContent(context, summary, isDark, isEditing.value, contentController, positiveScore),
                  if (isLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32.0),
                        child: CircularProgressIndicator(color: Colors.grey),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    WidgetRef ref,
    bool isLoading,
    bool isDark,
  ) {
    final settings = ref.watch(notificationSettingsProvider);
    final now = DateTime.now();
    final summaryTime = settings.summaryTime;
    
    // 指定時間以降か、または既に日記が存在する場合（このブランチはnullの場合なので以降のみチェック）
    final isAllowed = now.hour > summaryTime.hour || 
                     (now.hour == summaryTime.hour && now.minute >= summaryTime.minute);
                     
    final timeStr = '${summaryTime.hour.toString().padLeft(2, '0')}:${summaryTime.minute.toString().padLeft(2, '0')}';
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.mark_email_unread_outlined,
          size: 80,
          color: (isDark ? Colors.white : Colors.black).withOpacity(0.2),
        ),
        const SizedBox(height: 24),
        Text(isAllowed ? '今日一日のつぶやきを日記にしませんか？' : 'ふりかえりの予定時刻（$timeStr）になると\n日記を作成できるようになります', 
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, height: 1.5, color: isDark ? Colors.white70 : Colors.black54)),
        const SizedBox(height: 32),
        Opacity(
          opacity: (isAllowed && !isLoading) ? 1.0 : 0.4,
          child: ElevatedButton.icon(
            onPressed: (isAllowed && !isLoading) ? () async {
              try {
                await ref.read(summaryServiceProvider.notifier).generateSummary();
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(e.toString())),
                );
              }
            } : null,
            icon: Icon(isAllowed ? Icons.auto_awesome : Icons.lock_outline),
            label: Text(isAllowed ? '日記を作成する' : '$timeStr に作成可能'),
            style: ElevatedButton.styleFrom(
              backgroundColor: isDark ? Colors.white : Colors.black,
              foregroundColor: isDark ? Colors.black : Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              elevation: (isAllowed && !isLoading) ? 2 : 0,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryContent(
    BuildContext context, 
    DailySummary summary, 
    bool isDark,
    bool isEditing,
    TextEditingController contentController,
    ValueNotifier<double> positiveScore,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 日付
        Center(
          child: Text(
            DateFormat('yyyy年MM月dd日').format(summary.date),
            style: TextStyle(
              color: isDark ? Colors.white38 : Colors.black54, 
              fontSize: 13, 
              fontWeight: FontWeight.bold
            ),
          ),
        ),
        const SizedBox(height: 20),

        // 分析内容の表示
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDark ? Colors.black : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isEditing)
                TextField(
                  controller: contentController,
                  maxLines: null,
                  style: TextStyle(
                    fontSize: 15, 
                    height: 1.8, 
                    color: isDark ? Colors.white.withOpacity(0.9) : Colors.black87,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: '日記の内容を編集しましょう...',
                  ),
                )
              else
                Text(
                  summary.content,
                  style: TextStyle(
                    fontSize: 15, 
                    height: 1.8, 
                    color: isDark ? Colors.white.withOpacity(0.9) : Colors.black87,
                  ),
                ),
              const SizedBox(height: 20),
              Divider(height: 30, color: isDark ? Colors.white10 : Colors.black12),
              
              // 感情グラフ
              Text(isEditing ? '感情のスコアを調整' : '今日のあなたの感情', 
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13, 
                  fontWeight: FontWeight.bold, 
                  color: isDark ? Colors.white38 : Colors.black54
                )),
              const SizedBox(height: 16),
              
              if (isEditing)
                _buildEmotionEditor(isDark, positiveScore)
              else
                _buildEmotionChart(summary.emotionScores, isDark),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmotionEditor(bool isDark, ValueNotifier<double> positiveScore) {
    final positiveLabel = positiveScore.value.round();
    final negativeLabel = 100 - positiveLabel;
    
    return Column(
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('ポジティブ', style: TextStyle(fontSize: 12)),
            ),
            Text('$positiveLabel%', 
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
        Slider(
          value: positiveScore.value,
          min: 0,
          max: 100,
          divisions: 100,
          activeColor: isDark ? Colors.tealAccent.shade400 : Colors.tealAccent.shade700,
          onChanged: (val) => positiveScore.value = val,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Expanded(
              child: Text('ネガティブ', style: TextStyle(fontSize: 12)),
            ),
            Text('$negativeLabel%', 
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 8),
        Text('スライダーを動かしてポジティブ度を調整できます', 
          style: TextStyle(fontSize: 10, color: isDark ? Colors.white24 : Colors.black26)),
      ],
    );
  }

  Widget _buildEmotionChart(Map<String, double> scores, bool isDark) {
    final Map<String, Color> emotionColors = {
      'positive': isDark ? Colors.tealAccent.shade400 : Colors.tealAccent.shade700,
      'negative': isDark ? Colors.redAccent.shade100 : Colors.redAccent,
    };
    
    final Map<String, String> emotionLabels = {
      'positive': 'ポジティブ',
      'negative': 'ネガティブ',
    };

    // 合計が100になるように調整
    final posScore = (scores['positive'] ?? 50.0).round();
    final negScore = 100 - posScore;
    final displayScores = {
      'positive': posScore.toDouble(),
      'negative': negScore.toDouble(),
    };

    return Column(
      children: displayScores.entries.map((entry) {
        final color = emotionColors[entry.key] ?? Colors.grey;
        final label = emotionLabels[entry.key] ?? entry.key;
        final score = entry.value;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0),
          child: Row(
            children: [
              SizedBox(
                width: 70, 
                child: Text(label, 
                  style: TextStyle(fontSize: 11, color: isDark ? Colors.white38 : Colors.black54)
                )
              ),
              Expanded(
                child: Stack(
                  children: [
                    Container(
                      height: 12,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.withAlpha(30),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    FractionallySizedBox(
                      widthFactor: (score / 100).clamp(0.0, 1.0),
                      child: Container(
                        height: 12,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 35, 
                child: Text('${score.toInt()}%', 
                  style: TextStyle(
                    fontSize: 10, 
                    fontWeight: FontWeight.bold, 
                    color: isDark ? Colors.white38 : Colors.black54
                  )
                )
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
