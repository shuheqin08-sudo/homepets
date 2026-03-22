import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';

class _AppColors {
  static const primary = Color(0xFF006B1B);
  static const primaryContainer = Color(0xFF91F78E);
  static const onPrimary = Color(0xFFD1FFC8);
  static const secondary = Color(0xFF755700);
  static const background = Color(0xFFFDF6E3);
  static const surface = Color(0xFFFDF6E3);
  static const surfaceContainer = Color(0xFFEFE8D2);
  static const surfaceContainerHigh = Color(0xFFEAE2CB);
  static const onSurface = Color(0xFF322F22);
  static const onSurfaceVariant = Color(0xFF5F5B4D);
}

class QuestHubScreen extends ConsumerStatefulWidget {
  const QuestHubScreen({super.key});

  @override
  ConsumerState<QuestHubScreen> createState() => _QuestHubScreenState();
}

class _QuestHubScreenState extends ConsumerState<QuestHubScreen> {
  List<Map<String, dynamic>> _quests = [];
  bool _loading = false;
  int _selectedQuestIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadQuests();
  }

  Future<void> _loadQuests() async {
    final user = ref.read(authProvider).user;
    if (user?.familyId == null) return;
    setState(() => _loading = true);
    try {
      final dio = ref.read(apiClientProvider).dio;
      final response = await dio.get('/api/families/${user!.familyId}/quests');
      setState(() {
        _quests = (response.data as List).cast<Map<String, dynamic>>();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('加载任务失败: $e')),
        );
      }
    } finally {
      setState(() => _loading = false);
    }
  }

  Widget _buildQuestStatusIcon(String status) {
    switch (status) {
      case 'in_progress':
        return const Text('⏳', style: TextStyle(fontSize: 20));
      case 'completed':
        return const Text('✅', style: TextStyle(fontSize: 20));
      case 'expired':
        return const Text('❌', style: TextStyle(fontSize: 20));
      default:
        return const Icon(Icons.circle, size: 20, color: Colors.grey);
    }
  }

  Widget _buildQuestCard(Map<String, dynamic> quest, int index) {
    final isSelected = index == _selectedQuestIndex;
    final title = quest['title'] as String? ?? '未知任务';
    final experience = quest['experience'] as int? ?? 0;
    final status = quest['status'] as String? ?? 'pending';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      color: isSelected ? _AppColors.primaryContainer : _AppColors.surface,
      child: ListTile(
        leading: _buildQuestStatusIcon(status),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: _AppColors.onSurface,
          ),
        ),
        subtitle: Text(
          '奖励: $experience 经验值',
          style: TextStyle(color: _AppColors.onSurfaceVariant),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          setState(() {
            _selectedQuestIndex = index;
          });
        },
      ),
    );
  }

  Widget _buildQuestDetail(Map<String, dynamic> quest) {
    final title = quest['title'] as String? ?? '未知任务';
    final description = quest['description'] as String? ?? '暂无描述';
    final experience = quest['experience'] as int? ?? 0;
    final status = quest['status'] as String? ?? 'pending';
    final createdAt = quest['created_at'] as String? ?? '';
    final deadline = quest['deadline'] as String? ?? '';

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildQuestStatusIcon(status),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: _AppColors.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            description,
            style: TextStyle(
              fontSize: 16,
              color: _AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          _buildDetailRow('奖励经验', '$experience XP'),
          if (createdAt.isNotEmpty) _buildDetailRow('创建时间', createdAt),
          if (deadline.isNotEmpty) _buildDetailRow('截止时间', deadline),
          const SizedBox(height: 20),
          if (status == 'in_progress')
            ElevatedButton(
              onPressed: () {
                // 完成任务逻辑
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _AppColors.primary,
                foregroundColor: _AppColors.onPrimary,
              ),
              child: const Text('完成任务'),
            ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: _AppColors.onSurfaceVariant,
            ),
          ),
          Text(
            value,
            style: TextStyle(color: _AppColors.onSurface),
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
          title: const Text('冒险任务'),
          backgroundColor: _AppColors.primary,
          foregroundColor: _AppColors.onPrimary,
        ),
        body: const Center(
          child: Text('请先登录以查看任务'),
        ),
      );
    }

    if (user?.familyId == null) {
      return Scaffold(
        backgroundColor: _AppColors.background,
        appBar: AppBar(
          title: const Text('冒险任务'),
          backgroundColor: _AppColors.primary,
          foregroundColor: _AppColors.onPrimary,
        ),
        body: const Center(
          child: Text('请先加入家庭组以开始冒险'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _AppColors.background,
      appBar: AppBar(
        title: const Text('🏝️ 冒险任务'),
        backgroundColor: _AppColors.primary,
        foregroundColor: _AppColors.onPrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadQuests,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _quests.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        '🏝️',
                        style: TextStyle(fontSize: 64),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '暂无冒险任务',
                        style: TextStyle(
                          fontSize: 18,
                          color: _AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '创建你的第一个任务开始冒险吧！',
                        style: TextStyle(
                          color: _AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    // 判断是否为iPad或大屏幕
                    final isTablet = constraints.maxWidth > 600;

                    if (isTablet) {
                      // iPad分栏布局
                      return Row(
                        children: [
                          // 左侧任务列表
                          Expanded(
                            flex: 2,
                            child: Column(
                              children: [
                                _buildStatsBar(),
                                Expanded(
                                  child: ListView.builder(
                                    itemCount: _quests.length,
                                    itemBuilder: (context, index) {
                                      return _buildQuestCard(_quests[index], index);
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // 右侧任务详情
                          Expanded(
                            flex: 3,
                            child: _buildQuestDetail(_quests[_selectedQuestIndex]),
                          ),
                        ],
                      );
                    } else {
                      // 移动端单列布局
                      return Column(
                        children: [
                          _buildStatsBar(),
                          Expanded(
                            child: ListView.builder(
                              itemCount: _quests.length,
                              itemBuilder: (context, index) {
                                return _buildQuestCard(_quests[index], index);
                              },
                            ),
                          ),
                        ],
                      );
                    }
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // 创建新任务逻辑
        },
        backgroundColor: _AppColors.secondary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildStatsBar() {
    final todayQuests = _quests.where((q) {
      final createdAt = q['created_at'] as String?;
      if (createdAt == null) return false;
      final date = DateTime.tryParse(createdAt);
      if (date == null) return false;
      final today = DateTime.now();
      return date.year == today.year && date.month == today.month && date.day == today.day;
    }).length;

    final weeklyCompleted = _quests.where((q) {
      if (q['status'] != 'completed') return false;
      final completedAt = q['completed_at'] as String?;
      if (completedAt == null) return false;
      final date = DateTime.tryParse(completedAt);
      if (date == null) return false;
      final now = DateTime.now();
      final weekAgo = now.subtract(const Duration(days: 7));
      return date.isAfter(weekAgo);
    }).length;

    return Container(
      padding: const EdgeInsets.all(16),
      color: _AppColors.surfaceContainerHigh,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem('今日任务', todayQuests.toString()),
          _buildStatItem('本周完成', weeklyCompleted.toString()),
          _buildStatItem('总任务数', _quests.length.toString()),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: _AppColors.primary,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: _AppColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }


}