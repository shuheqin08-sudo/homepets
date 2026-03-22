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
  static const surfaceContainerHigh = Color(0xFFEAE2CB);
  static const onSurface = Color(0xFF322F22);
  static const onSurfaceVariant = Color(0xFF5F5B4D);
}

class IslandShopScreen extends ConsumerStatefulWidget {
  const IslandShopScreen({super.key});

  @override
  ConsumerState<IslandShopScreen> createState() => _IslandShopScreenState();
}

class _IslandShopScreenState extends ConsumerState<IslandShopScreen> {
  final _categories = [
    {'key': 'background', 'label': '背景', 'icon': '🏝️'},
    {'key': 'accessory', 'label': '配饰', 'icon': '💎'},
    {'key': 'food', 'label': '食物', 'icon': '🍎'},
    {'key': 'toy', 'label': '玩具', 'icon': '🧸'},
  ];
  String _selectedCategory = 'background';
  List<dynamic> _items = [];
  bool _loading = true;
  int _userPoints = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final user = ref.read(authProvider).user;
      final dio = ref.read(apiClientProvider).dio;
      final results = await Future.wait([
        dio.get('/api/shop/items', queryParameters: {'category': _selectedCategory}),
        if (user?.id != null) dio.get('/api/users/${user!.id}/points'),
      ]);
      setState(() {
        _items = results[0].data as List;
        if (results.length > 1) {
          _userPoints = results[1].data['points'] ?? 0;
        }
      });
    } catch (_) {}
    finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _buyItem(int itemId, String name, int price) async {
    if (_userPoints < price) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('金币不足')));
      return;
    }
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('确认购买'),
        content: Text('使用 $price 金币购买"$name"？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('购买')),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.post('/api/shop/buy', data: {'item_id': itemId});
      await _loadData();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('购买成功！')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('购买失败: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isLoggedIn = authState.isAuthenticated;

    if (!isLoggedIn) {
      return Scaffold(
        backgroundColor: _AppColors.background,
        appBar: AppBar(title: const Text('岛屿商店')),
        body: const Center(child: Text('登录后可使用商店')),
      );
    }

    return Scaffold(
      backgroundColor: _AppColors.background,
      body: SafeArea(
        child: Row(
          children: [
            // Left sidebar - categories
            Container(
              width: 200,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [_AppColors.onPrimary, _AppColors.primaryContainer],
                ),
                boxShadow: [
                  BoxShadow(
                    color: _AppColors.primary.withAlpha(25),
                    blurRadius: 8,
                    offset: const Offset(2, 0),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(20),
                    child: const Column(
                      children: [
                        Text('🏝️', style: TextStyle(fontSize: 48)),
                        SizedBox(height: 8),
                        Text(
                          '岛屿商店',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: _AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Points display
                  _ClayPointsBadge(points: _userPoints),
                  const SizedBox(height: 20),
                  // Categories
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: _categories.length,
                      itemBuilder: (context, index) {
                        final cat = _categories[index];
                        final selected = _selectedCategory == cat['key'];
                        return _CategoryTile(
                          icon: cat['icon']!,
                          label: cat['label']!,
                          selected: selected,
                          onTap: () {
                            setState(() => _selectedCategory = cat['key']!);
                            _loadData();
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            // Right content - items grid
            Expanded(
              child: Column(
                children: [
                  // Top bar
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: _AppColors.surface,
                      boxShadow: [
                        BoxShadow(
                          color: _AppColors.primary.withAlpha(15),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Text(
                          '${_categories.firstWhere((c) => c['key'] == _selectedCategory)['icon']} ${_categories.firstWhere((c) => c['key'] == _selectedCategory)['label']}',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: _AppColors.onSurface,
                          ),
                        ),
                        const Spacer(),
                        _ClayButton(
                          icon: Icons.refresh,
                          label: '刷新',
                          onPressed: _loadData,
                        ),
                      ],
                    ),
                  ),
                  // Items grid
                  Expanded(
                    child: _loading
                        ? const Center(child: CircularProgressIndicator())
                        : _items.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Text('🏝️', style: TextStyle(fontSize: 64)),
                                    const SizedBox(height: 16),
                                    Text(
                                      '该分类暂无商品',
                                      style: TextStyle(
                                        fontSize: 18,
                                        color: _AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : GridView.builder(
                                padding: const EdgeInsets.all(20),
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 3,
                                  crossAxisSpacing: 16,
                                  mainAxisSpacing: 16,
                                  childAspectRatio: 0.85,
                                ),
                                itemCount: _items.length,
                                itemBuilder: (context, index) {
                                  final item = _items[index];
                                  final owned = item['owned'] == true;
                                  return _IslandItemCard(
                                    item: item,
                                    owned: owned,
                                    onBuy: () => _buyItem(item['id'], item['name'], item['price']),
                                  );
                                },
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

class _CategoryTile extends StatelessWidget {
  final String icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? _AppColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: _AppColors.primary.withAlpha(25),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Text(icon, style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? _AppColors.primary : _AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IslandItemCard extends StatelessWidget {
  final dynamic item;
  final bool owned;
  final VoidCallback onBuy;

  const _IslandItemCard({
    required this.item,
    required this.owned,
    required this.onBuy,
  });

  @override
  build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _AppColors.primary.withAlpha(25),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
          const BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 2,
            offset: Offset(0, -1),
            spreadRadius: 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: [
            // Item display
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      _AppColors.primaryContainer.withAlpha(50),
                      _AppColors.primaryContainer.withAlpha(20),
                    ],
                  ),
                ),
                child: Center(
                  child: Text(
                    item['emoji'] ?? '🎁',
                    style: const TextStyle(fontSize: 64),
                  ),
                ),
              ),
            ),
            // Item info
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Text(
                    item['name'] ?? '未知物品',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: _AppColors.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item['description'] ?? '',
                    style: const TextStyle(
                      fontSize: 12,
                      color: _AppColors.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  if (owned)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: _AppColors.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        '已拥有',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      child: _ClayBuyButton(
                        price: item['price'] ?? 0,
                        onPressed: onBuy,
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

class _ClayPointsBadge extends StatelessWidget {
  final int points;

  const _ClayPointsBadge({required this.points});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: _AppColors.secondaryContainer,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _AppColors.secondary.withAlpha(30),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🪙', style: TextStyle(fontSize: 20)),
          const SizedBox(width: 8),
          Text(
            '$points',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: _AppColors.secondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ClayButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const _ClayButton({
    required this.icon,
    required this.label,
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
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: _AppColors.primary.withAlpha(30),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: _AppColors.primary),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClayBuyButton extends StatelessWidget {
  final int price;
  final VoidCallback onPressed;

  const _ClayBuyButton({required this.price, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: _AppColors.secondaryContainer,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: _AppColors.secondary.withAlpha(30),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('🪙', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 4),
              Text(
                '$price',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _AppColors.secondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}