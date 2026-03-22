import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../home/enhanced_home_screen.dart';
import '../family/family_screen.dart';
import '../profile/profile_screen.dart';

class EnhancedTasksScreen extends ConsumerStatefulWidget {
  const EnhancedTasksScreen({super.key});

  @override
  ConsumerState<EnhancedTasksScreen> createState() =>
      _EnhancedTasksScreenState();
}

class _EnhancedTasksScreenState extends ConsumerState<EnhancedTasksScreen> {
  List<Map<String, dynamic>> _dailyTasks = [];
  List<Map<String, dynamic>> _limitedTasks = [];
  List<Map<String, dynamic>> _challengeTasks = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    final user = ref.read(authProvider).user;
    if (user?.familyId == null) return;
    setState(() => _loading = true);
    try {
      final dio = ref.read(apiClientProvider).dio;
      final tasksResp = await dio.get('/api/families/${user!.familyId}/tasks');
      final tasks = (tasksResp.data as List).cast<Map<String, dynamic>>();

      setState(() {
        _dailyTasks = tasks
            .where((t) => (t['task_type'] ?? 'daily') == 'daily')
            .toList();
        _limitedTasks = tasks
            .where((t) => (t['task_type'] ?? 'daily') == 'limited')
            .toList();
        _challengeTasks = tasks
            .where((t) => (t['task_type'] ?? 'daily') == 'challenge')
            .toList();
      });
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('加载失败: $e')));
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text('任务中心'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: _showCreateTaskDialog,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadTasks,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildHeader(),
                  const SizedBox(height: 16),
                  _buildDailySection(),
                  const SizedBox(height: 16),
                  _buildLimitedSection(),
                  const SizedBox(height: 16),
                  _buildChallengeSection(),
                  const SizedBox(height: 16),
                  _buildPenaltyWarning(),
                  const SizedBox(height: 80),
                ],
              ),
            ),
      bottomNavigationBar: _buildBottomNav(context),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.orange.shade400, Colors.orange.shade300],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '任务中心',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '赚取积分，保持宠物快乐！',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withOpacity(0.9),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('today', '每日任务'),
        const SizedBox(height: 8),
        if (_dailyTasks.isEmpty)
          _buildEmptyTaskCard()
        else
          ..._dailyTasks.map((task) => _buildTaskCard(task, Colors.blue)),
      ],
    );
  }

  Widget _buildLimitedSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('timer', '限时任务'),
        const SizedBox(height: 8),
        if (_limitedTasks.isEmpty)
          _buildEmptyTaskCard()
        else
          ..._limitedTasks.map((task) => _buildTaskCard(task, Colors.red)),
      ],
    );
  }

  Widget _buildChallengeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('trophy', '挑战任务'),
        const SizedBox(height: 8),
        if (_challengeTasks.isEmpty)
          _buildEmptyTaskCard()
        else
          ..._challengeTasks.map((task) => _buildChallengeTaskCard(task)),
      ],
    );
  }

  Widget _buildSectionHeader(String icon, String title) {
    return Row(
      children: [
        Icon(
          icon == 'today'
              ? Icons.today
              : icon == 'timer'
              ? Icons.timer
              : Icons.emoji_events,
          color: Colors.orange,
          size: 20,
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildTaskCard(Map<String, dynamic> task, Color color) {
    final points = task['points'] as int;
    final timeLimit = task['time_limit_minutes'];

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(_getTaskIcon(task['title'] ?? ''), color: color),
        ),
        title: Text(task['title'] ?? '任务'),
        subtitle: Row(
          children: [
            Text(
              '${points >= 0 ? '+' : ''}$points 积分',
              style: TextStyle(
                color: points >= 0 ? Colors.green : Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (timeLimit != null) ...[
              const SizedBox(width: 8),
              Text(
                '⏰ ${timeLimit}分钟',
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              ),
            ],
          ],
        ),
        trailing: ElevatedButton(
          onPressed: () => _completeTask(task['id']),
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text('完成'),
        ),
      ),
    );
  }

  Widget _buildChallengeTaskCard(Map<String, dynamic> task) {
    final points = task['points'] as int;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.menu_book, color: Colors.purple[700]),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    task['title'] ?? '挑战任务',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '完成后解锁"图书馆猫头鹰"宠物配件！',
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Text('进度', style: TextStyle(fontSize: 12)),
                const Spacer(),
                Text(
                  '3/5',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.purple[700],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: 0.6,
                minHeight: 8,
                backgroundColor: Colors.grey[200],
                valueColor: AlwaysStoppedAnimation(Colors.purple[700]),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.add, size: 16, color: Colors.amber),
                      Text(
                        '$points 金币',
                        style: const TextStyle(
                          color: Colors.amber,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: () => _updateChallenge(task['id']),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('更新'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyTaskCard() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: const Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: Text(
            '暂无任务\n点击右上角 + 创建新任务',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ),
      ),
    );
  }

  Widget _buildPenaltyWarning() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber[200]!),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber, color: Colors.amber[700]),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '继续加油！',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.amber[900],
                  ),
                ),
                Text(
                  '未完成的日常任务将在睡前扣除5积分',
                  style: TextStyle(fontSize: 12, color: Colors.amber[800]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                icon: Icons.pets,
                label: '首页',
                onTap: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const EnhancedHomeScreen()),
                ),
              ),
              _NavItem(
                icon: Icons.assignment,
                label: '任务',
                isActive: true,
                onTap: () {},
              ),
              _NavItem(icon: Icons.redeem, label: '商店', onTap: () {}),
              _NavItem(
                icon: Icons.group,
                label: '家庭',
                onTap: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const FamilyScreen()),
                ),
              ),
              _NavItem(
                icon: Icons.person,
                label: '我的',
                onTap: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getTaskIcon(String title) {
    if (title.contains('刷牙') || title.contains('brush')) return Icons.brush;
    if (title.contains('床') || title.contains('bed')) return Icons.bed;
    if (title.contains('衣服') || title.contains('laundry'))
      return Icons.local_laundry_service;
    if (title.contains('读') || title.contains('book')) return Icons.menu_book;
    if (title.contains('饭') || title.contains('breakfast'))
      return Icons.restaurant;
    if (title.contains('水') || title.contains('water')) return Icons.water_drop;
    if (title.contains('照片') || title.contains('photo'))
      return Icons.photo_camera;
    if (title.contains('运动') || title.contains('play'))
      return Icons.fitness_center;
    return Icons.check_circle;
  }

  Future<void> _completeTask(int taskId) async {
    try {
      final dio = ref.read(apiClientProvider).dio;
      final user = ref.read(authProvider).user;
      await dio.post(
        '/api/tasks/$taskId/completions',
        data: {'member_id': user!.id},
      );
      await _loadTasks();
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('完成成功！')));
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('提交失败: $e')));
    }
  }

  Future<void> _updateChallenge(int taskId) async {
    // Update challenge progress
  }

  Future<void> _showCreateTaskDialog() async {
    final isAdmin = ref.read(authProvider).user?.isAdmin == true;
    if (!isAdmin) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('只有管理员可以创建任务')));
      return;
    }

    String selectedType = 'daily';
    final titleCtrl = TextEditingController();
    final pointsCtrl = TextEditingController(text: '10');
    final timeLimitCtrl = TextEditingController(text: '30');

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('创建任务'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('📋 日常'),
                      selected: selectedType == 'daily',
                      onSelected: (_) =>
                          setDialogState(() => selectedType = 'daily'),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('⏰ 限时'),
                      selected: selectedType == 'limited',
                      onSelected: (_) =>
                          setDialogState(() => selectedType = 'limited'),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('🏆 挑战'),
                      selected: selectedType == 'challenge',
                      onSelected: (_) =>
                          setDialogState(() => selectedType = 'challenge'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: '任务名称',
                  hintText: '如：打扫房间',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: pointsCtrl,
                decoration: const InputDecoration(
                  labelText: '积分（负数为减分）',
                  hintText: '如：-10',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
              if (selectedType == 'limited') ...[
                const SizedBox(height: 8),
                TextField(
                  controller: timeLimitCtrl,
                  decoration: const InputDecoration(
                    labelText: '限时（分钟）',
                    hintText: '如：30',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, {
                'title': titleCtrl.text,
                'points': int.tryParse(pointsCtrl.text) ?? 10,
                'task_type': selectedType,
                'time_limit_minutes': selectedType == 'limited'
                    ? int.tryParse(timeLimitCtrl.text)
                    : null,
              }),
              child: const Text('创建'),
            ),
          ],
        ),
      ),
    );

    if (result == null || (result['title'] as String).isEmpty) return;

    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.post('/api/tasks', data: result);
      await _loadTasks();
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('创建失败: $e')));
    }
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    this.isActive = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isActive ? Colors.orange : Colors.grey, size: 24),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: isActive ? Colors.orange : Colors.grey,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
