import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../models/pet.dart';
import '../pet/pet_detail_screen.dart';
import 'task_detail_screen.dart';

class _AppColors {
  static const primary = Color(0xFF006B1B);
  static const primaryContainer = Color(0xFF91F78E);
  static const onPrimary = Color(0xFFD1FFC8);
  static const secondary = Color(0xFF755700);
  static const secondaryContainer = Color(0xFFFFCA4D);
  static const tertiary = Color(0xFF005E9F);
  static const tertiaryContainer = Color(0xFF70B5FF);
  static const background = Color(0xFFFDF6E3);
  static const surface = Color(0xFFFDF6E3);
  static const surfaceContainer = Color(0xFFEFE8D2);
  static const surfaceContainerHigh = Color(0xFFEAE2CB);
  static const onSurface = Color(0xFF322F22);
  static const onSurfaceVariant = Color(0xFF5F5B4D);
}

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  List<Map<String, dynamic>> _tasks = [];
  List<Map<String, dynamic>> _members = [];
  bool _loading = false;
  int _todayCompleted = 0;
  int _weekCompleted = 0;

  final _taskTypes = [
    {'key': 'daily', 'label': '日常任务', 'icon': '📋'},
    {'key': 'limited', 'label': '限时任务', 'icon': '⏰'},
    {'key': 'challenge', 'label': '挑战任务', 'icon': '🏆'},
  ];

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
      final membersResp = await dio.get('/api/families/${user.familyId}/members');
      setState(() {
        _tasks = (tasksResp.data as List).cast<Map<String, dynamic>>();
        _members = (membersResp.data as List).cast<Map<String, dynamic>>();
        // 计算统计数据
        _todayCompleted = _tasks.where((t) => t['completed_today'] == true).length;
        _weekCompleted = _tasks.where((t) => t['completed_this_week'] == true).length;
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('加载失败: $e')));
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _createTask() async {
    String selectedType = 'daily';
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) {
        final titleCtrl = TextEditingController();
        final pointsCtrl = TextEditingController(text: '10');
        final timeLimitCtrl = TextEditingController(text: '30');
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('创建任务'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: _taskTypes.map((t) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: ChoiceChip(
                        label: Text('${t['icon']} ${t['label']}', style: const TextStyle(fontSize: 11)),
                        selected: selectedType == t['key'],
                        onSelected: (_) => setDialogState(() => selectedType = t['key'] as String),
                      ),
                    ),
                  )).toList(),
                ),
                const SizedBox(height: 8),
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: '任务名称', hintText: '如：打扫房间')),
                const SizedBox(height: 8),
                TextField(controller: pointsCtrl, decoration: const InputDecoration(labelText: '积分（负数为减分）', hintText: '如：-10'), keyboardType: TextInputType.number),
                if (selectedType == 'limited') ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: timeLimitCtrl,
                    decoration: const InputDecoration(labelText: '限时（分钟）', hintText: '如：30'),
                    keyboardType: TextInputType.number,
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
              TextButton(
                onPressed: () => Navigator.pop(ctx, {
                  'title': titleCtrl.text,
                  'points': int.tryParse(pointsCtrl.text) ?? 10,
                  'task_type': selectedType,
                  'time_limit_minutes': selectedType == 'limited' ? (int.tryParse(timeLimitCtrl.text) ?? 30) : null,
                }),
                child: const Text('创建'),
              ),
            ],
          ),
        );
      },
    );
    if (result == null || (result['title'] as String).isEmpty) return;
    try {
      final dio = ref.read(apiClientProvider).dio;
      final data = {
        'title': result['title'],
        'points': result['points'],
        'task_type': result['task_type'] ?? 'daily',
      };
      if (result['time_limit_minutes'] != null) {
        data['time_limit_minutes'] = result['time_limit_minutes'];
      }
      await dio.post('/api/tasks', data: data);
      await _loadTasks();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('创建失败: $e')));
    }
  }

  Future<void> _submitTask(int taskId) async {
    final user = ref.read(authProvider).user;
    final isAdmin = user?.isAdmin == true;
    int? memberId;

    if (isAdmin) {
      memberId = await showDialog<int>(
        context: context,
        builder: (ctx) {
          int? selected;
          return StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              title: const Text('选择完成成员'),
              content: DropdownButton<int>(
                isExpanded: true,
                value: selected,
                hint: const Text('请选择成员'),
                items: _members.map((m) => DropdownMenuItem(value: m['id'] as int, child: Text(m['nickname']))).toList(),
                onChanged: (v) => setDialogState(() => selected = v),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
                TextButton(onPressed: () => Navigator.pop(ctx, selected), child: const Text('确定')),
              ],
            ),
          );
        },
      );
      if (memberId == null) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请选择完成成员')));
        return;
      }
    } else {
      memberId = user!.id;
    }

    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.post('/api/tasks/$taskId/completions', data: {'member_id': memberId});
      await _loadTasks();

      final petsResp = await dio.get('/api/families/${user!.familyId}/pets');
      final pets = (petsResp.data as List).map((e) => Pet.fromJson(e)).toList();
      final memberPet = pets.where((p) => p.ownerId == memberId).firstOrNull;
      if (memberPet != null && mounted) {
        Navigator.push(context, MaterialPageRoute(builder: (_) => PetDetailScreen(pet: memberPet)));
        return;
      }

      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('完成成功，积分已加')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('提交失败: $e')));
    }
  }

  Future<void> _deleteTask(int taskId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('确认删除'),
        content: const Text('确定删除此任务吗？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('删除', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.delete('/api/tasks/$taskId');
      await _loadTasks();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('删除失败: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final isAdmin = user?.isAdmin == true && !authState.viewOnly;
    final isLoggedIn = authState.isAuthenticated;

    return Scaffold(
      backgroundColor: _AppColors.background,
      body: Column(
        children: [
          // 岛屿主题头部
          _QuestHeader(
            isLoggedIn: isLoggedIn,
            todayCompleted: _todayCompleted,
            weekCompleted: _weekCompleted,
            isAdmin: isAdmin,
            onCreateTask: _createTask,
          ),
          // 内容区域
          if (!isLoggedIn)
            Expanded(child: _buildGuestContent())
          else if (user?.familyId == null)
            Expanded(child: _buildNoFamilyContent())
          else if (_loading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else
            Expanded(child: _buildTaskContent(isAdmin)),
        ],
      ),
    );
  }

  Widget _buildGuestContent() {
    final sampleTasks = [
      {'title': '打扫房间', 'points': 10, 'emoji': '🧹', 'status': 'pending'},
      {'title': '完成作业', 'points': 20, 'emoji': '📝', 'status': 'completed'},
      {'title': '帮妈妈洗碗', 'points': 15, 'emoji': '🍽️', 'status': 'pending'},
      {'title': '早起锻炼', 'points': 10, 'emoji': '🏃', 'status': 'completed'},
      {'title': '读一本书', 'points': 25, 'emoji': '📖', 'status': 'pending'},
      {'title': '整理书桌', 'points': 5, 'emoji': '📚', 'status': 'expired'},
    ];

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: sampleTasks.length,
      itemBuilder: (context, index) {
        final task = sampleTasks[index];
        return _QuestCard(
          title: task['title'] as String,
          points: task['points'] as int,
          emoji: task['emoji'] as String,
          status: task['status'] as String,
          onTap: () {},
        );
      },
    );
  }

  Widget _buildNoFamilyContent() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _ClayIcon(icon: Icons.task_alt, size: 80),
          SizedBox(height: 16),
          Text('请先加入家庭组', style: TextStyle(fontSize: 18, color: _AppColors.onSurface, fontWeight: FontWeight.w600)),
          SizedBox(height: 8),
          Text('加入家庭后即可创建和完成任务', style: TextStyle(color: _AppColors.onSurfaceVariant)),
        ],
      ),
    );
  }

  Widget _buildTaskContent(bool isAdmin) {
    if (_tasks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('📋', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 16),
            const Text('暂无任务', style: TextStyle(fontSize: 16, color: _AppColors.onSurfaceVariant)),
            const SizedBox(height: 8),
            if (isAdmin)
              _ClayButton(
                icon: Icons.add,
                label: '创建任务',
                onPressed: _createTask,
              ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 按类型分组显示任务
        ..._taskTypes.map((taskType) {
          final typeTasks = _tasks.where((t) => (t['task_type'] ?? 'daily') == taskType['key']).toList();
          if (typeTasks.isEmpty) return const SizedBox.shrink();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    Text(taskType['icon'] as String, style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 8),
                    Text(
                      taskType['label'] as String,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _AppColors.onSurface),
                    ),
                  ],
                ),
              ),
              ...typeTasks.map((task) {
                final points = task['points'] as int;
                final timeLimit = task['time_limit_minutes'];
                final status = task['status'] ?? 'pending';
                return _QuestCard(
                  title: task['title'],
                  points: points,
                  emoji: _getTaskEmoji(status),
                  status: status,
                  timeLimit: timeLimit,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TaskDetailScreen(
                        task: task,
                        onUpdated: _loadTasks,
                      ),
                    ),
                  ),
                  onComplete: status == 'pending' ? () => _submitTask(task['id']) : null,
                  onDelete: isAdmin ? () => _deleteTask(task['id']) : null,
                );
              }),
              const SizedBox(height: 8),
            ],
          );
        }),
      ],
    );
  }

  String _getTaskEmoji(String status) {
    switch (status) {
      case 'completed':
        return '✅';
      case 'expired':
        return '❌';
      default:
        return '⏳';
    }
  }
}

