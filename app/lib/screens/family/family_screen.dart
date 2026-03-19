import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';

class FamilyScreen extends ConsumerWidget {
  const FamilyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    return Scaffold(
      appBar: AppBar(title: const Text('家庭管理')),
      body: user?.familyId == null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.family_restroom, size: 80, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text('还没有家庭组', style: TextStyle(fontSize: 18)),
                  const SizedBox(height: 24),
                  if (user?.isAdmin == true)
                    FilledButton.icon(
                      onPressed: () {
                        // TODO: Create family
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('创建家庭组'),
                    ),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.group, color: Colors.orange),
                    title: const Text('家庭成员'),
                    subtitle: const Text('查看和管理家庭成员'),
                    trailing: user?.isAdmin == true
                        ? IconButton(
                            icon: const Icon(Icons.person_add),
                            onPressed: () {
                              // TODO: Add member
                            },
                          )
                        : null,
                  ),
                ),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.pets, color: Colors.orange),
                    title: const Text('家庭宠物'),
                    subtitle: const Text('查看家庭所有宠物'),
                    trailing: user?.isAdmin == true
                        ? IconButton(
                            icon: const Icon(Icons.add),
                            onPressed: () {
                              // TODO: Add pet
                            },
                          )
                        : null,
                  ),
                ),
              ],
            ),
    );
  }
}
