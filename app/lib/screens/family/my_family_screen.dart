import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';

class _AppColors {
  static const primary = Color(0xFF006B1B);
  static const primaryContainer = Color(0xFF91F78E);
  static const onPrimary = Color(0xFFD1FFC8);
  static const secondary = Color(0xFF755700);
  static const secondaryContainer = Color(0xFFFFCA4D);
  static const tertiary = Color(0xFF005E9F);
  static const background = Color(0xFFFDF6E3);
  static const surface = Color(0xFFFDF6E3);
  static const onSurface = Color(0xFF322F22);
  static const onSurfaceVariant = Color(0xFF5F5B4D);
}

class MyFamilyScreen extends ConsumerStatefulWidget {
  const MyFamilyScreen({super.key});

  @override
  ConsumerState<MyFamilyScreen> createState() => _MyFamilyScreenState();
}

class _MyFamilyScreenState extends ConsumerState<MyFamilyScreen> {
  List<Map<String, dynamic>> _members = [];
  String? _familyName;
  bool _loading = false;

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
      final familyResp = await dio.get('/api/families/${user!.familyId}');
      final membersResp = await dio.get('/api/families/${user.familyId}/members');
      
      setState(() {
        _familyName = familyResp.data['name'] as String;
        _members = (membersResp.data as List).cast<Map<String, dynamic>>();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('加载失败: $e')),
        );
      }
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _inviteMember() async {
    final nickname = await showDialog<String>(
      context: context,
      builder: (ctx) {
        final controller = TextEditingController();
        return AlertDialog(
          title: const Text('邀请成员'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              hintText: '输入成员昵称',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, controller.text),
              child: const Text('邀请'),
            ),
          ],
        );
      },
    );

    if (nickname == null || nickname.isEmpty) return;

    final user = ref.read(authProvider).user;
    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.post('/api/families/${user!.familyId}/members', data: {
        'nickname': nickname,
      });
      await _loadFamilyData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('邀请成功')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('邀请失败: $e')),
        );
      }
    }
  }

  Future<void> _leaveFamily() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('退出家庭'),
        content: const Text('确定要退出当前家庭吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('退出', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final user = ref.read(authProvider).user;
    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.post('/api/families/${user!.familyId}/leave');
      await ref.read(authProvider.notifier).refreshUser();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已退出家庭')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('退出失败: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final isAdmin = user?.isAdmin == true && !authState.viewOnly;

    return Scaffold(
      backgroundColor: _AppColors.background,
      appBar: AppBar(
        title: const Text('我的家庭'),
        backgroundColor: _AppColors.primary,
        foregroundColor: _AppColors.onPrimary,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // 家庭信息头部
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: _AppColors.primary,
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(32),
                      bottomRight: Radius.circular(32),
                    ),
                  ),
                  child: Column(
                    children: [
                      // 家庭图标
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: _AppColors.primaryContainer,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.home,
                          size: 40,
                          color: _AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      // 家庭名称
                      Text(
                        _familyName ?? '我的家庭',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: _AppColors.onPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // 成员数量
                      Text(
                        '${_members.length} 位成员',
                        style: TextStyle(
                          fontSize: 16,
                          color: _AppColors.onPrimary.withOpacity(0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                // 成员列表
                Expanded(
                  child: _members.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.people_outline,
                                size: 64,
                                color: _AppColors.onSurfaceVariant.withOpacity(0.5),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                '暂无成员',
                                style: TextStyle(
                                  color: _AppColors.onSurfaceVariant,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _members.length,
                          itemBuilder: (context, index) {
                            final member = _members[index];
                            return _buildMemberTile(member);
                          },
                        ),
                ),
                // 底部操作按钮
                if (user?.familyId != null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _AppColors.surface,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, -5),
                        ),
                      ],
                    ),
                    child: SafeArea(
                      child: Row(
                        children: [
                          // 邀请成员按钮
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: isAdmin ? _inviteMember : null,
                              icon: const Icon(Icons.person_add),
                              label: const Text('邀请成员'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _AppColors.primary,
                                foregroundColor: _AppColors.onPrimary,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // 退出家庭按钮
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _leaveFamily,
                              icon: const Icon(Icons.exit_to_app),
                              label: const Text('退出家庭'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                                side: const BorderSide(color: Colors.red),
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _buildMemberTile(Map<String, dynamic> member) {
    final isAdmin = member['role'] == 'admin';
    final avatarText = isAdmin ? '👨‍👩‍👧‍👦' : '👤';
    final nickname = member['nickname'] as String? ?? '未知';
    final role = isAdmin ? '管理员' : '成员';
    final points = member['points'] as int? ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      color: _AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // 头像
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: isAdmin 
                    ? _AppColors.secondaryContainer 
                    : _AppColors.primaryContainer,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  avatarText,
                  style: const TextStyle(fontSize: 28),
                ),
              ),
            ),
            const SizedBox(width: 16),
            // 成员信息
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nickname,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: _AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: isAdmin 
                              ? _AppColors.secondary.withOpacity(0.1)
                              : _AppColors.tertiary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          role,
                          style: TextStyle(
                            fontSize: 12,
                            color: isAdmin 
                                ? _AppColors.secondary 
                                : _AppColors.tertiary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '积分: $points',
                        style: TextStyle(
                          fontSize: 12,
                          color: _AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // 箭头
            Icon(
              Icons.chevron_right,
              color: _AppColors.onSurfaceVariant.withOpacity(0.5),
            ),
          ],
        ),
      ),
    );
  }
}