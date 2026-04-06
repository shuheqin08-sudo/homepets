import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_error_helper.dart';
import '../../providers/auth_provider.dart';

class TaskDetailScreen extends ConsumerStatefulWidget {
  const TaskDetailScreen({
    super.key,
    required this.task,
    required this.onUpdated,
  });

  final Map<String, dynamic> task;
  final VoidCallback onUpdated;

  @override
  ConsumerState<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends ConsumerState<TaskDetailScreen> {
  int _asInt(dynamic value, {int fallback = 0}) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse('$value') ?? fallback;
  }

  Future<void> _editTask() async {
    final titleController = TextEditingController(
      text: (widget.task['title'] ?? '').toString(),
    );
    final pointsController = TextEditingController(
      text: '${_asInt(widget.task['points'], fallback: 10)}',
    );
    String? titleError;
    String? pointsError;

    final payload = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '编辑任务',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(
                        labelText: '任务名',
                        errorText: titleError,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: pointsController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: '积分',
                        errorText: pointsError,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            child: const Text('取消'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: () {
                              final title = titleController.text.trim();
                              final points = int.tryParse(
                                pointsController.text.trim(),
                              );
                              setDialogState(() {
                                titleError = title.isEmpty ? '请输入任务名' : null;
                                pointsError = points == null ? '请输入有效整数' : null;
                              });
                              if (title.isEmpty || points == null) {
                                return;
                              }
                              Navigator.pop(dialogContext, {
                                'title': title,
                                'points': points,
                              });
                            },
                            child: const Text('保存修改'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (payload == null) {
      return;
    }

    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.put('/api/tasks/${widget.task['id']}', data: payload);
      widget.onUpdated();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('任务已更新')));
        Navigator.pop(context);
      }
    } catch (error) {
      if (mounted) {
        showFriendlyApiErrorSnackBar(
          context,
          error,
          fallbackMessage: '保存失败，请稍后重试',
        );
      }
    }
  }

  Future<void> _deleteTask() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('确认删除'),
          content: Text('确定删除任务「${(widget.task['title'] ?? '').toString()}」吗？'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('确认删除', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.delete('/api/tasks/${widget.task['id']}');
      widget.onUpdated();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('任务已删除')));
        Navigator.pop(context);
      }
    } catch (error) {
      if (mounted) {
        showFriendlyApiErrorSnackBar(
          context,
          error,
          fallbackMessage: '删除失败，请稍后重试',
        );
      }
    }
  }

  Future<void> _completeTask() async {
    final user = ref.read(authProvider).user;
    int? memberId;
    if (user?.isAdmin == true) {
      try {
        final dio = ref.read(apiClientProvider).dio;
        final membersResp = await dio.get(
          '/api/families/${user!.familyId}/members',
        );
        final members = (membersResp.data as List)
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
        if (!mounted) {
          return;
        }
        memberId = await showDialog<int>(
          context: context,
          builder: (dialogContext) => SimpleDialog(
            title: const Text('选择完成成员'),
            children: members
                .map(
                  (member) => SimpleDialogOption(
                    onPressed: () =>
                        Navigator.pop(dialogContext, member['id'] as int),
                    child: Text((member['nickname'] ?? '').toString()),
                  ),
                )
                .toList(),
          ),
        );
        if (memberId == null) {
          return;
        }
      } catch (_) {
        return;
      }
    } else {
      memberId = user?.id;
    }

    if (memberId == null) {
      return;
    }

    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.post(
        '/api/tasks/${widget.task['id']}/completions',
        data: {'member_id': memberId},
      );
      widget.onUpdated();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('任务完成成功')));
      }
    } catch (error) {
      if (mounted) {
        showFriendlyApiErrorSnackBar(
          context,
          error,
          fallbackMessage: '提交失败，请稍后重试',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final points = _asInt(task['points']);
    final isAdmin = ref.watch(authProvider).user?.isAdmin == true;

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
          Text(
            (task['title'] ?? '').toString(),
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Text(
                    '积分奖励',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${points >= 0 ? '+' : ''}$points',
                    style: TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: points >= 0 ? Colors.green : Colors.red,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _completeTask,
              icon: const Icon(Icons.check),
              label: const Text('完成任务'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 24),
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
}
