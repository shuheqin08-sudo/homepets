import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../models/pet.dart';
import '../pet/pet_detail_screen.dart';

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  List<Map<String, dynamic>> _tasks = [];
  List<Map<String, dynamic>> _members = [];
  bool _loading = false;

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
                // Task type selector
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
      // Admin selects which member completed the task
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
      // Non-admin submits for themselves
      memberId = user!.id;
    }

    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.post('/api/tasks/$taskId/completions', data: {'member_id': memberId});
      await _loadTasks();

      // Find the member's pet and navigate to detail
      final user = ref.read(authProvider).user;
      if (user?.familyId != null) {
        try {
          final petsResp = await dio.get('/api/families/${user!.familyId}/pets');
          final pets = (petsResp.data as List).map((e) => Pet.fromJson(e)).toList();
          final memberPet = pets.where((p) => p.ownerId == memberId).firstOrNull;
          if (memberPet != null && mounted) {
            Navigator.push(context, MaterialPageRoute(builder: (_) => PetDetailScreen(pet: memberPet)));
            return;
          }
        } catch (_) {}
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

    // Guest mode: show sample tasks
    if (!isLoggedIn) {
      final sampleTasks = [
        {'title': '打扫房间', 'points': 10, 'emoji': '🧹'},
        {'title': '完成作业', 'points': 20, 'emoji': '📝'},
        {'title': '帮妈妈洗碗', 'points': 15, 'emoji': '🍽️'},
        {'title': '早起锻炼', 'points': 10, 'emoji': '🏃'},
        {'title': '读一本书', 'points': 25, 'emoji': '📖'},
        {'title': '整理书桌', 'points': 5, 'emoji': '📚'},
      ];
      return Scaffold(
        appBar: AppBar(title: const Text('任务')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('示例任务（登录后可创建自己的任务）', style: TextStyle(fontSize: 13, color: Colors.grey[500])),
            const SizedBox(height: 12),
            ...sampleTasks.map((t) => Card(
              child: ListTile(
                leading: Text(t['emoji'] as String, style: const TextStyle(fontSize: 28)),
                title: Text(t['title'] as String),
                subtitle: Text('${t['points'] as int > 0 ? '+' : ''}${t['points']} 积分', style: TextStyle(color: (t['points'] as int) > 0 ? Colors.green : Colors.red)),
              ),
            )),
          ],
        ),
      );
    }

    if (user?.familyId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('任务')),
        body: const Center(child: Text('请先加入家庭组')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('任务')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadTasks,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Add task button
                  if (isAdmin)
                    Align(
                      alignment: Alignment.centerRight,
                      child: IconButton(onPressed: _createTask, icon: const Icon(Icons.add_circle, color: Colors.orange, size: 28)),
                    ),
                  const SizedBox(height: 8),
                  if (_tasks.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: Text('暂无任务', style: TextStyle(color: Colors.grey))),
                    ),
                  // Group tasks by type
                  ..._taskTypes.map((taskType) {
                    final typeTasks = _tasks.where((t) => (t['task_type'] ?? 'daily') == taskType['key']).toList();
                    if (typeTasks.isEmpty) return const SizedBox.shrink();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text('${taskType['icon']} ${taskType['label']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                        ...typeTasks.map((task) {
                          final points = task['points'] as int;
                          final timeLimit = task['time_limit_minutes'];
                          return Card(
                            child: ListTile(
                              title: Text(task['title']),
                              subtitle: Text(
                                '${points >= 0 ? '+' : ''}$points 积分${timeLimit != null ? ' · ⏰ ${timeLimit}分钟' : ''}',
                                style: TextStyle(color: points >= 0 ? Colors.green : Colors.red),
                              ),
                        trailing: isAdmin
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  FilledButton.tonal(
                                    onPressed: () => _submitTask(task['id']),
                                    child: const Text('完成任务'),
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                                    onPressed: () => _deleteTask(task['id']),
                                  ),
                                ],
                              )
                            : null,
                      ),
                    );
                  }),
                    ],
                  );
                }),
                ],
              ),
            ),
    );
  }
}
