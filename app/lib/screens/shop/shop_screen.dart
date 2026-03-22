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

class ShopScreen extends ConsumerStatefulWidget {
  const ShopScreen({super.key});

  @override
  ConsumerState<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends ConsumerState<ShopScreen> with SingleTickerProviderStateMixin {
  List<dynamic> _items = [];
  List<dynamic> _myItems = [];
  List<dynamic> _members = [];
  bool _loading = true;
  late TabController _tabController;
  String _selectedCategory = '';
  int? _selectedMemberId;
  int _selectedMemberPoints = 0;
  final _searchController = TextEditingController();
  bool _isGridView = true;

  final _categories = [
    {'key': '', 'label': '全部', 'icon': '🏪'},
    {'key': 'skin', 'label': '皮肤', 'icon': '🎨'},
    {'key': 'background', 'label': '背景', 'icon': '🌈'},
    {'key': 'clothes', 'label': '衣服', 'icon': '👕'},
    {'key': 'shoes', 'label': '鞋子', 'icon': '👟'},
    {'key': 'accessory', 'label': '饰品', 'icon': '💎'},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final user = ref.read(authProvider).user;
      final dio = ref.read(apiClientProvider).dio;
      final uidParams = _selectedMemberId != null ? {'user_id': _selectedMemberId} : <String, dynamic>{};
      final catParams = _selectedCategory.isNotEmpty ? {'category': _selectedCategory} : <String, dynamic>{};
      final itemParams = {...catParams, ...uidParams};
      final results = await Future.wait([
        dio.get('/api/shop/items', queryParameters: itemParams),
        dio.get('/api/shop/my-items', queryParameters: uidParams),
        if (user?.familyId != null) dio.get('/api/families/${user!.familyId}/members'),
      ]);
      setState(() {
        _items = results[0].data as List;
        _myItems = results[1].data as List;
        if (results.length > 2) {
          _members = results[2].data as List;
          if (_selectedMemberId == null && _members.isNotEmpty) {
            final me = _members.firstWhere((m) => m['id'] == user?.id, orElse: () => _members.first);
            _selectedMemberId = me['id'];
            _selectedMemberPoints = me['points'] ?? 0;
          } else if (_selectedMemberId != null) {
            final selected = _members.firstWhere((m) => m['id'] == _selectedMemberId, orElse: () => {'points': 0});
            _selectedMemberPoints = selected['points'] ?? 0;
          }
        }
      });
    } catch (_) {}
    finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _buyItem(int itemId, String name, int price) async {
    if (_selectedMemberPoints < price) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('积分不足')));
      return;
    }
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('确认购买'),
        content: Text('使用 $price 积分购买"$name"？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('购买')),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      final dio = ref.read(apiClientProvider).dio;
      final data = {'item_id': itemId};
      if (_selectedMemberId != null) data['for_user_id'] = _selectedMemberId!;
      final resp = await dio.post('/api/shop/buy', data: data);
      await ref.read(authProvider.notifier).refreshUser();
      await _loadData();
      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _tabController.animateTo(1);
        });
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('购买成功！剩余积分: ${resp.data['remaining_points']}')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('购买失败: $e')));
    }
  }

  Future<void> _equipItem(int userItemId, bool equip) async {
    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.post('/api/shop/${equip ? 'equip' : 'unequip'}/$userItemId');
      await _loadData();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(equip ? '装备成功' : '卸下成功')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('操作失败: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isLoggedIn = authState.isAuthenticated;

    return Scaffold(
      backgroundColor: _AppColors.background,
      body: Column(
        children: [
          // 岛屿主题头部
          _ShopHeader(
            isLoggedIn: isLoggedIn,
            points: _selectedMemberPoints,
            members: _members,
            selectedMemberId: _selectedMemberId,
            onMemberChanged: (id) {
              final member = _members.firstWhere((m) => m['id'] == id, orElse: () => {'points': 0});
              setState(() {
                _selectedMemberId = id;
                _selectedMemberPoints = member['points'] ?? 0;
              });
              _loadData();
            },
          ),
          // Tab 栏
          Container(
            color: _AppColors.background,
            child: TabBar(
              controller: _tabController,
              labelColor: _AppColors.primary,
              unselectedLabelColor: _AppColors.onSurfaceVariant,
              indicatorColor: _AppColors.primary,
              tabs: const [
                Tab(icon: Text('🏪', style: TextStyle(fontSize: 20)), text: '商店'),
                Tab(icon: Text('🎒', style: TextStyle(fontSize: 20)), text: '背包'),
              ],
            ),
          ),
          // 内容区域
          if (!isLoggedIn)
            Expanded(child: _buildGuestContent())
          else
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildShopTab(),
                  _buildBagTab(),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildGuestContent() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _ClayIcon(icon: Icons.store, size: 80),
          SizedBox(height: 16),
          Text('登录后可使用商店', style: TextStyle(fontSize: 18, color: _AppColors.onSurface, fontWeight: FontWeight.w600)),
          SizedBox(height: 8),
          Text('购买装扮让你的宠物更可爱', style: TextStyle(color: _AppColors.onSurfaceVariant)),
        ],
      ),
    );
  }

  Widget _buildShopTab() {
    if (_loading) return const Center(child: CircularProgressIndicator());

    return Column(
      children: [
        // 搜索栏
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: _AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: _AppColors.primary.withAlpha(20),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: '搜索商品...',
                      prefixIcon: const Icon(Icons.search, color: _AppColors.onSurfaceVariant),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                              },
                            )
                          : null,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              _SmallClayButton(
                icon: _isGridView ? Icons.grid_view : Icons.view_list,
                color: _AppColors.primary,
                onPressed: () => setState(() => _isGridView = !_isGridView),
              ),
            ],
          ),
        ),
        // 分类标签
        SizedBox(
          height: 44,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: _categories.length,
            itemBuilder: (context, index) {
              final cat = _categories[index];
              final selected = _selectedCategory == cat['key'];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _CategoryChip(
                  icon: cat['icon'] as String,
                  label: cat['label'] as String,
                  selected: selected,
                  onTap: () {
                    setState(() => _selectedCategory = cat['key'] as String);
                    _loadData();
                  },
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        // 商品列表
        Expanded(
          child: _isGridView ? _buildGridShop() : _buildListShop(),
        ),
      ],
    );
  }

  Widget _buildGridShop() {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.85,
      ),
      itemCount: _items.length,
      itemBuilder: (context, index) {
        final item = _items[index];
        final owned = item['owned'] == true;
        return _ShopItemCard(
          emoji: item['emoji'] ?? '🎁',
          name: item['name'],
          description: item['description'] ?? '',
          price: item['price'],
          owned: owned,
          onBuy: owned ? null : () => _buyItem(item['id'], item['name'], item['price']),
        );
      },
    );
  }

  Widget _buildListShop() {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _items.length,
      itemBuilder: (context, index) {
        final item = _items[index];
        final owned = item['owned'] == true;
        return _ShopItemListTile(
          emoji: item['emoji'] ?? '🎁',
          name: item['name'],
          description: item['description'] ?? '',
          price: item['price'],
          owned: owned,
          onBuy: owned ? null : () => _buyItem(item['id'], item['name'], item['price']),
        );
      },
    );
  }

  Widget _buildBagTab() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_myItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🎒', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 16),
            const Text('背包为空', style: TextStyle(fontSize: 16, color: _AppColors.onSurfaceVariant)),
            const SizedBox(height: 8),
            _ClayButton(
              icon: Icons.store,
              label: '去商店看看',
              onPressed: () => _tabController.animateTo(0),
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _myItems.length,
      itemBuilder: (context, index) {
        final item = _myItems[index];
        final equipped = item['equipped'] == true;
        return _BagItemCard(
          emoji: item['item_emoji'] ?? '🎁',
          name: item['item_name'] ?? '',
          category: item['category'] ?? '',
          equipped: equipped,
          onEquip: () => _equipItem(item['id'], !equipped),
        );
      },
    );
  }
}

