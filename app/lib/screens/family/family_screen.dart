import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../models/pet.dart';
import '../pet/pet_detail_screen.dart';
import '../member/member_detail_screen.dart';
import '../../widgets/pet_avatar.dart';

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
  static const surfaceContainerHigh = Color(0xFFEAE2CB);
  static const onSurface = Color(0xFF322F22);
  static const onSurfaceVariant = Color(0xFF5F5B4D);
}

class FamilyScreen extends ConsumerStatefulWidget {
  const FamilyScreen({super.key});

  @override
  ConsumerState<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends ConsumerState<FamilyScreen> {
  List<Map<String, dynamic>> _members = [];
  List<Pet> _pets = [];
  String? _familyName;
  String _petTitle = '家庭宠物';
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
        _petTitle = familyResp.data['pet_title'] ?? '家庭宠物';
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

  Future<void> _copyInviteCode() async {
    final user = ref.read(authProvider).user;
    if (user?.familyId == null) return;
    try {
      final dio = ref.read(apiClientProvider).dio;
      final resp = await dio.get('/api/families/${user!.familyId}/invite-code');
      final code = resp.data['code'];
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('邀请码: $code（已复制）')),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('获取邀请码失败: $e')));
    }
  }

  Future<void> _leaveFamily() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('退出家庭'),
        content: const Text('确定要退出当前家庭组吗？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('退出', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      final dio = ref.read(apiClientProvider).dio;
      final user = ref.read(authProvider).user;
      await dio.post('/api/families/${user!.familyId}/leave');
      await ref.read(authProvider.notifier).refreshUser();
      await _loadFamily();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('退出失败: $e')));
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

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final isAdmin = user?.isAdmin == true && !authState.viewOnly;
    final isLoggedIn = authState.isAuthenticated;

    return Scaffold(
      backgroundColor: _AppColors.background,
      body: Column(
        children: [
          // 岛屿主题头部
          _FamilyHeader(
            isLoggedIn: isLoggedIn,
            familyName: _familyName,
            memberCount: _members.length,
            isAdmin: isAdmin,
            onCreateFamily: _createFamily,
          ),
          // 内容区域
          if (!isLoggedIn)
            Expanded(child: _buildGuestContent())
          else if (user?.familyId == null)
            Expanded(child: _buildNoFamilyContent(isAdmin))
          else if (_loading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else
            Expanded(child: _buildFamilyContent(isAdmin)),
        ],
      ),
    );
  }

  Widget _buildGuestContent() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _ClayIcon(icon: Icons.family_restroom, size: 80),
          SizedBox(height: 16),
          Text('登录后可创建家庭组', style: TextStyle(fontSize: 18, color: _AppColors.onSurface, fontWeight: FontWeight.w600)),
          SizedBox(height: 8),
          Text('添加家庭成员，一起养宠物', style: TextStyle(color: _AppColors.onSurfaceVariant)),
        ],
      ),
    );
  }

  Widget _buildNoFamilyContent(bool isAdmin) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const _ClayIcon(icon: Icons.family_restroom, size: 80),
          const SizedBox(height: 16),
          const Text('还没有家庭组', style: TextStyle(fontSize: 18, color: _AppColors.onSurface, fontWeight: FontWeight.w600)),
          const SizedBox(height: 24),
          if (isAdmin)
            _ClayButton(
              icon: Icons.add,
              label: '创建家庭组',
              onPressed: _createFamily,
            ),
        ],
      ),
    );
  }

  Widget _buildFamilyContent(bool isAdmin) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // 成员列表标题
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('家庭成员', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _AppColors.onSurface)),
              if (isAdmin)
                _SmallClayButton(
                  icon: Icons.person_add,
                  color: _AppColors.primary,
                  onPressed: _addMember,
                ),
            ],
          ),
          const SizedBox(height: 12),
          // 成员卡片列表
          ..._members.map((m) {
            final memberPet = _pets.where((p) => p.ownerId == m['id']).firstOrNull;
            final avatarText = memberPet?.displayEmoji ?? (m['role'] == 'admin' ? '👤' : '🧒');
            final roleLabel = m['role'] == 'admin' ? '管理员' : (memberPet?.levelName ?? '暂无宠物');
            return _MemberCard(
              avatarText: avatarText,
              nickname: m['nickname'],
              role: roleLabel,
              points: m['points'] ?? 0,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MemberDetailScreen(
                    memberId: m['id'],
                    nickname: m['nickname'],
                    role: m['role'],
                  ),
                ),
              ),
              onDelete: isAdmin && m['role'] != 'admin'
                  ? () => _deleteMember(m['id'], m['nickname'])
                  : null,
            );
          }),
          const SizedBox(height: 24),
          // 宠物列表标题
          Text(_petTitle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _AppColors.onSurface)),
          const SizedBox(height: 12),
          // 宠物列表
          if (_pets.isEmpty)
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: _AppColors.surface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Center(
                child: Text('暂无宠物', style: TextStyle(color: _AppColors.onSurfaceVariant)),
              ),
            )
          else
            ..._pets.map((pet) => _PetCard(
              pet: pet,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PetDetailScreen(pet: pet))).then((_) => _loadFamily()),
            )),
          const SizedBox(height: 24),
          // 操作按钮
          Row(
            children: [
              Expanded(
                child: _ClayButton(
                  icon: Icons.content_copy,
                  label: '复制邀请码',
                  color: _AppColors.tertiary,
                  onPressed: _copyInviteCode,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ClayButton(
                  icon: Icons.exit_to_app,
                  label: '退出家庭',
                  color: _AppColors.onSurfaceVariant,
                  onPressed: _leaveFamily,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============ 家庭主题组件 ============

class _FamilyHeader extends StatelessWidget {
  final bool isLoggedIn;
  final String? familyName;
  final int memberCount;
  final bool isAdmin;
  final VoidCallback onCreateFamily;

  const _FamilyHeader({
    required this.isLoggedIn,
    required this.familyName,
    required this.memberCount,
    required this.isAdmin,
    required this.onCreateFamily,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_AppColors.primaryContainer, _AppColors.onPrimary],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            children: [
              // 顶部栏
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '🏝️ 我的家庭',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: _AppColors.primary,
                    ),
                  ),
                  if (isLoggedIn && isAdmin && familyName == null)
                    _ClayButton(
                      icon: Icons.add,
                      label: '创建',
                      onPressed: onCreateFamily,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              // 家庭信息卡片
              if (isLoggedIn && familyName != null)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: _AppColors.primary.withAlpha(40),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: _AppColors.primaryContainer,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Center(child: Text('👨‍👩‍👧‍👦', style: TextStyle(fontSize: 28))),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              familyName!,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _AppColors.onSurface),
                            ),
                            Text(
                              '$memberCount 位成员',
                              style: const TextStyle(fontSize: 13, color: _AppColors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              else if (!isLoggedIn)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: _AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: _AppColors.primary.withAlpha(40),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Row(
                    children: [
                      Text('🏠', style: TextStyle(fontSize: 28)),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('欢迎来到家庭中心！', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _AppColors.onSurface)),
                            Text('登录后可创建或加入家庭组', style: TextStyle(fontSize: 12, color: _AppColors.onSurfaceVariant)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MemberCard extends StatelessWidget {
  final String avatarText;
  final String nickname;
  final String role;
  final int points;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const _MemberCard({
    required this.avatarText,
    required this.nickname,
    required this.role,
    required this.points,
    required this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: _AppColors.primary.withAlpha(20),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // 头像
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: _AppColors.primaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(child: Text(avatarText, style: const TextStyle(fontSize: 24))),
            ),
            const SizedBox(width: 12),
            // 成员信息
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nickname,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _AppColors.onSurface),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: _AppColors.secondaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(role, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _AppColors.onSurface)),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$points 积分',
                        style: const TextStyle(fontSize: 12, color: _AppColors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // 删除按钮
            if (onDelete != null)
              _SmallClayButton(
                icon: Icons.delete_outline,
                color: _AppColors.onSurfaceVariant,
                onPressed: onDelete!,
              ),
          ],
        ),
      ),
    );
  }
}

class _PetCard extends StatelessWidget {
  final Pet pet;
  final VoidCallback onTap;

  const _PetCard({required this.pet, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: _AppColors.secondary.withAlpha(20),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            PetAvatar(pet: pet, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pet.name,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _AppColors.onSurface),
                  ),
                  Text(
                    '${pet.ownerNickname ?? ""} · ${pet.levelName}',
                    style: const TextStyle(fontSize: 12, color: _AppColors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            // 经验进度
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${pet.experience}/${pet.levelThreshold ?? "∞"}',
                  style: const TextStyle(fontSize: 11, color: _AppColors.onSurfaceVariant),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: 60,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: pet.progress,
                      minHeight: 6,
                      backgroundColor: _AppColors.surfaceContainerHigh,
                      valueColor: const AlwaysStoppedAnimation(_AppColors.primary),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ClayButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onPressed;

  const _ClayButton({
    required this.icon,
    required this.label,
    this.color = _AppColors.primary,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: _AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: color.withAlpha(40),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SmallClayButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  const _SmallClayButton({
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: _AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: color.withAlpha(30),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }
}

class _ClayIcon extends StatelessWidget {
  final IconData icon;
  final double size;

  const _ClayIcon({required this.icon, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _AppColors.surfaceContainer,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: _AppColors.primary.withAlpha(30),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(icon, size: size * 0.5, color: _AppColors.onSurfaceVariant),
    );
  }
}
