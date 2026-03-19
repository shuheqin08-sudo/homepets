import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('HomePets'),
        actions: [
          if (user != null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(child: Text(user.nickname)),
            ),
        ],
      ),
      body: user?.familyId == null
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.pets, size: 80, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('还没有家庭组', style: TextStyle(fontSize: 18)),
                  SizedBox(height: 8),
                  Text('请在"家庭"页面创建或加入家庭组'),
                ],
              ),
            )
          : const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.pets, size: 80, color: Colors.orange),
                  SizedBox(height: 16),
                  Text('家庭宠物', style: TextStyle(fontSize: 18)),
                  SizedBox(height: 8),
                  Text('宠物列表将在这里显示'),
                ],
              ),
            ),
    );
  }
}
