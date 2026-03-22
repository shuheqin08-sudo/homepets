import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../models/pet.dart';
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

class MemberProfileScreen extends ConsumerStatefulWidget {
  final int memberId;
  final String nickname;
  final String role;

  const MemberProfileScreen({
    super.key,
    required this.memberId,
    required this.nickname,
    required this.role,
  });

  @override
  ConsumerState<MemberProfileScreen> createState() => _MemberProfileScreenState();
}

class _MemberProfileScreenState extends ConsumerState<MemberProfileScreen> {
  List<Pet> _pets = [];
  List<Map<String, dynamic>> _completions = [];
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

      final results = await Future.wait([
        dio.get('/api/families/$familyId/members'),
        dio.get('/api/families/$familyId/pets'),
        dio.get('/api/families/$familyId/completions'),
      ]);

      final members = (results[0].data as List).cast<Map<String, dynamic>>();
      final me = members.firstWhere(
        (m) => m['id'] == widget.memberId,
        orElse: () => {'points': 0},
      );
      _memberPoints = me['points'] ?? 0;

      final allPets = (results[1].data as List).map((e) => Pet.fromJson(e)).toList();
      _pets = allPets.where((p) => p.ownerId == widget.memberId).toList();

      final allComps = (results[2].data as List).cast<Map<String, dynamic>>();
      _completions = allComps.where((c) => c['member_id'] == widget.memberId).toList();

      setState(() => _loading = false);
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final avatarEmoji = _pets.isNotEmpty
        ? _pets.first.displayEmoji
        : (widget.role == 'admin' ? '👤' : '🧒');

    return Scaffold(
      backgroundColor: _AppColors.background,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: CustomScrollView(
                slivers: [
                  // Header with avatar background gradient
                  SliverAppBar(
                    expandedHeight: 220,
                    pinned: true,
                    backgroundColor: _AppColors.primary,
                    flexibleSpace: FlexibleSpaceBar(
                      background: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              _AppColors.primary,
                              _AppColors.primaryContainer,
                            ],
                          ),
                        ),
                        child: SafeArea(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(height: 16),
                              // Avatar
                              Container(
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _AppColors.surface,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withAlpha(30),
                                      blurRadius: 16,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Text(
                                    avatarEmoji,
                                    style: const TextStyle(fontSize: 48),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              // Nickname
                              Text(
                                widget.nickname,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 8),
                              // Role badge
                              _RoleBadge(role: widget.role),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Info card
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: _InfoCard(
                        nickname: widget.nickname,
                        role: widget.role,
                        completions: _completions.length,
                        points: _memberPoints,
                        petsCount: _pets.length,
                      ),
                    ),
                  ),
                  // Pets section
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            '我的宠物',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: _AppColors.onSurface,
                            ),
                          ),
                          Text(
                            '${_pets.length} 只',
                            style: const TextStyle(
                              color: _AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 12)),
                  // Pet list
                  if (_pets.isEmpty)
                    SliverToBoxAdapter(child: _buildEmptyPets())
                  else
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _PetListTile(pet: _pets[index]),
                          ),
                          childCount: _pets.length,
                        ),
                      ),
                    ),
                  // Delete button
                  SliverToBoxAdapter(child: _buildDeleteButton()),
                  const SliverToBoxAdapter(child: SizedBox(height: 32)),
                ],
              ),
            ),
    );
  }

  Widget _buildEmptyPets() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: _AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Center(
        child: Column(
          children: [
            Text('🥚', style: TextStyle(fontSize: 48)),
            SizedBox(height: 12),
            Text(
              '暂无宠物',
              style: TextStyle(color: _AppColors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeleteButton() {
    final authState = ref.watch(authProvider);
    final isAdmin = authState.user?.isAdmin == true && !authState.viewOnly;
    final isNotSelf = authState.user?.id != widget.memberId;

    if (!isAdmin || !isNotSelf || widget.role == 'admin') {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: _deleteMember,
          icon: const Icon(Icons.delete, color: Colors.red),
          label: const Text('删除此成员', style: TextStyle(color: Colors.red)),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Colors.red),
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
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
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除', style: TextStyle(color: Colors.red)),
          ),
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('删除失败: $e')));
      }
    }
  }
}

class _RoleBadge extends StatelessWidget {
  final String role;

  const _RoleBadge({required this.role});

  @override
  Widget build(BuildContext context) {
    final isAdmin = role == 'admin';
    final label = isAdmin ? '管理员' : (role == 'child' ? '儿童' : '成员');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(50),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isAdmin ? Icons.admin_panel_settings : Icons.person,
            size: 14,
            color: Colors.white,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String nickname;
  final String role;
  final int completions;
  final int points;
  final int petsCount;

  const _InfoCard({
    required this.nickname,
    required this.role,
    required this.completions,
    required this.points,
    required this.petsCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _AppColors.primary.withAlpha(15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '成员信息',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: _AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatItem(
                  icon: Icons.check_circle_outline,
                  label: '完成任务',
                  value: '$completions',
                  color: _AppColors.primary,
                ),
              ),
              Expanded(
                child: _StatItem(
                  icon: Icons.star_outline,
                  label: '贡献经验',
                  value: '$points',
                  color: _AppColors.secondary,
                ),
              ),
              Expanded(
                child: _StatItem(
                  icon: Icons.pets,
                  label: '拥有宠物',
                  value: '$petsCount',
                  color: _AppColors.tertiary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withAlpha(25),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: _AppColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _PetListTile extends StatelessWidget {
  final Pet pet;

  const _PetListTile({required this.pet});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _AppColors.primary.withAlpha(15),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            PetAvatar(pet: pet, size: 48),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pet.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: _AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      _LevelBadge(text: pet.levelName, color: _AppColors.tertiaryContainer),
                      const SizedBox(width: 8),
                      Text(
                        '经验: ${pet.experience}/${pet.levelThreshold ?? "∞"}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: _AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Progress indicator
            SizedBox(
              width: 40,
              height: 40,
              child: Stack(
                children: [
                  CircularProgressIndicator(
                    value: pet.progress,
                    backgroundColor: _AppColors.surfaceContainerHigh,
                    valueColor: const AlwaysStoppedAnimation(_AppColors.primary),
                    strokeWidth: 4,
                  ),
                  Center(
                    child: Text(
                      '${(pet.progress * 100).toInt()}%',
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: _AppColors.onSurface,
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
}

class _LevelBadge extends StatelessWidget {
  final String text;
  final Color color;

  const _LevelBadge({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: _AppColors.onSurface,
        ),
      ),
    );
  }
}
