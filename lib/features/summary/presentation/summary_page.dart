import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tubuyaki/core/ai/summary_ai_service.dart';
import '../data/summary_repository.dart';
import '../domain/daily_summary.dart';

class SummaryPage extends ConsumerWidget {
  const SummaryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaries = ref.watch(summaryRepositoryProvider);
    final today = DateTime.now();
    final todayStr = DateFormat('yyyy-MM-dd').format(today);
    
    // 今日のまとめを探す
    final summary = summaries.cast<DailySummary?>().firstWhere(
      (s) => s != null && DateFormat('yyyy-MM-dd').format(s.date) == todayStr,
      orElse: () => null,
    );
    
    final isLoading = ref.watch(summaryServiceProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('今日の手紙', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: summary == null
          ? Padding(
              padding: const EdgeInsets.only(bottom: 110), // 広告・ナビゲーション分を考慮
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: _buildEmptyState(context, ref, isLoading, isDark),
                ),
              ),
            )
          : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 110), // 広告(50) + ナビゲーション(~60)
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildSummaryContent(context, summary, isDark),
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
    final now = DateTime.now();
    final targetHour = 20; // 20:00 (8 PM)
    final targetTime = DateTime(now.year, now.month, now.day, targetHour);
    final isAllowed = now.isAfter(targetTime);

    // Calculate hours remaining (rounded up)
    final diff = targetTime.difference(now);
    final hoursRemaining = (diff.inMinutes / 60).ceil();

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.mark_email_unread_outlined,
          size: 80,
          color: (isDark ? Colors.white : Colors.black).withOpacity(0.2),
        ),
        const SizedBox(height: 24),
        Text('今日一日のつぶやきをまとめませんか？', 
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, color: isDark ? Colors.white70 : Colors.black54)),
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
            icon: const Icon(Icons.auto_awesome),
            label: const Text('まとめを作成する'),
            style: ElevatedButton.styleFrom(
              backgroundColor: isDark ? Colors.white : Colors.black,
              foregroundColor: isDark ? Colors.black : Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              elevation: (isAllowed && !isLoading) ? 2 : 0,
            ),
          ),
        ),
        if (!isAllowed) ...[
          const SizedBox(height: 12),
          Text(
            'あと $hoursRemaining 時間後に押せます',
            style: TextStyle(
              fontSize: 12,
              color: isDark ? Colors.white38 : Colors.black38,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSummaryContent(BuildContext context, DailySummary summary, bool isDark) {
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

        // 手書き風の手紙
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
            children: [
              Text(
                summary.content,
                style: TextStyle(
                  fontSize: 15, 
                  height: 1.8, 
                  color: isDark ? Colors.white.withOpacity(0.9) : Colors.black87,
                  fontFamily: 'NotoSansJP', // フォントがある場合
                ),
              ),
              const SizedBox(height: 20),
              Divider(height: 30, color: isDark ? Colors.white10 : Colors.black12),
              
              // 感情グラフ
              Text('今日のあなたの感情', 
                style: TextStyle(
                  fontSize: 13, 
                  fontWeight: FontWeight.bold, 
                  color: isDark ? Colors.white38 : Colors.black54
                )),
              const SizedBox(height: 16),
              _buildEmotionChart(summary.emotionScores, isDark),
            ],
          ),
        ),

        const SizedBox(height: 32),
        
        // 再生成ボタン
        Center(
          child: TextButton.icon(
            onPressed: () async {
              // ... generate new one
            },
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('新しく書き直してもらう', style: TextStyle(fontSize: 12)),
            style: TextButton.styleFrom(foregroundColor: isDark ? Colors.white24 : Colors.grey),
          ),
        ),
      ],
    );
  }

  Widget _buildEmotionChart(Map<String, double> scores, bool isDark) {
    final Map<String, Color> emotionColors = {
      'happy': Colors.grey,
      'sad': isDark ? Colors.blueAccent.shade100 : Colors.blueAccent,
      'angry': Colors.redAccent,
      'calm': isDark ? Colors.tealAccent.shade400 : Colors.tealAccent.shade700,
    };
    
    final Map<String, String> emotionLabels = {
      'happy': '喜び',
      'sad': '悲しみ',
      'angry': '怒り',
      'calm': '穏やか',
    };

    return Column(
      children: scores.entries.map((entry) {
        final color = emotionColors[entry.key] ?? Colors.grey;
        final label = emotionLabels[entry.key] ?? entry.key;
        final score = entry.value;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0),
          child: Row(
            children: [
              SizedBox(
                width: 50, 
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
                      widthFactor: score.clamp(0.0, 1.0),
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
                width: 30, 
                child: Text('${(score * 100).toInt()}%', 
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
