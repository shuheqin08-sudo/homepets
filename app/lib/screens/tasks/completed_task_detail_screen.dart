import 'package:flutter/material.dart';

class CompletedTaskDetailScreen extends StatelessWidget {
  const CompletedTaskDetailScreen({super.key, required this.log});

  final Map<String, dynamic> log;

  String _formatDateTime(dynamic value) {
    final date = DateTime.tryParse((value ?? '').toString());
    if (date == null) {
      return '\u6682\u65e0\u8bb0\u5f55';
    }
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  int _asInt(dynamic value, {int fallback = 0}) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse('$value') ?? fallback;
  }

  @override
  Widget build(BuildContext context) {
    final taskType = (log['task_type'] ?? 'daily').toString();
    final title = (log['title'] ?? '\u672a\u547d\u540d\u4efb\u52a1').toString();
    final description = (log['description'] ?? '').toString();
    final points = _asInt(log['points']);
    final memberNickname = (log['member_nickname'] ?? '').toString();
    final completedAt = _formatDateTime(log['completed_at']);
    final isTaskActive = log['is_task_active'] == true;
    final timeLimit = log['time_limit_minutes'];

    final color = switch (taskType) {
      'limited' => const Color(0xFF1E78D7),
      'challenge' => const Color(0xFFA37509),
      _ => const Color(0xFF0A7C27),
    };
    final typeLabel = switch (taskType) {
      'limited' => '\u9650\u65f6\u4efb\u52a1',
      'challenge' => '\u6311\u6218\u4efb\u52a1',
      _ => '\u65e5\u5e38\u4efb\u52a1',
    };

    Widget infoTile(String label, String value) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF0E6CF),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFDDD1B5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF7D7057),
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                fontSize: 15,
                color: Color(0xFF3C2E17),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF6EFD9),
      appBar: AppBar(
        title: const Text('\u5b8c\u6210\u8be6\u60c5'),
        backgroundColor: const Color(0xFFF6EFD9),
        surfaceTintColor: const Color(0xFFF6EFD9),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                typeLabel,
                style: TextStyle(color: color, fontWeight: FontWeight.w800),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: Color(0xFF3C2E17),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            description.isEmpty
                ? '\u8fd9\u4e2a\u5b8c\u6210\u8bb0\u5f55\u6ca1\u6709\u989d\u5916\u63cf\u8ff0\u3002'
                : description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: Color(0xFF7D7057),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFFF0E6CF),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFDDD1B5)),
            ),
            child: Column(
              children: [
                const Text(
                  '\u5956\u52b1\u79ef\u5206',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF7D7057),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${points >= 0 ? '+' : ''}$points',
                  style: TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.w900,
                    color: points >= 0
                        ? const Color(0xFF0A7C27)
                        : const Color(0xFFB44935),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          infoTile('\u5b8c\u6210\u65f6\u95f4', completedAt),
          const SizedBox(height: 10),
          infoTile(
            '\u5b8c\u6210\u6210\u5458',
            memberNickname.isEmpty
                ? '\u5bb6\u5ead\u6210\u5458'
                : memberNickname,
          ),
          if (timeLimit != null) ...[
            const SizedBox(height: 10),
            infoTile('\u4efb\u52a1\u9650\u65f6', '$timeLimit \u5206\u949f'),
          ],
          const SizedBox(height: 10),
          infoTile(
            '\u4efb\u52a1\u72b6\u6001',
            isTaskActive
                ? '\u4efb\u52a1\u4ecd\u5728\u6d3b\u52a8\u4e2d'
                : '\u4efb\u52a1\u5df2\u5220\u9664\uff0c\u4f46\u5386\u53f2\u8bb0\u5f55\u5df2\u4fdd\u7559',
          ),
        ],
      ),
    );
  }
}
