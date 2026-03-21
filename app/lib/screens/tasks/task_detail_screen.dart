import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';

class TaskDetailScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> task;
  final VoidCallback onUpdated;

  const TaskDetailScreen({super.key, required this.task, required this.onUpdated});

  @override
  ConsumerState<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends ConsumerState<TaskDetailScreen> {
  Timer? _timer;
  Duration _remaining = Duration.zero;
  bool _isExpired = false;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    final timeLimit = widget.task['time_limit_minutes'];
    if (timeLimit == null) return;
    final createdAt = DateTime.tryParse(widget.task['created_at'] ?? '');
    if (createdAt == null) return;
    final deadline = createdAt.add(Duration(minutes: timeLimit as int));
    _updateRemaining(deadline);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _updateRemaining(deadline));
  }

  void _updateRemaining(DateTime deadline) {
    final now = DateTime.now();
    final diff = deadline.difference(now);
    if (diff.isNegative) {
      setState(() {
        _remaining = Duration.zero;
        _isExpired = true;
      });
      _timer?.cancel();
    } else {
      setState(() => _remaining = diff);
    }
  }

  Future<void> _editTask() async {
    final titleCtrl = TextEditingController(text: widget.task['title']);
    final pointsCtrl = TextEditingController(text: '${widget.task['points']}');
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('编辑任务'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: '任务名称')),
            const SizedBox(height: 8),
            TextField(controller: pointsCtrl, decoration: const InputDecoration(labelText: '积分'), keyboardType: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () async {
              try {
                final dio = ref.read(apiClientProvider).dio;
                await dio.put('/api/tasks/${widget.task['id']}', data: {
                  'title': titleCtrl.text,
                  'points': int.tryParse(pointsCtrl.text) ?? widget.task['points'],
                });
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('保存失败: $e')));
              }
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
    if (result == true) {
      widget.onUpdated();
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _deleteTask() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定删除任务"${widget.task['title']}"吗？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('删除', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.delete('/api/tasks/${widget.task['id']}');
      widget.onUpdated();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已删除')));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('删除失败: $e')));
    }
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    if (h > 0) return '${h}时${m}分${s}秒';
    if (m > 0) return '${m}分${s}秒';
    return '${s}秒';
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final points = task['points'] as int;
    final taskType = task['task_type'] ?? 'daily';
    final timeLimit = task['time_limit_minutes'];
    final isAdmin = ref.read(authProvider).user?.isAdmin == true;
    final isLimited = taskType == 'limited' && timeLimit != null;

    final typeInfo = {
      'daily': {'label': '日常任务', 'icon': '📋', 'color': Colors.blue},
      'limited': {'label': '限时任务', 'icon': '⏰', 'color': Colors.orange},
      'challenge': {'label': '挑战任务', 'icon': '🏆', 'color': Colors.purple},
    }[taskType] ?? {'label': '任务', 'icon': '📋', 'color': Colors.blue};

    return Scaffold(
      appBar: AppBar(
        title: const Text('任务详情'),
        actions: [
          if (isAdmin)
            IconButton(icon: const Icon(Icons.edit), onPressed: _editTask),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // Type badge
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: (typeInfo['color'] as Color).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${typeInfo['icon']} ${typeInfo['label']}',
                style: TextStyle(color: typeInfo['color'] as Color, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Title
          Text(task['title'] ?? '', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
          const SizedBox(height: 8),

          // Description
          if (task['description'] != null && task['description'].toString().isNotEmpty)
            Text(task['description'], style: TextStyle(fontSize: 16, color: Colors.grey[600]), textAlign: TextAlign.center),
          const SizedBox(height: 24),

          // Points
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Text('积分奖励', style: TextStyle(fontSize: 14, color: Colors.grey)),
                  const SizedBox(height: 8),
                  Text(
                    '${points >= 0 ? '+' : ''}$points',
                    style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: points >= 0 ? Colors.green : Colors.red),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Countdown for limited tasks
          if (isLimited) ...[
            Card(
              color: _isExpired ? Colors.red[50] : Colors.orange[50],
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(_isExpired ? '已超时' : '剩余时间', style: TextStyle(fontSize: 14, color: _isExpired ? Colors.red : Colors.orange)),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.timer, size: 32, color: _isExpired ? Colors.red : Colors.orange),
                        const SizedBox(width: 8),
                        Text(
                          _isExpired ? '已超时' : _formatDuration(_remaining),
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: _isExpired ? Colors.red : Colors.orange,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('限时: $timeLimit 分钟', style: const TextStyle(fontSize: 13, color: Colors.grey)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Complete button
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _completeTask(task['id']),
              icon: const Icon(Icons.check),
              label: const Text('完成任务'),
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
            ),
          ),
          const SizedBox(height: 24),

          // Delete button (admin only)
          if (isAdmin)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _deleteTask,
                icon: const Icon(Icons.delete, color: Colors.red),
                label: const Text('删除任务', style: TextStyle(color: Colors.red)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _completeTask(int taskId) async {
    final user = ref.read(authProvider).user;
    int? memberId;
    if (user?.isAdmin == true) {
      try {
        final dio = ref.read(apiClientProvider).dio;
        final membersResp = await dio.get('/api/families/${user!.familyId}/members');
        final members = (membersResp.data as List).cast<Map<String, dynamic>>();
        memberId = await showDialog<int>(
          context: context,
          builder: (ctx) => SimpleDialog(
            title: const Text('选择完成成员'),
            children: members.map((m) => SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, m['id'] as int),
              child: Text(m['nickname']),
            )).toList(),
          ),
        );
        if (memberId == null) return;
      } catch (_) { return; }
    } else {
      memberId = user!.id;
    }
    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.post('/api/tasks/$taskId/completions', data: {'member_id': memberId});
      widget.onUpdated();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('完成成功，积分已加')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('提交失败: $e')));
    }
  }
}
