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

class MemberProfileIpadScreen extends ConsumerStatefulWidget {
  final int memberId;
  final String nickname;
  final String role;

  const MemberProfileIpadScreen({
    super.key,
    required this.memberId,
    required this.nickname,
    required this.role,
  });

  @override
  ConsumerState<MemberProfileIpadScreen> createState() => _MemberProfileIpadScreenState();
}

class _MemberProfileIpadScreenState extends ConsumerState<MemberProfileIpadScreen> {
  List<Pet> _pets = [];
  List<Map<String, dynamic>> _completions = [];
  int _memberPoints = 0;
  bool _loading = true;
  DateTime? _joinDate;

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

      if (_completions.isNotEmpty) {
        final firstDate = _completions.last['created_at'] as String?;
        if (firstDate != null) {
          _joinDate = DateTime.tryParse(firstDate);
        }
      }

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
      appBar: AppBar(
        title: Text(widget.nickname),
        backgroundColor: _AppColors.surface,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left side: Avatar and info
                  Expanded(
                    flex: 2,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          // Large avatar
                          Container(
                            width: 160,
                            height: 160,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  _AppColors.primaryContainer,
                                  _AppColors.onPrimary,
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: _AppColors.primary.withAlpha(40),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                avatarEmoji,
                                style: const TextStyle(fontSize: 72),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          // Nickname
                          Text(
                            widget.nickname,
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: _AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Role badge
                          _RoleBadge(role: widget.role),
                          const SizedBox(height: 32),
                          // Delete button for admin
                          _buildDeleteButton(),
                        ],
                      ),
                    ),
                  ),
                  // Right side: Stats and pets
                  Expanded(
                    flex: 3,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Stats section
                          const Text(
                            '统计数据',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: _AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: _StatCard(
                                  icon: Icons.check_circle,
                                  label: '完成任务',
                                  value: '${_completions.length}',
                                  color: _AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _StatCard(
                                  icon: Icons.star,
                                  label: '贡献经验',
                                  value: '$_memberPoints',
                                  color: _AppColors.secondary,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _StatCard(
                                  icon: Icons.calendar_today,
                                  label: '加入时间',
                                  value: _joinDate != null
                                      ? '${_joinDate!.year}/${_joinDate!.month}/${_joinDate!.day}'
                                      : '暂无',
                                  color: _AppColors.tertiary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 32),
                          // Pets section
                          const Text(
                            '我的宠物',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: _AppColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (_pets.isEmpty)
                            _buildEmptyPets()
                          else
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                childAspectRatio: 0.85,
                              ),
                              itemCount: _pets.length,
                              itemBuilder: (context, index) => _PetCard(pet: _pets[index]),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildEmptyPets() {
    return Container(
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

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _deleteMember,
        icon: const Icon(Icons.delete, color: Colors.red),
        label: const Text('删除此成员', style: TextStyle(color: Colors.red)),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Colors.red),
          padding: const EdgeInsets.symmetric(vertical: 16),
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
    final color = isAdmin ? _AppColors.primary : _AppColors.tertiary;
    final label = isAdmin ? '管理员' : (role == 'child' ? '儿童' : '成员');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(80)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isAdmin ? Icons.admin_panel_settings : Icons.person,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withAlpha(20),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withAlpha(25),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: _AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _PetCard extends StatelessWidget {
  final Pet pet;

  const _PetCard({required this.pet});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _AppColors.primary.withAlpha(20),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            PetAvatar(pet: pet, size: 56),
            const SizedBox(height: 12),
            Text(
              pet.name,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _AppColors.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            _LevelBadge(text: pet.levelName, color: _AppColors.tertiaryContainer),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: pet.progress,
                minHeight: 6,
                backgroundColor: _AppColors.surfaceContainerHigh,
                valueColor: const AlwaysStoppedAnimation(_AppColors.primary),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${pet.experience}/${pet.levelThreshold ?? "∞"}',
              style: const TextStyle(fontSize: 10, color: _AppColors.onSurfaceVariant),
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: _AppColors.onSurface,
        ),
      ),
    );
  }
}
