import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../models/pet.dart';
import '../pet/pet_detail_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  List<Pet> _pets = [];
  bool _loading = false;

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
      final resp = await dio.get('/api/families/${user!.familyId}/pets');
      setState(() {
        _pets = (resp.data as List).map((e) => Pet.fromJson(e)).toList();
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('HomePets'),
        actions: [
          if (user != null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(child: Text(user.nickname)),
            ),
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
                              const Text('家庭宠物', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 12),
                              Expanded(
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    final cols = constraints.maxWidth > 600 ? 4 : 2;
                                    return GridView.builder(
                                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: cols,
                                        crossAxisSpacing: 12,
                                        mainAxisSpacing: 12,
                                        childAspectRatio: 0.8,
                                      ),
                                      itemCount: _pets.length,
                                      itemBuilder: (context, index) {
                                        final pet = _pets[index];
                                        return GestureDetector(
                                          onTap: () => Navigator.push(
                                            context,
                                            MaterialPageRoute(builder: (_) => PetDetailScreen(pet: pet)),
                                          ).then((_) => _loadPets()),
                                          child: Card(
                                            elevation: 2,
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                            child: Padding(
                                              padding: const EdgeInsets.all(12),
                                              child: Column(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                children: [
                                                  Text(pet.emoji ?? '🐾', style: const TextStyle(fontSize: 48)),
                                                  const SizedBox(height: 4),
                                                  Text(pet.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                                                  Text(pet.ownerNickname ?? '', style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                                                  const SizedBox(height: 4),
                                                  if (pet.isEgg)
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                      decoration: BoxDecoration(color: Colors.amber[50], borderRadius: BorderRadius.circular(10)),
                                                      child: const Text('🥚 宠物蛋', style: TextStyle(fontSize: 11, color: Colors.amber)),
                                                    )
                                                  else
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                      decoration: BoxDecoration(color: Colors.orange[50], borderRadius: BorderRadius.circular(10)),
                                                      child: Text('Lv.${pet.level}', style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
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
}
