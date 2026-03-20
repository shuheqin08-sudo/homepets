import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  List<Map<String, dynamic>> _tasks = [];
  List<Map<String, dynamic>> _pendingCompletions = [];
  List<Map<String, dynamic>> _members = [];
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
      final membersResp = await dio.get('/api/families/${user.familyId}/members');
      setState(() {
        _tasks = (tasksResp.data as List).cast<Map<String, dynamic>>();
        _members = (membersResp.data as List).cast<Map<String, dynamic>>();
      });
      if (user.isAdmin) {
        final compResp = await dio.get('/api/families/${user.familyId}/completions', queryParameters: {'status': 'pending'});
        setState(() {
          _pendingCompletions = (compResp.data as List).cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('加载失败: $e')));
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _createTask() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) {
        final titleCtrl = TextEditingController();
        final pointsCtrl = TextEditingController(text: '10');
        return AlertDialog(
          title: const Text('创建任务'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: '任务名称', hintText: '如：打扫房间')),
              const SizedBox(height: 8),
              TextField(controller: pointsCtrl, decoration: const InputDecoration(labelText: '积分'), keyboardType: TextInputType.number),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
            TextButton(
              onPressed: () => Navigator.pop(ctx, {
                'title': titleCtrl.text,
                'points': int.tryParse(pointsCtrl.text) ?? 10,
              }),
              child: const Text('创建'),
            ),
          ],
        );
      },
    );
    if (result == null || (result['title'] as String).isEmpty) return;
    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.post('/api/tasks', data: {
        'title': result['title'],
        'points': result['points'],
      });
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
      if (memberId == null) return;
    } else {
      // Non-admin submits for themselves
      memberId = user!.id;
    }

    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.post('/api/tasks/$taskId/completions', data: {'member_id': memberId});
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已提交，等待管理员审核')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('提交失败: $e')));
    }
  }

  Future<void> _reviewCompletion(int compId, String status) async {
    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.put('/api/completions/$compId/review', data: {'status': status});
      await _loadTasks();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('操作失败: $e')));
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
    final isAdmin = user?.isAdmin == true;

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
                  // 待审核
                  if (isAdmin && _pendingCompletions.isNotEmpty) ...[
                    const Text('待审核', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    ..._pendingCompletions.map((c) {
                      final memberName = _members.firstWhere(
                        (m) => m['id'] == c['member_id'],
                        orElse: () => {'nickname': '成员${c['member_id']}'},
                      )['nickname'];
                      final taskName = _tasks.firstWhere(
                        (t) => t['id'] == c['task_id'],
                        orElse: () => {'title': '任务${c['task_id']}'},
                      )['title'];
                      return Card(
                        color: Colors.amber[50],
                        child: ListTile(
                          title: Text('$memberName 完成了 "$taskName"'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.check_circle, color: Colors.green),
                                onPressed: () => _reviewCompletion(c['id'], 'approved'),
                              ),
                              IconButton(
                                icon: const Icon(Icons.cancel, color: Colors.red),
                                onPressed: () => _reviewCompletion(c['id'], 'rejected'),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 16),
                  ],
                  // 任务列表
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('任务列表', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      if (isAdmin)
                        IconButton(onPressed: _createTask, icon: const Icon(Icons.add_circle, color: Colors.orange, size: 28)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_tasks.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: Text('暂无任务', style: TextStyle(color: Colors.grey))),
                    ),
                  ..._tasks.map((task) => Card(
                    child: ListTile(
                      title: Text(task['title']),
                      subtitle: Text('+${task['points']} 积分'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FilledButton.tonal(
                            onPressed: () => _submitTask(task['id']),
                            child: const Text('完成任务'),
                          ),
                          if (isAdmin) const SizedBox(width: 4),
                          if (isAdmin)
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                              onPressed: () => _deleteTask(task['id']),
                            ),
                        ],
                      ),
                    ),
                  )),
                ],
              ),
            ),
    );
  }
}
