import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../models/pet.dart';

class FamilyScreen extends ConsumerStatefulWidget {
  const FamilyScreen({super.key});

  @override
  ConsumerState<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends ConsumerState<FamilyScreen> {
  List<Map<String, dynamic>> _members = [];
  List<Pet> _pets = [];
  String? _familyName;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadFamily();
  }

  Future<void> _loadFamily() async {
    final user = ref.read(authProvider).user;
    if (user?.familyId == null) return;
    setState(() => _loading = true);
    try {
      final dio = ref.read(apiClientProvider).dio;
      final familyResp = await dio.get('/api/families/${user!.familyId}');
      final membersResp = await dio.get('/api/families/${user.familyId}/members');
      final petsResp = await dio.get('/api/families/${user.familyId}/pets');
      setState(() {
        _familyName = familyResp.data['name'] as String;
        _members = (membersResp.data as List).cast<Map<String, dynamic>>();
        _pets = (petsResp.data as List).map((e) => Pet.fromJson(e)).toList();
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('加载失败: $e')));
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _createFamily() async {
    final name = await _showInputDialog('创建家庭组', '家庭组名称');
    if (name == null || name.isEmpty) return;
    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.post('/api/families', data: {'name': name});
      await ref.read(authProvider.notifier).refreshUser();
      await _loadFamily();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('创建失败: $e')));
    }
  }

  Future<void> _addMember() async {
    final name = await _showInputDialog('添加成员', '成员昵称');
    if (name == null || name.isEmpty) return;
    final user = ref.read(authProvider).user;
    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.post('/api/families/${user!.familyId}/members', data: {'nickname': name});
      await _loadFamily();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('添加失败: $e')));
    }
  }

  Future<void> _deleteMember(int memberId, String nickname) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定删除成员 "$nickname" 吗？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('删除', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm != true) return;
    final user = ref.read(authProvider).user;
    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.delete('/api/families/${user!.familyId}/members/$memberId');
      await _loadFamily();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('删除失败: $e')));
    }
  }

  Future<void> _addPet(int ownerId) async {
    final name = await _showInputDialog('添加宠物', '宠物昵称');
    if (name == null || name.isEmpty) return;
    final type = await _showPetTypeDialog();
    if (type == null) return;
    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.post('/api/pets', data: {'name': name, 'pet_type': type, 'owner_id': ownerId});
      await _loadFamily();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('添加失败: $e')));
    }
  }

  Future<String?> _showInputDialog(String title, String hint) async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(controller: controller, decoration: InputDecoration(hintText: hint)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('确定')),
        ],
      ),
    );
  }

  Future<String?> _showPetTypeDialog() async {
    return showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('选择宠物类型'),
        children: [
          SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 'cat'), child: const Text('🐱 猫咪')),
          SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 'dog'), child: const Text('🐶 小狗')),
          SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 'rabbit'), child: const Text('🐰 兔子')),
          SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 'bird'), child: const Text('🐦 小鸟')),
          SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 'turtle'), child: const Text('🐢 乌龟')),
          SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 'hamster'), child: const Text('🐹 仓鼠')),
          SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 'fish'), child: const Text('🐠 小鱼')),
          SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 'fox'), child: const Text('🦊 狐狸')),
          SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 'panda'), child: const Text('🐼 熊猫')),
          SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 'dragon'), child: const Text('🐉 小龙')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final isAdmin = user?.isAdmin == true;

    if (user?.familyId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('家庭管理')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.family_restroom, size: 80, color: Colors.grey),
              const SizedBox(height: 16),
              const Text('还没有家庭组', style: TextStyle(fontSize: 18)),
              const SizedBox(height: 24),
              if (isAdmin)
                FilledButton.icon(
                  onPressed: _createFamily,
                  icon: const Icon(Icons.add),
                  label: const Text('创建家庭组'),
                ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(_familyName ?? '家庭管理')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadFamily,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // 成员列表
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('家庭成员', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      if (isAdmin)
                        IconButton(onPressed: _addMember, icon: const Icon(Icons.person_add, color: Colors.orange)),
                    ],
                  ),
                  ..._members.map((m) => Card(
                    child: ListTile(
                      leading: Icon(m['role'] == 'admin' ? Icons.admin_panel_settings : Icons.child_care, color: Colors.orange),
                      title: Text(m['nickname']),
                      subtitle: Text(m['role'] == 'admin' ? '管理员' : '成员'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isAdmin) IconButton(onPressed: () => _addPet(m['id']), icon: const Icon(Icons.pets, size: 20)),
                          if (isAdmin && m['id'] != user?.id)
                            IconButton(onPressed: () => _deleteMember(m['id'], m['nickname']), icon: const Icon(Icons.delete, size: 20, color: Colors.red)),
                        ],
                      ),
                    ),
                  )),
                  const SizedBox(height: 16),
                  // 宠物列表
                  const Text('家庭宠物', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (_pets.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('暂无宠物', style: TextStyle(color: Colors.grey)),
                    ),
                  ..._pets.map((pet) => Card(
                    child: ListTile(
                      leading: Text(pet.emoji ?? '🐾', style: const TextStyle(fontSize: 28)),
                      title: Text(pet.name),
                      subtitle: Text('${pet.ownerNickname ?? ""} · ${pet.isEgg ? "🥚 宠物蛋" : "Lv.${pet.level}"}  经验: ${pet.experience}/${pet.levelThreshold ?? "∞"}'),
                    ),
                  )),
                ],
              ),
            ),
    );
  }

  String _getPetEmoji(String type) {
    switch (type) {
      case 'cat': return '🐱';
      case 'dog': return '🐶';
      case 'rabbit': return '🐰';
      default: return '🐾';
    }
  }
}
