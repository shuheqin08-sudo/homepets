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
  static const background = Color(0xFFFDF6E3);
  static const surface = Color(0xFFFDF6E3);
  static const surfaceContainer = Color(0xFFEFE8D2);
  static const surfaceContainerHigh = Color(0xFFEAE2CB);
  static const onSurface = Color(0xFF322F22);
  static const onSurfaceVariant = Color(0xFF5F5B4D);
}

class PetStudioScreen extends ConsumerStatefulWidget {
  final Pet pet;
  
  const PetStudioScreen({super.key, required this.pet});

  @override
  ConsumerState<PetStudioScreen> createState() => _PetStudioScreenState();
}

class _PetStudioScreenState extends ConsumerState<PetStudioScreen> {
  late Pet _pet;
  bool _loading = false;
  List<Map<String, dynamic>> _equipment = [];
  Map<String, dynamic> _equippedItems = {};

  @override
  void initState() {
    super.initState();
    _pet = widget.pet;
    _loadPetData();
    _loadEquipment();
  }

  Future<void> _loadPetData() async {
    setState(() => _loading = true);
    try {
      final dio = ref.read(apiClientProvider).dio;
      final resp = await dio.get('/api/pets/${_pet.id}');
      setState(() => _pet = Pet.fromJson(resp.data));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('加载宠物数据失败: $e')),
        );
      }
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _loadEquipment() async {
    try {
      final dio = ref.read(apiClientProvider).dio;
      final resp = await dio.get('/api/pets/${_pet.id}/equipment');
      setState(() {
        _equipment = (resp.data['available'] as List).cast<Map<String, dynamic>>();
        _equippedItems = Map<String, dynamic>.from(resp.data['equipped'] ?? {});
      });
    } catch (e) {
      // 静默处理，使用模拟数据
      _loadMockEquipment();
    }
  }

  void _loadMockEquipment() {
    setState(() {
      _equipment = [
        {'id': 1, 'name': '小帽子', 'type': 'hat', 'emoji': '🎩', 'rarity': 'common'},
        {'id': 2, 'name': '蝴蝶结', 'type': 'accessory', 'emoji': '🎀', 'rarity': 'common'},
        {'id': 3, 'name': '眼镜', 'type': 'glasses', 'emoji': '👓', 'rarity': 'uncommon'},
        {'id': 4, 'name': '围巾', 'type': 'scarf', 'emoji': '🧣', 'rarity': 'common'},
        {'id': 5, 'name': '皇冠', 'type': 'hat', 'emoji': '👑', 'rarity': 'rare'},
        {'id': 6, 'name': '项链', 'type': 'necklace', 'emoji': '📿', 'rarity': 'uncommon'},
        {'id': 7, 'name': '背包', 'type': 'backpack', 'emoji': '🎒', 'rarity': 'common'},
        {'id': 8, 'name': '手表', 'type': 'watch', 'emoji': '⌚', 'rarity': 'uncommon'},
      ];
      _equippedItems = {
        'hat': _equipment[0],
        'accessory': _equipment[1],
      };
    });
  }

  Future<void> _equipItem(Map<String, dynamic> item) async {
    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.post('/api/pets/${_pet.id}/equipment/${item['id']}/equip');
      setState(() {
        _equippedItems[item['type']] = item;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已装备 ${item['name']}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('装备失败: $e')),
        );
      }
    }
  }

  Future<void> _unequipItem(String slotType) async {
    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.post('/api/pets/${_pet.id}/equipment/$slotType/unequip');
      setState(() {
        _equippedItems.remove(slotType);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已卸下装备')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('卸下失败: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AppColors.background,
      appBar: AppBar(
        title: Text('${_pet.name} - 工作室'),
        backgroundColor: _AppColors.primary,
        foregroundColor: _AppColors.onPrimary,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // 宠物装扮区域
                Expanded(
                  flex: 3,
                  child: _buildPetDisplayArea(),
                ),
                // 装备槽位展示
                Expanded(
                  flex: 2,
                  child: _buildEquipmentSlots(),
                ),
                // 装备选择面板
                Expanded(
                  flex: 3,
                  child: _buildEquipmentPanel(),
                ),
              ],
            ),
    );
  }

  Widget _buildPetDisplayArea() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _AppColors.primaryContainer.withOpacity(0.3),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(40),
          bottomRight: Radius.circular(40),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // 宠物头像和装备
          Stack(
            alignment: Alignment.center,
            children: [
              // 背景装饰
              Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  color: _AppColors.primaryContainer,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: _AppColors.primary.withOpacity(0.2),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
              ),
              // 宠物头像
              PetAvatar(pet: _pet, size: 120),
              // 装备显示
              ..._buildEquippedItemsOnPet(),
            ],
          ),
          const SizedBox(height: 16),
          
          // 宠物名称
          Text(
            _pet.name,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: _AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          
          // 等级标签
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: _AppColors.secondaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _pet.levelName,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _AppColors.secondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildEquippedItemsOnPet() {
    final widgets = <Widget>[];
    
    // 帽子位置
    if (_equippedItems.containsKey('hat')) {
      widgets.add(
        Positioned(
          top: 20,
          child: Text(
            _equippedItems['hat']['emoji'] as String,
            style: const TextStyle(fontSize: 40),
          ),
        ),
      );
    }
    
    // 配饰位置
    if (_equippedItems.containsKey('accessory')) {
      widgets.add(
        Positioned(
          bottom: 40,
          right: 30,
          child: Text(
            _equippedItems['accessory']['emoji'] as String,
            style: const TextStyle(fontSize: 30),
          ),
        ),
      );
    }
    
    // 眼镜位置
    if (_equippedItems.containsKey('glasses')) {
      widgets.add(
        Positioned(
          top: 80,
          child: Text(
            _equippedItems['glasses']['emoji'] as String,
            style: const TextStyle(fontSize: 25),
          ),
        ),
      );
    }
    
    return widgets;
  }

  Widget _buildEquipmentSlots() {
    final slots = [
      {'type': 'hat', 'name': '帽子', 'icon': Icons.emoji_objects},
      {'type': 'accessory', 'name': '配饰', 'icon': Icons.auto_awesome},
      {'type': 'glasses', 'name': '眼镜', 'icon': Icons.remove_red_eye},
      {'type': 'scarf', 'name': '围巾', 'icon': Icons.ac_unit},
      {'type': 'necklace', 'name': '项链', 'icon': Icons.brightness_5},
      {'type': 'backpack', 'name': '背包', 'icon': Icons.backpack},
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '装备槽位',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: _AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 6,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: slots.length,
              itemBuilder: (context, index) {
                final slot = slots[index];
                final isEquipped = _equippedItems.containsKey(slot['type']);
                final item = _equippedItems[slot['type']];
                
                return GestureDetector(
                  onTap: isEquipped 
                      ? () => _unequipItem(slot['type'] as String)
                      : null,
                  child: Container(
                    decoration: BoxDecoration(
                      color: isEquipped 
                          ? _AppColors.primaryContainer 
                          : _AppColors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isEquipped 
                            ? _AppColors.primary 
                            : _AppColors.onSurfaceVariant.withOpacity(0.2),
                        width: 2,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (isEquipped)
                          Text(
                            item['emoji'] as String,
                            style: const TextStyle(fontSize: 24),
                          )
                        else
                          Icon(
                            slot['icon'] as IconData,
                            color: _AppColors.onSurfaceVariant.withOpacity(0.5),
                            size: 24,
                          ),
                        const SizedBox(height: 4),
                        Text(
                          slot['name'] as String,
                          style: TextStyle(
                            fontSize: 10,
                            color: isEquipped 
                                ? _AppColors.primary 
                                : _AppColors.onSurfaceVariant,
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
      ),
    );
  }

  Widget _buildEquipmentPanel() {
    final availableEquipment = _equipment.where((item) {
      return !_equippedItems.containsValue(item);
    }).toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _AppColors.surfaceContainer,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.checkroom, color: _AppColors.secondary),
              const SizedBox(width: 8),
              Text(
                '可选装备',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _AppColors.onSurface,
                ),
              ),
              const Spacer(),
              Text(
                '${availableEquipment.length} 件',
                style: TextStyle(
                  fontSize: 14,
                  color: _AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: availableEquipment.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 48,
                          color: _AppColors.onSurfaceVariant.withOpacity(0.5),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '暂无可选装备',
                          style: TextStyle(
                            color: _AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: availableEquipment.length,
                    itemBuilder: (context, index) {
                      final item = availableEquipment[index];
                      return _buildEquipmentCard(item);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEquipmentCard(Map<String, dynamic> item) {
    final rarityColor = _getRarityColor(item['rarity'] as String);
    
    return GestureDetector(
      onTap: () => _equipItem(item),
      child: Container(
        width: 120,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: _AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: rarityColor.withOpacity(0.5),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: rarityColor.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 装备图标
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: rarityColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  item['emoji'] as String,
                  style: const TextStyle(fontSize: 36),
                ),
              ),
            ),
            const SizedBox(height: 8),
            
            // 装备名称
            Text(
              item['name'] as String,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _AppColors.onSurface,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            
            // 稀有度标签
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: rarityColor.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _getRarityName(item['rarity'] as String),
                style: TextStyle(
                  fontSize: 10,
                  color: rarityColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getRarityColor(String rarity) {
    switch (rarity) {
      case 'common':
        return _AppColors.onSurfaceVariant;
      case 'uncommon':
        return _AppColors.tertiary;
      case 'rare':
        return _AppColors.secondary;
      case 'epic':
        return const Color(0xFF9C27B0);
      case 'legendary':
        return const Color(0xFFFF9800);
      default:
        return _AppColors.onSurfaceVariant;
    }
  }

  String _getRarityName(String rarity) {
    switch (rarity) {
      case 'common':
        return '普通';
      case 'uncommon':
        return '优秀';
      case 'rare':
        return '稀有';
      case 'epic':
        return '史诗';
      case 'legendary':
        return '传说';
      default:
        return '未知';
    }
  }
}