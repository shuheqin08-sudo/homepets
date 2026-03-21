import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';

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
          // Set default selected member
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
        // Switch to backpack tab after rebuild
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
    final user = authState.user;
    final isLoggedIn = authState.isAuthenticated;

    if (!isLoggedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('商店')),
        body: const Center(child: Text('登录后可使用商店')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('商店'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [Tab(text: '商店'), Tab(text: '我的背包')],
        ),
        actions: [
          // Member selector
          if (_members.isNotEmpty)
            DropdownButton<int>(
              value: _selectedMemberId,
              underline: const SizedBox(),
              items: _members.map<DropdownMenuItem<int>>((m) => DropdownMenuItem(
                value: m['id'] as int,
                child: Text(m['nickname'], style: const TextStyle(fontSize: 13)),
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
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: Colors.green[50], borderRadius: BorderRadius.circular(12)),
                child: Text('💰 $_selectedMemberPoints', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
              ),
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
        // Category filter
        SizedBox(
          height: 44,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            itemCount: _categories.length,
            itemBuilder: (context, index) {
              final cat = _categories[index];
              final selected = _selectedCategory == cat['key'];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FilterChip(
                  selected: selected,
                  label: Text('${cat['icon']} ${cat['label']}'),
                  onSelected: (_) {
                    setState(() => _selectedCategory = cat['key'] as String);
                    _loadData();
                  },
                ),
              );
            },
          ),
        ),
        // Items grid
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: _items.length,
                  itemBuilder: (context, index) {
                    final item = _items[index];
                    final owned = item['owned'] == true;
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(item['emoji'] ?? '🎁', style: const TextStyle(fontSize: 40)),
                            const SizedBox(height: 6),
                            Text(item['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), textAlign: TextAlign.center),
                            const SizedBox(height: 2),
                            Text(item['description'] ?? '', style: TextStyle(fontSize: 11, color: Colors.grey[500]), maxLines: 1, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 6),
                            if (owned)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(color: Colors.green[50], borderRadius: BorderRadius.circular(10)),
                                child: const Text('已拥有', style: TextStyle(color: Colors.green, fontSize: 12)),
                              )
                            else
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton.tonal(
                                  onPressed: () => _buyItem(item['id'], item['name'], item['price']),
                                  child: Text('💰 ${item['price']}'),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildBagTab() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_myItems.isEmpty) return const Center(child: Text('背包为空，快去商店购买吧！'));
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _myItems.length,
      itemBuilder: (context, index) {
        final item = _myItems[index];
        final equipped = item['equipped'] == true;
        return Card(
          child: ListTile(
            leading: Text(item['item_emoji'] ?? '🎁', style: const TextStyle(fontSize: 28)),
            title: Text(item['item_name'] ?? ''),
            subtitle: Text(item['category'] ?? ''),
            trailing: equipped
                ? FilledButton(
                    onPressed: () => _equipItem(item['id'], false),
                    child: const Text('已装备'),
                  )
                : FilledButton.tonal(
                    onPressed: () => _equipItem(item['id'], true),
                    child: const Text('装备'),
                  ),
          ),
        );
      },
    );
  }
}
