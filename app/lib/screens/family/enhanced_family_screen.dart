import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../home/enhanced_home_screen.dart';
import '../tasks/tasks_screen.dart';
import '../profile/profile_screen.dart';

class EnhancedFamilyScreen extends ConsumerStatefulWidget {
  const EnhancedFamilyScreen({super.key});

  @override
  ConsumerState<EnhancedFamilyScreen> createState() =>
      _EnhancedFamilyScreenState();
}

class _EnhancedFamilyScreenState extends ConsumerState<EnhancedFamilyScreen> {
  List<Map<String, dynamic>> _members = [];
  String _familyName = '';
  bool _loading = false;
  bool _isViewMode = false;
  int _totalTasksCompleted = 0;

  @override
  void initState() {
    super.initState();
    _loadFamilyData();
  }

  Future<void> _loadFamilyData() async {
    final user = ref.read(authProvider).user;
    if (user?.familyId == null) return;
    setState(() => _loading = true);
    try {
      final dio = ref.read(apiClientProvider).dio;
      final results = await Future.wait([
        dio.get('/api/families/${user!.familyId}/members'),
        dio.get('/api/families/${user.familyId}'),
      ]);
      setState(() {
        _members = (results[0].data as List).cast<Map<String, dynamic>>();
        _familyName = results[1].data['family_name'] ?? '';
        _totalTasksCompleted = results[1].data['total_tasks_completed'] ?? 48;
      });
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('加载失败: $e')));
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final isAdmin = user?.isAdmin == true && !authState.viewOnly;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text('我的家庭'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        actions: [
          if (isAdmin)
            IconButton(
              icon: Icon(
                _isViewMode ? Icons.visibility : Icons.admin_panel_settings,
              ),
              onPressed: () => setState(() => _isViewMode = !_isViewMode),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadFamilyData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildFamilyHeader(),
                  const SizedBox(height: 16),
                  _buildActionButtons(isAdmin),
                  const SizedBox(height: 16),
                  _buildMembersList(),
                  const SizedBox(height: 16),
                  _buildProgressCard(),
                  const SizedBox(height: 80),
                ],
              ),
            ),
      bottomNavigationBar: _buildBottomNav(context),
    );
  }

  Widget _buildFamilyHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.orange.shade400, Colors.orange.shade300],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.group, color: Colors.white, size: 32),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _familyName.isNotEmpty ? _familyName : '我的家庭',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      '管理你的宠物探险团队',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(bool isAdmin) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: isAdmin ? () => _showAddMemberDialog() : null,
            icon: const Icon(Icons.person_add),
            label: const Text('添加成员'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: isAdmin ? () => _showRemoveMemberDialog() : null,
            icon: const Icon(Icons.person_remove),
            label: const Text('移除成员'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMembersList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '活跃成员',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        if (_members.isEmpty)
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text(
                  '暂无成员\n点击上方按钮添加家庭成员',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ),
          )
        else
          ..._members.map((member) => _buildMemberCard(member)),
      ],
    );
  }

  Widget _buildMemberCard(Map<String, dynamic> member) {
    final isAdmin = member['is_admin'] ?? false;
    final petEmoji = member['pet_emoji'] ?? '🐾';
    final petName = member['pet_name'] ?? '宠物';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.orange.withOpacity(0.1),
          child: Text(petEmoji, style: const TextStyle(fontSize: 24)),
        ),
        title: Row(
          children: [
            Text(member['nickname'] ?? '成员'),
            if (isAdmin) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  '管理员',
                  style: TextStyle(fontSize: 10, color: Colors.orange),
                ),
              ),
            ],
          ],
        ),
        subtitle: Row(
          children: [
            const Icon(Icons.pets, size: 16, color: Colors.grey),
            const SizedBox(width: 4),
            Text('宠物: $petName'),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.blue),
              onPressed: () => _editMember(member),
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => _deleteMember(member['id']),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.green.shade100, Colors.green.shade50],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.insights, color: Colors.green[700]),
              const SizedBox(width: 8),
              const Text(
                '家庭进度',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '本周全家共完成了 $_totalTasksCompleted 个任务！宠物蛋快要孵化了！',
            style: TextStyle(fontSize: 14, color: Colors.grey[700]),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _totalTasksCompleted / 100,
              minHeight: 8,
              backgroundColor: Colors.grey[300],
              valueColor: const AlwaysStoppedAnimation(Colors.green),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                icon: Icons.pets,
                label: '首页',
                onTap: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const EnhancedHomeScreen()),
                ),
              ),
              _NavItem(
                icon: Icons.assignment,
                label: '任务',
                onTap: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const TasksScreen()),
                ),
              ),
              _NavItem(icon: Icons.redeem, label: '商店', onTap: () {}),
              _NavItem(
                icon: Icons.group,
                label: '家庭',
                isActive: true,
                onTap: () {},
              ),
              _NavItem(
                icon: Icons.person,
                label: '我的',
                onTap: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAddMemberDialog() async {
    final nicknameCtrl = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('添加家庭成员'),
        content: TextField(
          controller: nicknameCtrl,
          decoration: const InputDecoration(
            labelText: '成员昵称',
            hintText: '如：小明',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, nicknameCtrl.text),
            child: const Text('添加'),
          ),
        ],
      ),
    );

    if (result == null || result.isEmpty) return;

    try {
      final dio = ref.read(apiClientProvider).dio;
      final user = ref.read(authProvider).user;
      await dio.post(
        '/api/families/${user!.familyId}/members',
        data: {'nickname': result},
      );
      await _loadFamilyData();
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('添加成功！')));
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('添加失败: $e')));
    }
  }

  Future<void> _showRemoveMemberDialog() async {
    final selected = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('移除成员'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: _members
              .map(
                (m) => ListTile(
                  title: Text(m['nickname']),
                  onTap: () => Navigator.pop(ctx, m['id']),
                ),
              )
              .toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
        ],
      ),
    );

    if (selected == null) return;
    await _deleteMember(selected);
  }

  Future<void> _deleteMember(int memberId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('确认移除'),
        content: const Text('确定要移除该成员吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('移除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.delete('/api/members/$memberId');
      await _loadFamilyData();
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('已移除成员')));
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('移除失败: $e')));
    }
  }

  void _editMember(Map<String, dynamic> member) {
    // Edit member functionality
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    this.isActive = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isActive ? Colors.orange : Colors.grey, size: 24),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: isActive ? Colors.orange : Colors.grey,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
