import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../models/pet.dart';
import '../pet/pet_detail_screen.dart';
import '../../widgets/pet_avatar.dart';

// Sample pets for guest mode
final List<Pet> _samplePets = [
  Pet(id: -1, name: '咪咪', petType: 'cat', petForm: 'pet', level: 3, experience: 250, ownerId: 0, familyId: 0, levelThreshold: 500, nextLevelImage: null, emoji: '🐱'),
  Pet(id: -2, name: '旺财', petType: 'dog', petForm: 'pet', level: 2, experience: 150, ownerId: 0, familyId: 0, levelThreshold: 250, nextLevelImage: null, emoji: '🐶'),
  Pet(id: -3, name: '小白', petType: 'rabbit', petForm: 'pet', level: 4, experience: 600, ownerId: 0, familyId: 0, levelThreshold: 1000, nextLevelImage: null, emoji: '🐰'),
  Pet(id: -4, name: '小翠', petType: 'bird', petForm: 'pet', level: 1, experience: 50, ownerId: 0, familyId: 0, levelThreshold: 100, nextLevelImage: null, emoji: '🐦'),
  Pet(id: -5, name: '龟仙人', petType: 'turtle', petForm: 'pet', level: 5, experience: 1200, ownerId: 0, familyId: 0, levelThreshold: null, nextLevelImage: null, emoji: '🐢'),
  Pet(id: -6, name: '小金', petType: 'fish', petForm: 'pet', level: 2, experience: 180, ownerId: 0, familyId: 0, levelThreshold: 250, nextLevelImage: null, emoji: '🐠'),
];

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
        // Parse equipped items: {userId: [{emoji, category, name}]}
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

    // Guest mode: show 6 sample pets
    if (!isLoggedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('HomePets')),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('宠物展示', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('登录后可创建自己的宠物', style: TextStyle(fontSize: 13, color: Colors.grey[500])),
              const SizedBox(height: 12),
              Expanded(
                child: GridView.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: isTablet ? 3 : 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: _samplePets.length,
                  itemBuilder: (context, index) {
                    final pet = _samplePets[index];
                    return Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(pet.displayEmoji ?? '🐾', style: TextStyle(fontSize: isTablet ? 64 : 48)),
                            const SizedBox(height: 4),
                            Text(pet.name, style: TextStyle(fontSize: isTablet ? 18 : 15, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(color: Colors.orange[50], borderRadius: BorderRadius.circular(10)),
                              child: Text('pet.levelName', style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: pet.progress,
                                minHeight: 6,
                                backgroundColor: Colors.grey[200],
                                valueColor: const AlwaysStoppedAnimation(Colors.orange),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text('${pet.experience}/${pet.levelThreshold ?? "∞"}', style: TextStyle(fontSize: 10, color: Colors.grey[500])),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('HomePets'),
        actions: [
          if (user != null) ...[
            // Mode toggle button
            IconButton(
              icon: Icon(
                authState.viewOnly ? Icons.visibility : Icons.admin_panel_settings,
                color: authState.viewOnly ? Colors.blue : Colors.orange,
              ),
              tooltip: authState.viewOnly ? '观看模式' : '管理员模式',
              onPressed: () => ref.read(authProvider.notifier).toggleViewOnly(),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Center(child: Text(user.nickname)),
            ),
          ],
        ],
      ),
      body: user?.familyId == null
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.pets, size: 80, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('还没有家庭组', style: TextStyle(fontSize: 18)),
                  SizedBox(height: 8),
                  Text('请在"家庭"页面创建或加入家庭组'),
                ],
              ),
            )
          : _loading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _loadPets,
                  child: _pets.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 200),
                            Center(child: Text('🥚', style: TextStyle(fontSize: 64))),
                            SizedBox(height: 16),
                            Center(child: Text('还没有宠物蛋', style: TextStyle(fontSize: 16, color: Colors.grey))),
                            SizedBox(height: 8),
                            Center(child: Text('创建家庭组或添加成员后会自动获得宠物蛋', style: TextStyle(color: Colors.grey))),
                          ],
                        )
                      : Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: GestureDetector(
                                      onLongPress: (user?.isAdmin == true && !authState.viewOnly) ? _editTitle : null,
                                      child: Row(
                                        children: [
                                          Flexible(child: Text(_petTitle, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
                                          if (user?.isAdmin == true && !authState.viewOnly)
                                            const Padding(
                                              padding: EdgeInsets.only(left: 4),
                                              child: Icon(Icons.edit, size: 16, color: Colors.grey),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(_sortAsc ? Icons.arrow_upward : Icons.arrow_downward, color: Colors.orange),
                                    tooltip: _sortAsc ? '低等级在前' : '高等级在前',
                                    onPressed: () => setState(() => _sortAsc = !_sortAsc),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Expanded(
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    final cols = constraints.maxWidth > 600 ? 4 : 2;
                                    final sorted = List<Pet>.from(_pets)
                                      ..sort((a, b) => _sortAsc
                                          ? a.level.compareTo(b.level)
                                          : b.level.compareTo(a.level));
                                    return GridView.builder(
                                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: cols,
                                        crossAxisSpacing: 12,
                                        mainAxisSpacing: 12,
                                        childAspectRatio: 0.8,
                                      ),
                                      itemCount: sorted.length,
                                      itemBuilder: (context, index) {
                                        final pet = sorted[index];
                                        return GestureDetector(
                                          onTap: () => Navigator.push(
                                            context,
                                            MaterialPageRoute(builder: (_) => PetDetailScreen(pet: pet)),
                                          ).then((_) => _loadPets()),
                                          child: Card(
                                            elevation: 2,
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                            clipBehavior: Clip.antiAlias,
                                            child: Stack(
                                              children: [
                                                // Equipped background
                                                ...(_equippedItems[pet.ownerId] ?? [])
                                                    .where((item) => item['category'] == 'background')
                                                    .map((item) => Positioned.fill(
                                                          child: FittedBox(
                                                            fit: BoxFit.cover,
                                                            child: Opacity(
                                                              opacity: 0.25,
                                                              child: Text(item['emoji'] ?? '', style: const TextStyle(fontSize: 200)),
                                                            ),
                                                          ),
                                                        )),
                                                // Equipped accessories (small icons)
                                                ...(_equippedItems[pet.ownerId] ?? [])
                                                    .where((item) => item['category'] == 'accessory' || item['category'] == 'clothes' || item['category'] == 'shoes')
                                                    .toList()
                                                    .asMap()
                                                    .entries
                                                    .map((entry) => Positioned(
                                                          top: 4,
                                                          right: 4 + entry.key * 22,
                                                          child: Text(entry.value['emoji'] ?? '', style: const TextStyle(fontSize: 16)),
                                                        )),
                                                Padding(
                                                  padding: const EdgeInsets.all(12),
                                                  child: Column(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                children: [
                                                  PetAvatar(pet: pet, size: 48),
                                                  const SizedBox(height: 4),
                                                  Text(pet.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                                                  Text(pet.ownerNickname ?? '', style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                                                  const SizedBox(height: 4),
                                                  if (pet.isEgg)
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                      decoration: BoxDecoration(color: Colors.amber[50], borderRadius: BorderRadius.circular(10)),
                                                      child: Text('🥚 ${pet.levelName}', style: TextStyle(fontSize: 11, color: Colors.amber)),
                                                    )
                                                  else
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                      decoration: BoxDecoration(color: Colors.orange[50], borderRadius: BorderRadius.circular(10)),
                                                      child: Text(pet.levelName, style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                                                    ),
                                                  const SizedBox(height: 6),
                                                  ClipRRect(
                                                    borderRadius: BorderRadius.circular(4),
                                                    child: LinearProgressIndicator(
                                                      value: pet.progress,
                                                      minHeight: 6,
                                                      backgroundColor: Colors.grey[200],
                                                      valueColor: const AlwaysStoppedAnimation(Colors.orange),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    pet.isEgg ? '${pet.experience}/${pet.levelThreshold} 孵化' : '${pet.experience}/${pet.levelThreshold ?? "∞"}',
                                                    style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                      },
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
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
