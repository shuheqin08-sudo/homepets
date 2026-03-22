import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';

class AppColors {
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

class PetShopScreen extends ConsumerStatefulWidget {
  const PetShopScreen({super.key});

  @override
  ConsumerState<PetShopScreen> createState() => _PetShopScreenState();
}

class _PetShopScreenState extends ConsumerState<PetShopScreen> with SingleTickerProviderStateMixin {
  List<dynamic> _items = [];
  List<dynamic> _myItems = [];
  List<dynamic> _members = [];
  bool _loading = true;
  late TabController _tabController;
  String _selectedCategory = '';
  int? _selectedMemberId;
  int _selectedMemberPoints = 0;

  final _categories = [
    {'key': '', 'label': '全部', 'icon': '🏪', 'color': AppColors.primary},
    {'key': 'food', 'label': '食物', 'icon': '🍖', 'color': AppColors.secondary},
    {'key': 'toy', 'label': '玩具', 'icon': '🧸', 'color': AppColors.tertiary},
    {'key': 'clothes', 'label': '服装', 'icon': '👕', 'color': AppColors.primaryContainer},
    {'key': 'accessory', 'label': '饰品', 'icon': '💎', 'color': AppColors.tertiaryContainer},
    {'key': 'house', 'label': '小屋', 'icon': '🏠', 'color': AppColors.secondaryContainer},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('积分不足'),
          backgroundColor: AppColors.secondary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      );
      return;
    }
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          '确认购买',
          style: TextStyle(color: AppColors.onSurface, fontWeight: FontWeight.bold),
        ),
        content: Text(
          '使用 $price 积分购买"$name"？',
          style: TextStyle(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('取消', style: TextStyle(color: AppColors.onSurfaceVariant)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: const Text('购买'),
          ),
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('购买成功！剩余积分: ${resp.data['remaining_points']}'),
            backgroundColor: AppColors.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('购买失败: $e'),
            backgroundColor: AppColors.secondary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        );
      }
    }
  }

  Future<void> _equipItem(int userItemId, bool equip) async {
    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.post('/api/shop/${equip ? 'equip' : 'unequip'}/$userItemId');
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(equip ? '装备成功' : '卸下成功'),
            backgroundColor: AppColors.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('操作失败: $e'),
            backgroundColor: AppColors.secondary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isLoggedIn = authState.isAuthenticated;

    if (!isLoggedIn) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('宠物商店'),
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.shop, size: 64, color: AppColors.onSurfaceVariant),
              const SizedBox(height: 16),
              Text(
                '登录后可使用商店',
                style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 18),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('宠物商店'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.secondaryContainer,
          labelColor: AppColors.onPrimary,
          unselectedLabelColor: AppColors.onPrimary.withValues(alpha: 0.7),
          tabs: const [
            Tab(icon: Icon(Icons.shop), text: '商店'),
            Tab(icon: Icon(Icons.backpack), text: '我的背包'),
          ],
        ),
        actions: [
          if (_members.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: DropdownButton<int>(
                value: _selectedMemberId,
                underline: const SizedBox(),
                dropdownColor: AppColors.surface,
                items: _members.map<DropdownMenuItem<int>>((m) => DropdownMenuItem(
                  value: m['id'] as int,
                  child: Text(
                    m['nickname'],
                    style: TextStyle(fontSize: 14, color: AppColors.onSurface),
                  ),
                )).toList(),
                onChanged: (v) {
                  if (v == null) return;
                  final member = _members.firstWhere((m) => m['id'] == v, orElse: () => {'points': 0});
                  setState(() {
                    _selectedMemberId = v;
                    _selectedMemberPoints = member['points'] ?? 0;
                  });
                  _loadData();
                },
              ),
            ),
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.secondaryContainer,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppColors.secondary.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                const Text('💰', style: TextStyle(fontSize: 16)),
                const SizedBox(width: 6),
                Text(
                  '$_selectedMemberPoints',
                  style: TextStyle(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildShopTab(),
          _buildBagTab(),
        ],
      ),
    );
  }

  Widget _buildShopTab() {
    return Column(
      children: [
        // Play-Doh style category buttons
        Container(
          height: 100,
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _categories.length,
            itemBuilder: (context, index) {
              final cat = _categories[index];
              final selected = _selectedCategory == cat['key'];
              return _buildCategoryButton(cat, selected);
            },
          ),
        ),
        // Items grid with Play-Doh style cards
        Expanded(
          child: _loading
              ? Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primary,
                    strokeWidth: 4,
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: _items.length,
                  itemBuilder: (context, index) {
                    final item = _items[index];
                    final owned = item['owned'] == true;
                    return _buildPlayDohItemCard(item, owned);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildCategoryButton(Map<String, dynamic> cat, bool selected) {
    final color = cat['color'] as Color;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedCategory = cat['key'] as String);
        _loadData();
      },
      child: Container(
        width: 80,
        margin: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? color : AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: (selected ? color : AppColors.onSurfaceVariant).withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
          border: selected ? Border.all(color: color, width: 3) : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              cat['icon'] as String,
              style: const TextStyle(fontSize: 28),
            ),
            const SizedBox(height: 8),
            Text(
              cat['label'] as String,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                color: selected ? AppColors.onPrimary : AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayDohItemCard(dynamic item, bool owned) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
          // Inner shadow for 3D effect
          BoxShadow(
            color: AppColors.primaryContainer.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
            spreadRadius: -2,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: owned ? null : () => _buyItem(item['id'], item['name'], item['price']),
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Play-Doh style emoji container
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      item['emoji'] ?? '🎁',
                      style: const TextStyle(fontSize: 36),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  item['name'],
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.onSurface,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  item['description'] ?? '',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                if (owned)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.2),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      '已拥有',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.secondaryContainer,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.secondary.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('💰', style: TextStyle(fontSize: 16)),
                        const SizedBox(width: 6),
                        Text(
                          '${item['price']}',
                          style: TextStyle(
                            color: AppColors.secondary,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBagTab() {
    if (_loading) {
      return Center(
        child: CircularProgressIndicator(
          color: AppColors.primary,
          strokeWidth: 4,
        ),
      );
    }
    if (_myItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.backpack, size: 64, color: AppColors.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(
              '背包为空',
              style: TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '快去商店购买吧！',
              style: TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 14,
              ),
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
        return _buildBagItemCard(item, equipped);
      },
    );
  }

  Widget _buildBagItemCard(dynamic item, bool equipped) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.1),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
        border: equipped ? Border.all(color: AppColors.primary, width: 3) : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _equipItem(item['id'], !equipped),
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Play-Doh style emoji container
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: equipped ? AppColors.primaryContainer : AppColors.surfaceContainer,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: (equipped ? AppColors.primary : AppColors.onSurfaceVariant).withValues(alpha: 0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      item['item_emoji'] ?? '🎁',
                      style: const TextStyle(fontSize: 28),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['item_name'] ?? '',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item['category'] ?? '',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                // Play-Doh style equip button
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: equipped ? AppColors.primary : AppColors.secondaryContainer,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: (equipped ? AppColors.primary : AppColors.secondary).withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Text(
                    equipped ? '已装备' : '装备',
                    style: TextStyle(
                      color: equipped ? AppColors.onPrimary : AppColors.secondary,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}