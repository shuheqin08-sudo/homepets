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
  static const tertiaryContainer = Color(0xFF70B5FF);
  static const background = Color(0xFFFDF6E3);
  static const surface = Color(0xFFFDF6E3);
  static const surfaceContainer = Color(0xFFEFE8D2);
  static const onSurface = Color(0xFF322F22);
  static const onSurfaceVariant = Color(0xFF5F5B4D);
}

class FamilyPavilionScreen extends ConsumerStatefulWidget {
  const FamilyPavilionScreen({super.key});

  @override
  ConsumerState<FamilyPavilionScreen> createState() => _FamilyPavilionScreenState();
}

class _FamilyPavilionScreenState extends ConsumerState<FamilyPavilionScreen> {
  List<Map<String, dynamic>> _members = [];
  String? _familyName;
  String? _inviteCode;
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
      final inviteResp = await dio.get('/api/families/${user.familyId}/invite-code');
      
      setState(() {
        _familyName = familyResp.data['name'] as String;
        _members = (membersResp.data as List).cast<Map<String, dynamic>>();
        _inviteCode = inviteResp.data['code'] as String?;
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

  Future<void> _refreshInviteCode() async {
    final user = ref.read(authProvider).user;
    if (user?.familyId == null) return;
    
    try {
      final dio = ref.read(apiClientProvider).dio;
      final resp = await dio.post('/api/families/${user!.familyId}/invite-code');
      setState(() => _inviteCode = resp.data['code'] as String?);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('刷新邀请码失败: $e')),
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
        title: const Text('家庭亭子'),
        backgroundColor: _AppColors.primary,
        foregroundColor: _AppColors.onPrimary,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Row(
              children: [
                // 左侧：家庭成员头像列表
                Expanded(
                  flex: 2,
                  child: Container(
                    decoration: BoxDecoration(
                      color: _AppColors.surfaceContainer,
                      border: Border(
                        right: BorderSide(
                          color: _AppColors.onSurfaceVariant.withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                    ),
                    child: Column(
                      children: [
                        // 标题
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _AppColors.primaryContainer,
                            border: Border(
                              bottom: BorderSide(
                                color: _AppColors.primary.withOpacity(0.3),
                                width: 2,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.people, color: _AppColors.primary),
                              const SizedBox(width: 8),
                              Text(
                                '家庭成员',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: _AppColors.primary,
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
                                    return _buildMemberAvatar(member);
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
                // 右侧：家庭信息、邀请码、成员管理
                Expanded(
                  flex: 3,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 家庭信息
                        _buildFamilyInfoCard(),
                        const SizedBox(height: 24),
                        // 邀请码
                        if (isAdmin) _buildInviteCodeCard(),
                        if (isAdmin) const SizedBox(height: 24),
                        // 成员管理
                        if (isAdmin) _buildMemberManagementCard(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildMemberAvatar(Map<String, dynamic> member) {
    final avatarText = member['role'] == 'admin' ? '👨‍👩‍👧‍👦' : '👤';
    final nickname = member['nickname'] as String? ?? '未知';
    final role = member['role'] as String? ?? 'member';
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          // 圆形粘土卡片
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: role == 'admin' 
                  ? _AppColors.secondaryContainer 
                  : _AppColors.primaryContainer,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
                BoxShadow(
                  color: Colors.white.withOpacity(0.8),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
              border: Border.all(
                color: Colors.white.withOpacity(0.5),
                width: 2,
              ),
            ),
            child: Center(
              child: Text(
                avatarText,
                style: const TextStyle(fontSize: 36),
              ),
            ),
          ),
          const SizedBox(height: 8),
          // 昵称
          Text(
            nickname,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: _AppColors.onSurface,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          // 角色标签
          Container(
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: role == 'admin' 
                  ? _AppColors.secondary.withOpacity(0.1)
                  : _AppColors.tertiary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              role == 'admin' ? '管理员' : '成员',
              style: TextStyle(
                fontSize: 10,
                color: role == 'admin' 
                    ? _AppColors.secondary 
                    : _AppColors.tertiary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFamilyInfoCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      color: _AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.home,
                    color: _AppColors.primary,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _familyName ?? '我的家庭',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: _AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_members.length} 位成员',
                        style: TextStyle(
                          fontSize: 16,
                          color: _AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            // 岛屿装饰
            Container(
              height: 120,
              decoration: BoxDecoration(
                color: _AppColors.tertiaryContainer.withOpacity(0.3),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _AppColors.tertiary.withOpacity(0.2),
                  width: 2,
                ),
              ),
              child: Stack(
                children: [
                  // 亭子装饰
                  Positioned(
                    left: 20,
                    bottom: 20,
                    child: Container(
                      width: 60,
                      height: 80,
                      decoration: BoxDecoration(
                        color: _AppColors.secondaryContainer,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.villa,
                            color: _AppColors.secondary,
                            size: 32,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '亭子',
                            style: TextStyle(
                              fontSize: 12,
                              color: _AppColors.secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // 树木装饰
                  Positioned(
                    right: 30,
                    bottom: 30,
                    child: Container(
                      width: 40,
                      height: 60,
                      decoration: BoxDecoration(
                        color: _AppColors.primaryContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        Icons.park,
                        color: _AppColors.primary,
                        size: 24,
                      ),
                    ),
                  ),
                  // 海水效果
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    height: 20,
                    child: Container(
                      decoration: BoxDecoration(
                        color: _AppColors.tertiaryContainer.withOpacity(0.5),
                        borderRadius: const BorderRadius.only(
                          bottomLeft: Radius.circular(16),
                          bottomRight: Radius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInviteCodeCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      color: _AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.qr_code, color: _AppColors.secondary),
                const SizedBox(width: 8),
                Text(
                  '邀请码',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _AppColors.onSurface,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: Icon(Icons.refresh, color: _AppColors.secondary),
                  onPressed: _refreshInviteCode,
                  tooltip: '刷新邀请码',
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: _AppColors.secondaryContainer.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _AppColors.secondary.withOpacity(0.3),
                  width: 2,
                ),
              ),
              child: Column(
                children: [
                  Text(
                    _inviteCode ?? '暂无邀请码',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 4,
                      color: _AppColors.secondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '分享此邀请码给家人',
                    style: TextStyle(
                      fontSize: 14,
                      color: _AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMemberManagementCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      color: _AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.settings, color: _AppColors.tertiary),
                const SizedBox(width: 8),
                Text(
                  '成员管理',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _AppColors.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _members.length,
              itemBuilder: (context, index) {
                final member = _members[index];
                final isAdmin = member['role'] == 'admin';
                
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isAdmin 
                        ? _AppColors.secondaryContainer 
                        : _AppColors.primaryContainer,
                    child: Text(
                      isAdmin ? '👨‍👩‍👧‍👦' : '👤',
                      style: const TextStyle(fontSize: 20),
                    ),
                  ),
                  title: Text(
                    member['nickname'] as String? ?? '未知',
                    style: TextStyle(
                      color: _AppColors.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  subtitle: Text(
                    isAdmin ? '管理员' : '成员',
                    style: TextStyle(
                      color: _AppColors.onSurfaceVariant,
                    ),
                  ),
                  trailing: isAdmin
                      ? Icon(Icons.star, color: _AppColors.secondary)
                      : IconButton(
                          icon: Icon(Icons.more_vert, color: _AppColors.onSurfaceVariant),
                          onPressed: () => _showMemberOptions(member),
                        ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showMemberOptions(Map<String, dynamic> member) {
    showModalBottomSheet(
      context: context,
      backgroundColor: _AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.delete, color: Colors.red),
                title: const Text('移除成员'),
                onTap: () {
                  Navigator.pop(context);
                  _removeMember(member);
                },
              ),
              ListTile(
                leading: Icon(Icons.cancel, color: _AppColors.onSurfaceVariant),
                title: const Text('取消'),
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _removeMember(Map<String, dynamic> member) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('确认移除'),
        content: Text('确定移除成员 "${member['nickname']}" 吗？'),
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

    final user = ref.read(authProvider).user;
    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.delete('/api/families/${user!.familyId}/members/${member['id']}');
      await _loadFamilyData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('成员已移除')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('移除失败: $e')),
        );
      }
    }
  }
}