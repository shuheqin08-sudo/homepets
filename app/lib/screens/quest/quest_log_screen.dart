import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';

class _AppColors {
  static const primary = Color(0xFF006B1B);
  static const primaryContainer = Color(0xFF91F78E);
  static const onPrimary = Color(0xFFD1FFC8);
  static const secondary = Color(0xFF755700);
  static const secondaryContainer = Color(0xFFFFCA4D);
  static const background = Color(0xFFFDF6E3);
  static const surfaceContainer = Color(0xFFEFE8D2);
  static const onSurface = Color(0xFF322F22);
  static const onSurfaceVariant = Color(0xFF5F5B4D);
}

class QuestLogScreen extends ConsumerStatefulWidget {
  const QuestLogScreen({super.key});

  @override
  ConsumerState<QuestLogScreen> createState() => _QuestLogScreenState();
}

class _QuestLogScreenState extends ConsumerState<QuestLogScreen> {
  List<Map<String, dynamic>> _questLogs = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadQuestLogs();
  }

  Future<void> _loadQuestLogs() async {
    final user = ref.read(authProvider).user;
    if (user?.familyId == null) return;
    setState(() => _loading = true);
    try {
      final dio = ref.read(apiClientProvider).dio;
      final response = await dio.get('/api/families/${user!.familyId}/quest-logs');
      setState(() {
        _questLogs = (response.data as List).cast<Map<String, dynamic>>();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('加载日志失败: $e')),
        );
      }
    } finally {
      setState(() => _loading = false);
    }
  }

  Map<String, List<Map<String, dynamic>>> _groupByDate() {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final log in _questLogs) {
      final completedAt = log['completed_at'] as String? ?? '';
      if (completedAt.isEmpty) continue;
      final date = DateTime.tryParse(completedAt);
      if (date == null) continue;
      final dateKey = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      grouped.putIfAbsent(dateKey, () => []);
      grouped[dateKey]!.add(log);
    }
    return grouped;
  }

  String _formatTime(String dateTimeString) {
    final date = DateTime.tryParse(dateTimeString);
    if (date == null) return '';
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _formatDateHeader(String dateKey) {
    final date = DateTime.tryParse(dateKey);
    if (date == null) return dateKey;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final dateOnly = DateTime(date.year, date.month, date.day);

    if (dateOnly == today) {
      return '今天';
    } else if (dateOnly == yesterday) {
      return '昨天';
    } else {
      return '${date.month}月${date.day}日';
    }
  }

  Widget _buildQuestLogItem(Map<String, dynamic> log) {
    final title = log['title'] as String? ?? '未知任务';
    final experience = log['experience'] as int? ?? 0;
    final completedAt = log['completed_at'] as String? ?? '';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // 粘土风格的图标背景
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _AppColors.primaryContainer,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Center(
              child: Text('✅', style: TextStyle(fontSize: 24)),
            ),
          ),
          const SizedBox(width: 16),
          // 任务信息
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: _AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '完成时间: ${_formatTime(completedAt)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: _AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          // 经验值显示
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _AppColors.secondaryContainer,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Text(
              '+$experience XP',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: _AppColors.secondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateHeader(String dateKey) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _AppColors.primary,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              _formatDateHeader(dateKey),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: _AppColors.onPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 1,
              color: _AppColors.onSurfaceVariant.withValues(alpha: 0.3),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final isLoggedIn = authState.isAuthenticated;

    if (!isLoggedIn) {
      return Scaffold(
        backgroundColor: _AppColors.background,
        appBar: AppBar(
          title: const Text('任务日志'),
          backgroundColor: _AppColors.primary,
          foregroundColor: _AppColors.onPrimary,
        ),
        body: const Center(
          child: Text('请先登录以查看任务日志'),
        ),
      );
    }

    if (user?.familyId == null) {
      return Scaffold(
        backgroundColor: _AppColors.background,
        appBar: AppBar(
          title: const Text('任务日志'),
          backgroundColor: _AppColors.primary,
          foregroundColor: _AppColors.onPrimary,
        ),
        body: const Center(
          child: Text('请先加入家庭组以查看任务日志'),
        ),
      );
    }

    final groupedLogs = _groupByDate();
    final dateKeys = groupedLogs.keys.toList()..sort((a, b) => b.compareTo(a));

    return Scaffold(
      backgroundColor: _AppColors.background,
      appBar: AppBar(
        title: const Text('📋 任务日志'),
        backgroundColor: _AppColors.primary,
        foregroundColor: _AppColors.onPrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadQuestLogs,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _questLogs.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          color: _AppColors.surfaceContainer,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: Text('📋', style: TextStyle(fontSize: 48)),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        '暂无任务日志',
                        style: TextStyle(
                          fontSize: 18,
                          color: _AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '完成任务后，日志会显示在这里',
                        style: TextStyle(
                          color: _AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: dateKeys.length,
                  itemBuilder: (context, index) {
                    final dateKey = dateKeys[index];
                    final logs = groupedLogs[dateKey]!;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildDateHeader(dateKey),
                        ...logs.map((log) => _buildQuestLogItem(log)),
                      ],
                    );
                  },
                ),
    );
  }
}