// ============ Quest 主题组件 ============

class _QuestHeader extends StatelessWidget {
  final bool isLoggedIn;
  final int todayCompleted;
  final int weekCompleted;
  final bool isAdmin;
  final VoidCallback onCreateTask;

  const _QuestHeader({
    required this.isLoggedIn,
    required this.todayCompleted,
    required this.weekCompleted,
    required this.isAdmin,
    required this.onCreateTask,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_AppColors.tertiaryContainer, _AppColors.onPrimary],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            children: [
              // 顶部栏
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '⚔️ 任务大厅',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: _AppColors.tertiary,
                    ),
                  ),
                  if (isAdmin)
                    _ClayButton(
                      icon: Icons.add,
                      label: '新建',
                      color: _AppColors.tertiary,
                      onPressed: onCreateTask,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              // 统计卡片
              if (isLoggedIn)
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        icon: '📅',
                        label: '今日完成',
                        value: '$todayCompleted',
                        color: _AppColors.primaryContainer,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: '📊',
                        label: '本周完成',
                        value: '$weekCompleted',
                        color: _AppColors.secondaryContainer,
                      ),
                    ),
                  ],
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: _AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: _AppColors.tertiary.withAlpha(40),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Row(
                    children: [
                      Text('🎯', style: TextStyle(fontSize: 28)),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('欢迎来到任务大厅！', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _AppColors.onSurface)),
                            Text('登录后可创建和完成任务', style: TextStyle(fontSize: 12, color: _AppColors.onSurfaceVariant)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: color.withAlpha(60),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(child: Text(icon, style: const TextStyle(fontSize: 20))),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 12, color: _AppColors.onSurfaceVariant)),
              Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _AppColors.onSurface)),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuestCard extends StatelessWidget {
  final String title;
  final int points;
  final String emoji;
  final String status;
  final int? timeLimit;
  final VoidCallback onTap;
  final VoidCallback? onComplete;
  final VoidCallback? onDelete;

  const _QuestCard({
    required this.title,
    required this.points,
    required this.emoji,
    required this.status,
    this.timeLimit,
    required this.onTap,
    this.onComplete,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isCompleted = status == 'completed';
    final isExpired = status == 'expired';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isCompleted
              ? _AppColors.primaryContainer.withAlpha(100)
              : isExpired
                  ? _AppColors.surfaceContainer
                  : _AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: isCompleted
                  ? _AppColors.primary.withAlpha(30)
                  : _AppColors.onSurface.withAlpha(15),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // 状态图标
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: isCompleted
                    ? _AppColors.primaryContainer
                    : isExpired
                        ? _AppColors.surfaceContainerHigh
                        : _AppColors.secondaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(child: Text(emoji, style: const TextStyle(fontSize: 24))),
            ),
            const SizedBox(width: 12),
            // 任务信息
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: isExpired ? _AppColors.onSurfaceVariant : _AppColors.onSurface,
                      decoration: isCompleted ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        '${points >= 0 ? '+' : ''}$points 经验',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: points >= 0 ? _AppColors.primary : _AppColors.onSurfaceVariant,
                        ),
                      ),
                      if (timeLimit != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          '⏰ ${timeLimit}分钟',
                          style: const TextStyle(fontSize: 12, color: _AppColors.onSurfaceVariant),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            // 操作按钮
            if (onComplete != null && !isCompleted && !isExpired)
              _SmallClayButton(
                icon: Icons.check,
                color: _AppColors.primary,
                onPressed: onComplete!,
              ),
            if (onDelete != null) ...[
              const SizedBox(width: 8),
              _SmallClayButton(
                icon: Icons.delete_outline,
                color: _AppColors.onSurfaceVariant,
                onPressed: onDelete!,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ClayButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onPressed;

  const _ClayButton({
    required this.icon,
    required this.label,
    this.color = _AppColors.primary,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: color.withAlpha(40),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 4),
              Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SmallClayButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  const _SmallClayButton({
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: _AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: color.withAlpha(30),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }
}

class _ClayIcon extends StatelessWidget {
  final IconData icon;
  final double size;

  const _ClayIcon({required this.icon, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _AppColors.surfaceContainer,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: _AppColors.tertiary.withAlpha(30),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(icon, size: size * 0.5, color: _AppColors.onSurfaceVariant),
    );
  }
}
