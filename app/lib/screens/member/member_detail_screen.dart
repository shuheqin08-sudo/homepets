import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../models/pet.dart';

class MemberDetailScreen extends ConsumerStatefulWidget {
  final int memberId;
  final String nickname;
  final String role;

  const MemberDetailScreen({
    super.key,
    required this.memberId,
    required this.nickname,
    required this.role,
  });

  @override
  ConsumerState<MemberDetailScreen> createState() => _MemberDetailScreenState();
}

class _MemberDetailScreenState extends ConsumerState<MemberDetailScreen> {
  List<Pet> _pets = [];
  List<Map<String, dynamic>> _completions = [];
  int _totalPoints = 0;
  int _memberPoints = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final user = ref.read(authProvider).user;
    if (user?.familyId == null) return;
    try {
      final dio = ref.read(apiClientProvider).dio;
      final familyId = user!.familyId!;

      // Load members to get current points
      final membersResp = await dio.get('/api/families/$familyId/members');
      final members = (membersResp.data as List).cast<Map<String, dynamic>>();
      final me = members.firstWhere((m) => m['id'] == widget.memberId, orElse: () => {'points': 0});
      _memberPoints = me['points'] ?? 0;

      // Load pets
      final petsResp = await dio.get('/api/families/$familyId/pets');
      final allPets = (petsResp.data as List).map((e) => Pet.fromJson(e)).toList();
      _pets = allPets.where((p) => p.ownerId == widget.memberId).toList();

      // Load completions
      final compResp = await dio.get('/api/families/$familyId/completions');
      final allComps = (compResp.data as List).cast<Map<String, dynamic>>();
      _completions = allComps.where((c) => c['member_id'] == widget.memberId).toList();

      // Calculate total points
      _totalPoints = _completions.fold(0, (sum, c) {
        final points = c['task_points'] ?? 0;
        return sum + (points as int);
      });

      setState(() => _loading = false);
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final avatarEmoji = _pets.isNotEmpty ? _pets.first.displayEmoji : (widget.role == 'admin' ? '👤' : '🧒');
    final authState = ref.watch(authProvider);
    final isAdmin = authState.user?.isAdmin == true && !authState.viewOnly;
    final isNotSelf = authState.user?.id != widget.memberId;

    return Scaffold(
      appBar: AppBar(title: Text(widget.nickname)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Member info card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 36,
                            backgroundColor: Colors.orange[100],
                            child: Text(avatarEmoji, style: const TextStyle(fontSize: 36)),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(widget.nickname, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                                Text(widget.role == 'admin' ? '管理员' : '成员', style: const TextStyle(color: Colors.grey)),
                                const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      _statChip('宠物', '${_pets.length}', Colors.orange),
                                      const SizedBox(width: 8),
                                      _statChip('完成任务', '${_completions.length}', Colors.blue),
                                      const SizedBox(width: 8),
                                      _statChip('积分', '$_memberPoints', Colors.green),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Delete button for admin (not for self)
                  if (isAdmin && isNotSelf && widget.role != 'admin')
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _deleteMember,
                          icon: const Icon(Icons.delete, color: Colors.red),
                          label: const Text('删除此成员', style: TextStyle(color: Colors.red)),
                          style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red)),
                        ),
                      ),
                    ),

                  // Pets section
                  if (_pets.isNotEmpty) ...[
                    const Text('宠物', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    ..._pets.map((pet) => Card(
                      child: ListTile(
                        leading: Text(pet.displayEmoji, style: const TextStyle(fontSize: 32)),
                        title: Text(pet.name),
                        subtitle: Text('${pet.levelName}  经验: ${pet.experience}/${pet.levelThreshold ?? "∞"}'),
                      ),
                    )),
                    const SizedBox(height: 16),
                  ],

                  // Task completions section
                  const Text('任务完成记录', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (_completions.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: Text('暂无完成记录', style: TextStyle(color: Colors.grey))),
                    ),
                  ..._completions.map((c) {
                    final taskTitle = c['task_title'] ?? '任务 #${c['task_id']}';
                    final taskPoints = c['task_points'] ?? 0;
                    final isPositive = (taskPoints as int) >= 0;
                    final createdAt = (c['created_at'] as String? ?? '').substring(0, 16).replaceAll('T', ' ');
                    return Card(
                      child: ListTile(
                        leading: Icon(
                          isPositive ? Icons.check_circle : Icons.remove_circle,
                          color: isPositive ? Colors.green : Colors.red,
                        ),
                        title: Text(taskTitle),
                        subtitle: Text(createdAt, style: const TextStyle(fontSize: 12)),
                        trailing: Text(
                          '${isPositive ? '+' : ''}$taskPoints',
                          style: TextStyle(
                            color: isPositive ? Colors.green : Colors.red,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
    );
  }

  Widget _statChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 16)),
          Text(label, style: TextStyle(fontSize: 11, color: color)),
        ],
      ),
    );
  }

  Future<void> _deleteMember() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定删除成员"${widget.nickname}"吗？该成员的所有宠物也会被删除。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('删除', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      final user = ref.read(authProvider).user;
      final dio = ref.read(apiClientProvider).dio;
      await dio.delete('/api/families/${user!.familyId}/members/${widget.memberId}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('删除成功')));
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('删除失败: $e')));
    }
  }
}