// ============ 商店主题组件 ============

class _ShopHeader extends StatelessWidget {
  final bool isLoggedIn;
  final int points;
  final List<dynamic> members;
  final int? selectedMemberId;
  final ValueChanged<int?> onMemberChanged;

  const _ShopHeader({
    required this.isLoggedIn,
    required this.points,
    required this.members,
    required this.selectedMemberId,
    required this.onMemberChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_AppColors.secondaryContainer, _AppColors.onPrimary],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '🏝️ 宠物精品店',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: _AppColors.secondary,
                    ),
                  ),
                  if (isLoggedIn)
                    Row(
                      children: [
                        if (members.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              color: _AppColors.surface,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: DropdownButton<int>(
                              value: selectedMemberId,
                              underline: const SizedBox(),
                              isDense: true,
                              items: members.map<DropdownMenuItem<int>>((m) => DropdownMenuItem(
                                value: m['id'] as int,
                                child: Text(m['nickname'], style: const TextStyle(fontSize: 12)),
                              )).toList(),
                              onChanged: onMemberChanged,
                            ),
                          ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: _AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: _AppColors.secondary.withAlpha(40),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              const Text('💰', style: TextStyle(fontSize: 16)),
                              const SizedBox(width: 4),
                              Text(
                                '$points',
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _AppColors.secondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? _AppColors.primaryContainer : _AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: (selected ? _AppColors.primary : _AppColors.onSurface).withAlpha(25),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(icon, style: const TextStyle(fontSize: 14)),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selected ? _AppColors.primary : _AppColors.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShopItemCard extends StatelessWidget {
  final String emoji;
  final String name;
  final String description;
  final int price;
  final bool owned;
  final VoidCallback? onBuy;

  const _ShopItemCard({
    required this.emoji,
    required this.name,
    required this.description,
    required this.price,
    required this.owned,
    this.onBuy,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 44)),
            const SizedBox(height: 8),
            Text(
              name,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _AppColors.onSurface),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                description,
                style: const TextStyle(fontSize: 11, color: _AppColors.onSurfaceVariant),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 10),
            if (owned)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: _AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text('已拥有', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _AppColors.primary)),
              )
            else
              _BuyButton(price: price, onPressed: onBuy),
          ],
        ),
      ),
    );
  }
}

