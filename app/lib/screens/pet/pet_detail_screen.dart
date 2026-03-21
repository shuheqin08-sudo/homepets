import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/pet.dart';
import '../../providers/auth_provider.dart';

class PetDetailScreen extends ConsumerStatefulWidget {
  final Pet pet;
  const PetDetailScreen({super.key, required this.pet});

  @override
  ConsumerState<PetDetailScreen> createState() => _PetDetailScreenState();
}

class _PetDetailScreenState extends ConsumerState<PetDetailScreen> {
  late Pet _pet;
  bool _loading = false;
  List<Map<String, dynamic>> _history = [];

  @override
  void initState() {
    super.initState();
    _pet = widget.pet;
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    if (_pet.id < 0) return; // Sample pets don't have history
    try {
      final dio = ref.read(apiClientProvider).dio;
      final resp = await dio.get('/api/pets/${_pet.id}/history');
      setState(() => _history = (resp.data as List).cast<Map<String, dynamic>>());
    } catch (_) {}
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    try {
      final dio = ref.read(apiClientProvider).dio;
      final resp = await dio.get('/api/pets/${_pet.id}');
      setState(() => _pet = Pet.fromJson(resp.data));
      await _loadHistory();
    } catch (_) {}
    finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _hatch() async {
    final types = [
      {'type': 'cat', 'emoji': '🐱', 'name': '猫咪'},
      {'type': 'dog', 'emoji': '🐶', 'name': '小狗'},
      {'type': 'rabbit', 'emoji': '🐰', 'name': '兔子'},
      {'type': 'bird', 'emoji': '🐦', 'name': '小鸟'},
      {'type': 'turtle', 'emoji': '🐢', 'name': '乌龟'},
      {'type': 'hamster', 'emoji': '🐹', 'name': '仓鼠'},
      {'type': 'fish', 'emoji': '🐠', 'name': '小鱼'},
      {'type': 'fox', 'emoji': '🦊', 'name': '狐狸'},
      {'type': 'panda', 'emoji': '🐼', 'name': '熊猫'},
      {'type': 'dragon', 'emoji': '🐉', 'name': '小龙'},
    ];

    final selected = await showModalBottomSheet<Map<String, String>>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('选择宠物类型', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: types.map((t) => GestureDetector(
                  onTap: () => Navigator.pop(ctx, t),
                  child: Container(
                    width: 80,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey[300]!),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Text(t['emoji']!, style: const TextStyle(fontSize: 36)),
                        const SizedBox(height: 4),
                        Text(t['name']!, style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                )).toList(),
              ),
            ],
          ),
        ),
      ),
    );

    if (selected == null) return;

    final name = await showDialog<String>(
      context: context,
      builder: (ctx) {
        final ctrl = TextEditingController();
        return AlertDialog(
          title: const Text('给宠物起个名字'),
          content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: '如：咪咪')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
            TextButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: const Text('确定')),
          ],
        );
      },
    );

    if (name == null || name.isEmpty) return;

    try {
      final dio = ref.read(apiClientProvider).dio;
      final resp = await dio.post('/api/pets/${_pet.id}/hatch', data: {
        'pet_type': selected['type'],
        'name': name,
      });
      setState(() => _pet = Pet.fromJson(resp.data));
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('孵化成功！')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('孵化失败: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_pet.displayName)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  // Pet avatar
                  Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      color: _pet.isEgg ? Colors.amber[50] : Colors.orange[50],
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(_pet.emoji ?? '🐾', style: const TextStyle(fontSize: 80)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(_pet.displayName, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(_pet.ownerNickname ?? '', style: TextStyle(fontSize: 16, color: Colors.grey[500])),
                  const SizedBox(height: 16),

                  // Status card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _infoRow('状态', _pet.isEgg ? '🥚 宠物蛋' : '🐾 ${_getPetTypeName(_pet.petType)}'),
                          if (!_pet.isEgg) _infoRow('等级', 'Lv.${_pet.level}'),
                          _infoRow('经验', '${_pet.experience}'),
                          if (_pet.isEgg) _infoRow('孵化需要', '${_pet.levelThreshold} 经验'),
                          if (!_pet.isEgg && _pet.levelThreshold != null) _infoRow('下一级需要', '${_pet.levelThreshold} 经验'),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: _pet.progress,
                              minHeight: 10,
                              backgroundColor: Colors.grey[200],
                              valueColor: AlwaysStoppedAnimation(_pet.isEgg ? Colors.amber : Colors.orange),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Hatch button (owner or admin)
                  if (_pet.isEgg && _pet.experience >= 30 && (_pet.ownerId == ref.read(authProvider).user?.id || ref.read(authProvider).user?.isAdmin == true))
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _hatch,
                        icon: const Text('🐣', style: TextStyle(fontSize: 20)),
                        label: const Text('孵化宠物'),
                        style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                      ),
                    ),
                  if (_pet.isEgg && _pet.experience < 30 && (_pet.ownerId == ref.read(authProvider).user?.id || ref.read(authProvider).user?.isAdmin == true))
                    Text('还需要 ${30 - _pet.experience} 经验才能孵化', style: TextStyle(color: Colors.grey[500])),

                  // Point history
                  if (_history.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('积分记录', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(height: 8),
                    ..._history.map((h) {
                      final points = h['points'] as int;
                      final isPositive = points >= 0;
                      return Card(
                        child: ListTile(
                          leading: Icon(
                            isPositive ? Icons.add_circle : Icons.remove_circle,
                            color: isPositive ? Colors.green : Colors.red,
                          ),
                          title: Text(h['task_title'] ?? ''),
                          trailing: Text(
                            '${isPositive ? '+' : ''}$points',
                            style: TextStyle(
                              color: isPositive ? Colors.green : Colors.red,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          subtitle: Text(
                            (h['created_at'] as String? ?? '').substring(0, 16).replaceAll('T', ' '),
                            style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                          ),
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[600])),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  String _getPetTypeName(String type) {
    const map = {
      'cat': '猫咪', 'dog': '小狗', 'rabbit': '兔子', 'bird': '小鸟',
      'turtle': '乌龟', 'hamster': '仓鼠', 'fish': '小鱼', 'fox': '狐狸',
      'panda': '熊猫', 'dragon': '小龙',
    };
    return map[type] ?? type;
  }
}
