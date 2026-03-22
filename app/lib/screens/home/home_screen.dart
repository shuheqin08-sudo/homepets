import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../models/pet.dart';
import '../pet/pet_detail_screen.dart';
import '../../widgets/pet_avatar.dart';

final List<Pet> _samplePets = [
  Pet(id: -1, name: '咪咪', petType: 'cat', petForm: 'pet', level: 3, experience: 250, ownerId: 0, familyId: 0, levelThreshold: 500, nextLevelImage: null, emoji: '🐱'),
  Pet(id: -2, name: '旺财', petType: 'dog', petForm: 'pet', level: 2, experience: 150, ownerId: 0, familyId: 0, levelThreshold: 250, nextLevelImage: null, emoji: '🐶'),
  Pet(id: -3, name: '小白', petType: 'rabbit', petForm: 'pet', level: 4, experience: 600, ownerId: 0, familyId: 0, levelThreshold: 1000, nextLevelImage: null, emoji: '🐰'),
  Pet(id: -4, name: '小翠', petType: 'bird', petForm: 'pet', level: 1, experience: 50, ownerId: 0, familyId: 0, levelThreshold: 100, nextLevelImage: null, emoji: '🐦'),
  Pet(id: -5, name: '龟仙人', petType: 'turtle', petForm: 'pet', level: 5, experience: 1200, ownerId: 0, familyId: 0, levelThreshold: null, nextLevelImage: null, emoji: '🐢'),
  Pet(id: -6, name: '小金', petType: 'fish', petForm: 'pet', level: 2, experience: 180, ownerId: 0, familyId: 0, levelThreshold: 250, nextLevelImage: null, emoji: '🐠'),
];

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

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  List<Pet> _pets = [];
  bool _loading = false;
  bool _sortAsc = true;
  String _petTitle = '家庭宠物';
  Map<int, List<dynamic>> _equippedItems = {};

  @override
  void initState() {
    super.initState();
    _loadPets();
  }

  Future<void> _loadPets() async {
    final user = ref.read(authProvider).user;
    if (user?.familyId == null) return;
    setState(() => _loading = true);
    try {
      final dio = ref.read(apiClientProvider).dio;
      final results = await Future.wait([
        dio.get('/api/families/${user!.familyId}/pets'),
        dio.get('/api/families/${user.familyId}'),
        dio.get('/api/shop/equipped/${user.familyId}'),
      ]);
      setState(() {
        _pets = (results[0].data as List).map((e) => Pet.fromJson(e)).toList();
        _petTitle = results[1].data['pet_title'] ?? '家庭宠物';
        final equipped = results[2].data as Map<String, dynamic>;
        _equippedItems = {};
        for (final entry in equipped.entries) {
          _equippedItems[int.parse(entry.key)] = (entry.value as List).cast<dynamic>();
        }
      });
    } catch (_) {}
    finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final isLoggedIn = authState.isAuthenticated;
    final isTablet = MediaQuery.sizeOf(context).shortestSide >= 600;

    return Scaffold(
      backgroundColor: _AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            _IslandHeader(
              isLoggedIn: isLoggedIn,
              user: user,
              viewOnly: authState.viewOnly,
              onToggleMode: () => ref.read(authProvider.notifier).toggleViewOnly(),
              isTablet: isTablet,
            ),
            // Content
            Expanded(
              child: _buildContent(isLoggedIn, user, isTablet),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(bool isLoggedIn, dynamic user, bool isTablet) {
    if (!isLoggedIn) {
      return _buildGuestContent(isTablet);
    }
    if (user?.familyId == null) {
      return _buildNoFamilyContent();
    }
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return _buildPetContent(isTablet);
  }

  Widget _buildGuestContent(bool isTablet) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isTablet ? 3 : 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.85,
      ),
      itemCount: _samplePets.length,
      itemBuilder: (context, index) => _PetCard(pet: _samplePets[index], isTablet: isTablet),
    );
  }

  Widget _buildNoFamilyContent() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _ClayIcon(icon: Icons.pets, size: 80),
          SizedBox(height: 16),
          Text('还没有家庭组', style: TextStyle(fontSize: 18, color: _AppColors.onSurface, fontWeight: FontWeight.w600)),
          SizedBox(height: 8),
          Text('请在"家庭"页面创建或加入家庭组', style: TextStyle(color: _AppColors.onSurfaceVariant)),
        ],
      ),
    );
  }

  Widget _buildPetContent(bool isTablet) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    if (_pets.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('🥚', style: TextStyle(fontSize: 64)),
            SizedBox(height: 16),
            Text('还没有宠物蛋', style: TextStyle(fontSize: 16, color: _AppColors.onSurfaceVariant)),
            SizedBox(height: 8),
            Text('创建家庭组或添加成员后会自动获得宠物蛋', style: TextStyle(color: _AppColors.onSurfaceVariant)),
          ],
        ),
      );
    }

    final sorted = List<Pet>.from(_pets)
      ..sort((a, b) => _sortAsc ? a.level.compareTo(b.level) : b.level.compareTo(a.level));

    return Column(
      children: [
        // Title bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: GestureDetector(
                  onLongPress: (user?.isAdmin == true && !ref.read(authProvider).viewOnly) ? _editTitle : null,
                  child: Row(
                    children: [
                      Flexible(child: Text(_petTitle, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _AppColors.onSurface))),
                      if (user?.isAdmin == true && !ref.read(authProvider).viewOnly)
                        const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.edit, size: 16, color: _AppColors.onSurfaceVariant)),
                    ],
                  ),
                ),
              ),
              _ClayButton(
                icon: _sortAsc ? Icons.arrow_upward : Icons.arrow_downward,
                label: _sortAsc ? '低等级在前' : '高等级在前',
                onPressed: () => setState(() => _sortAsc = !_sortAsc),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Pet grid
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: isTablet ? 4 : 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.8,
            ),
            itemCount: sorted.length,
            itemBuilder: (context, index) => _PetIslandCard(
              pet: sorted[index],
              equippedItems: _equippedItems[sorted[index].ownerId] ?? [],
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => PetDetailScreen(pet: sorted[index])),
              ).then((_) => _loadPets()),
            ),
          ),
        ),
      ],
    );
  }

  void _editTitle() {
    final ctrl = TextEditingController(text: _petTitle);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('设置标题'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: '如：我们的宠物们')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () async {
              if (ctrl.text.isEmpty) return;
              final user = ref.read(authProvider).user;
              try {
                final dio = ref.read(apiClientProvider).dio;
                await dio.put('/api/families/${user!.familyId}', data: {'pet_title': ctrl.text});
                setState(() => _petTitle = ctrl.text);
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (_) {}
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }
}

class _IslandHeader extends StatelessWidget {
  final bool isLoggedIn;
  final dynamic user;
  final bool viewOnly;
  final VoidCallback onToggleMode;
  final bool isTablet;

  const _IslandHeader({
    required this.isLoggedIn,
    required this.user,
    required this.viewOnly,
    required this.onToggleMode,
    required this.isTablet,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_AppColors.onPrimary, _AppColors.primaryContainer],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, isTablet ? 24 : 16, 20, isTablet ? 32 : 20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('🏝️ HomePets', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _AppColors.primary)),
                if (isLoggedIn && user != null)
                  Row(
                    children: [
                      _ClayButton(
                        icon: viewOnly ? Icons.visibility : Icons.admin_panel_settings,
                        label: viewOnly ? '观看' : '管理',
                        color: viewOnly ? _AppColors.tertiary : _AppColors.secondary,
                        onPressed: onToggleMode,
                      ),
                      const SizedBox(width: 8),
                      _UserBadge(name: user.nickname),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: _AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: _AppColors.primary.withAlpha(40), blurRadius: 12, offset: const Offset(0, 4))],
              ),
              child: Row(
                children: [
                  const Text('🌊', style: TextStyle(fontSize: 28)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(isLoggedIn ? '欢迎回到宠物岛！' : '欢迎来到宠物岛！', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _AppColors.onSurface)),
                        Text(isLoggedIn ? '你的宠物们在等你哦~' : '登录后开始你的宠物冒险', style: const TextStyle(fontSize: 12, color: _AppColors.onSurfaceVariant)),
                      ],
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

class _PetIslandCard extends StatelessWidget {
  final Pet pet;
  final List<dynamic> equippedItems;
  final VoidCallback onTap;

  const _PetIslandCard({required this.pet, required this.equippedItems, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: _AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(color: _AppColors.primary.withAlpha(25), blurRadius: 8, offset: const Offset(0, 4)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              ...equippedItems
                  .where((item) => item['category'] == 'background')
                  .map((item) => Positioned.fill(
                        child: FittedBox(
                          fit: BoxFit.cover,
                          child: Opacity(opacity: 0.15, child: Text(item['emoji'] ?? '', style: const TextStyle(fontSize: 200))),
                        ),
                      )),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    PetAvatar(pet: pet, size: 52),
                    const SizedBox(height: 8),
                    Text(pet.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _AppColors.onSurface), maxLines: 1, overflow: TextOverflow.ellipsis),
                    if (pet.ownerNickname != null)
                      Text(pet.ownerNickname!, style: const TextStyle(fontSize: 11, color: _AppColors.onSurfaceVariant)),
                    const SizedBox(height: 8),
                    if (pet.isEgg)
                      _LevelBadge(text: '🥚 ${pet.levelName}', color: _AppColors.secondaryContainer)
                    else
                      _LevelBadge(text: pet.levelName, color: _AppColors.tertiaryContainer),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: pet.progress,
                        minHeight: 6,
                        backgroundColor: _AppColors.surfaceContainerHigh,
                        valueColor: AlwaysStoppedAnimation(pet.isEgg ? _AppColors.secondary : _AppColors.primary),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      pet.isEgg ? '${pet.experience}/${pet.levelThreshold} 孵化' : '${pet.experience}/${pet.levelThreshold ?? "∞"}',
                      style: const TextStyle(fontSize: 10, color: _AppColors.onSurfaceVariant),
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

class _PetCard extends StatelessWidget {
  final Pet pet;
  final bool isTablet;

  const _PetCard({required this.pet, required this.isTablet});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: _AppColors.primary.withAlpha(25), blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(pet.displayEmoji, style: TextStyle(fontSize: isTablet ? 56 : 44)),
            const SizedBox(height: 6),
            Text(pet.name, style: TextStyle(fontSize: isTablet ? 17 : 14, fontWeight: FontWeight.w700, color: _AppColors.onSurface)),
            const SizedBox(height: 6),
            _LevelBadge(text: pet.levelName, color: _AppColors.secondaryContainer),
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
            Text('${pet.experience}/${pet.levelThreshold ?? "∞"}', style: const TextStyle(fontSize: 10, color: _AppColors.onSurfaceVariant)),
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
        boxShadow: [BoxShadow(color: color.withAlpha(80), blurRadius: 4, offset: const Offset(0, 2))],
      ),
      child: Text(text, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _AppColors.onSurface)),
    );
  }
}

class _ClayButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onPressed;

  const _ClayButton({required this.icon, required this.label, this.color = _AppColors.primary, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: _AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [BoxShadow(color: color.withAlpha(30), blurRadius: 6, offset: const Offset(0, 2))],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 4),
              Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}

class _UserBadge extends StatelessWidget {
  final String name;

  const _UserBadge({required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: _AppColors.primary.withAlpha(40), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('👤', style: TextStyle(fontSize: 14)),
          const SizedBox(width: 4),
          Text(name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _AppColors.primary)),
        ],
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
        boxShadow: [BoxShadow(color: _AppColors.primary.withAlpha(30), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Icon(icon, size: size * 0.5, color: _AppColors.onSurfaceVariant),
    );
  }
}