class _ShopItemListTile extends StatelessWidget {
  final String emoji;
  final String name;
  final String description;
  final int price;
  final bool owned;
  final VoidCallback? onBuy;

  const _ShopItemListTile({
    required this.emoji,
    required this.name,
    required this.description,
    required this.price,
    required this.owned,
    this.onBuy,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: _AppColors.secondaryContainer.withAlpha(100),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(child: Text(emoji, style: const TextStyle(fontSize: 28))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _AppColors.onSurface)),
                if (description.isNotEmpty)
                  Text(description, style: const TextStyle(fontSize: 12, color: _AppColors.onSurfaceVariant)),
              ],
            ),
          ),
          if (owned)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _AppColors.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text('已拥有', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _AppColors.primary)),
            )
          else
            _BuyButton(price: price, onPressed: onBuy),
        ],
      ),
    );
  }
}

class _BuyButton extends StatelessWidget {
  final int price;
  final VoidCallback? onPressed;

  const _BuyButton({required this.price, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: onPressed != null ? _AppColors.secondaryContainer : _AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(12),
          boxShadow: onPressed != null
              ? [
                  BoxShadow(
                    color: _AppColors.secondary.withAlpha(40),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('💰', style: TextStyle(fontSize: 14)),
            const SizedBox(width: 4),
            Text(
              '$price',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: onPressed != null ? _AppColors.secondary : _AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BagItemCard extends StatelessWidget {
  final String emoji;
  final String name;
  final String category;
  final bool equipped;
  final VoidCallback onEquip;

  const _BagItemCard({
    required this.emoji,
    required this.name,
    required this.category,
    required this.equipped,
    required this.onEquip,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: equipped ? _AppColors.primaryContainer.withAlpha(100) : _AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: (equipped ? _AppColors.primary : _AppColors.onSurface).withAlpha(20),
            blurRadius: 8,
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
              color: equipped ? _AppColors.primaryContainer : _AppColors.secondaryContainer.withAlpha(100),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(child: Text(emoji, style: const TextStyle(fontSize: 28))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _AppColors.onSurface)),
                Text(category, style: const TextStyle(fontSize: 12, color: _AppColors.onSurfaceVariant)),
              ],
            ),
          ),
          _ClayButton(
            icon: equipped ? Icons.check : Icons.auto_awesome,
            label: equipped ? '已装备' : '装备',
            color: equipped ? _AppColors.primary : _AppColors.tertiary,
            onPressed: onEquip,
          ),
        ],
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
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: color.withAlpha(40),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 4),
              Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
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
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: _AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: color.withAlpha(30),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(icon, size: 20, color: color),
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
            color: _AppColors.secondary.withAlpha(30),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(icon, size: size * 0.5, color: _AppColors.onSurfaceVariant),
    );
  }
}
