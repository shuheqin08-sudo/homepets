import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';

class TasksScreen extends ConsumerWidget {
  const TasksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    return Scaffold(
      appBar: AppBar(title: const Text('任务')),
      body: user?.familyId == null
          ? const Center(
              child: Text('请先加入家庭组'),
            )
          : const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.task_alt, size: 80, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('任务列表', style: TextStyle(fontSize: 18)),
                  SizedBox(height: 8),
                  Text('任务将在这里显示'),
                ],
              ),
            ),
      floatingActionButton: user?.isAdmin == true
          ? FloatingActionButton(
              onPressed: () {
                // TODO: Create task
              },
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
