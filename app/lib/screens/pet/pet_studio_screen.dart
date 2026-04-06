import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/pet.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/pet_avatar.dart';

class _StudioColors {
  static const background = Color(0xFFF7F0DD);
  static const panel = Color(0xFFF0E6CF);
  static const panelBorder = Color(0xFFD8CBAB);
  static const text = Color(0xFF46361A);
  static const muted = Color(0xFF7A6B4E);
  static const green = Color(0xFF0B7A2A);
  static const greenDark = Color(0xFF05591E);
  static const stageTop = Color(0xFF8AF385);
  static const stageBottom = Color(0xFF43BF4A);
  static const blue = Color(0xFF2A84DE);
  static const red = Color(0xFFD94A34);
  static const gold = Color(0xFFE6BC49);
}

class PetStudioScreen extends ConsumerStatefulWidget {
  const PetStudioScreen({super.key, required this.pet});

  final Pet pet;

  @override
  ConsumerState<PetStudioScreen> createState() => _PetStudioScreenState();
}

class _PetStudioScreenState extends ConsumerState<PetStudioScreen> {
  static const _slotDefinitions = <Map<String, String>>[
    {'type': 'hat', 'label': '帽子'},
    {'type': 'accessory', 'label': '配饰'},
    {'type': 'glasses', 'label': '眼镜'},
    {'type': 'scarf', 'label': '围巾'},
    {'type': 'necklace', 'label': '项链'},
    {'type': 'backpack', 'label': '背包'},
    {'type': 'watch', 'label': '手表'},
  ];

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
      final response = await dio.get('/api/pets/${_pet.id}');
      if (!mounted) {
        return;
      }

      setState(
        () => _pet = Pet.fromJson(
          Map<String, dynamic>.from(response.data as Map),
        ),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('加载宠物状态失败：$e')));
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _loadEquipment() async {
    try {
      final dio = ref.read(apiClientProvider).dio;
      final response = await dio.get('/api/pets/${_pet.id}/equipment');
      if (!mounted) {
        return;
      }

      final data = Map<String, dynamic>.from(response.data as Map);
      final available = (data['available'] as List? ?? const [])
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      final equipped = (data['equipped'] as Map? ?? const {}).map(
        (key, value) =>
            MapEntry(key.toString(), Map<String, dynamic>.from(value as Map)),
      );

      setState(() {
        _equipment = available;
        _equippedItems = equipped;
      });
    } catch (_) {
      _loadMockEquipment();
    }
  }

  void _loadMockEquipment() {
    if (!mounted) {
      return;
    }

    setState(() {
      _equipment = [
        {
          'id': 1,
          'name': '星星帽',
          'type': 'hat',
          'emoji': '🎩',
          'rarity': 'common',
        },
        {
          'id': 2,
          'name': '蝴蝶结',
          'type': 'accessory',
          'emoji': '🎀',
          'rarity': 'common',
        },
        {
          'id': 3,
          'name': '小眼镜',
          'type': 'glasses',
          'emoji': '🕶',
          'rarity': 'uncommon',
        },
        {
          'id': 4,
          'name': '围巾',
          'type': 'scarf',
          'emoji': '🧣',
          'rarity': 'common',
        },
        {'id': 5, 'name': '皇冠', 'type': 'hat', 'emoji': '👑', 'rarity': 'rare'},
        {
          'id': 6,
          'name': '项链',
          'type': 'necklace',
          'emoji': '📿',
          'rarity': 'uncommon',
        },
        {
          'id': 7,
          'name': '背包',
          'type': 'backpack',
          'emoji': '🎒',
          'rarity': 'common',
        },
        {
          'id': 8,
          'name': '怀表',
          'type': 'watch',
          'emoji': '⌚',
          'rarity': 'uncommon',
        },
      ];
      _equippedItems = {'hat': _equipment[0], 'accessory': _equipment[1]};
    });
  }

  Future<void> _equipItem(Map<String, dynamic> item) async {
    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.post('/api/pets/${_pet.id}/equipment/${item['id']}/equip');
      if (!mounted) {
        return;
      }

      setState(() {
        _equippedItems[item['type'] as String] = item;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('已装备 ${item['name']}')));
    } catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('装备失败：$e')));
    }
  }

  Future<void> _unequipItem(String slotType) async {
    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.post('/api/pets/${_pet.id}/equipment/$slotType/unequip');
      if (!mounted) {
        return;
      }

      setState(() {
        _equippedItems.remove(slotType);
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('已卸下当前装备')));
    } catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('卸下失败：$e')));
    }
  }

  Future<void> _refreshStudio() async {
    await _loadPetData();
    await _loadEquipment();
  }

  List<Map<String, dynamic>> get _availableEquipment {
    final equippedIds = _equippedItems.values
        .map((item) => item['id'])
        .whereType<Object>()
        .toSet();
    return _equipment
        .where((item) => !equippedIds.contains(item['id']))
        .toList();
  }

  int get _cutenessScore => (_pet.level * 10 + 32).clamp(16, 98);
  int get _strengthScore => ((_pet.experience ~/ 20) + 18).clamp(10, 95);
  int get _styleScore =>
      ((_equippedItems.length / _slotDefinitions.length) * 100).round().clamp(
        8,
        100,
      );

  int get _stageIndex {
    if (_pet.isEgg) {
      return 0;
    }
    if (_pet.level <= 1) {
      return 1;
    }
    if (_pet.level <= 3) {
      return 2;
    }
    if (_pet.level <= 5) {
      return 3;
    }
    return 4;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _StudioColors.background,
      appBar: AppBar(
        backgroundColor: _StudioColors.background,
        surfaceTintColor: _StudioColors.background,
        elevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: _StudioColors.text,
          ),
        ),
        title: Text(
          _pet.name,
          style: const TextStyle(
            color: _StudioColors.text,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: InkWell(
              onTap: _loadEquipment,
              borderRadius: BorderRadius.circular(999),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _StudioColors.panel,
                  shape: BoxShape.circle,
                  border: Border.all(color: _StudioColors.panelBorder),
                ),
                child: const Icon(
                  Icons.settings_rounded,
                  size: 18,
                  color: _StudioColors.text,
                ),
              ),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              top: false,
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(14, 8, 14, 120),
                          child: Column(
                            children: [
                              _buildHeroSection(),
                              const SizedBox(height: 14),
                              _buildStatusCard(),
                              const SizedBox(height: 14),
                              _buildEvolutionCard(),
                              const SizedBox(height: 14),
                              _buildSlotCard(),
                              const SizedBox(height: 14),
                              _buildWardrobeCard(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  _buildBottomBar(),
                ],
              ),
            ),
    );
  }

  Widget _buildHeroSection() {
    return Column(
      children: [
        SizedBox(
          width: 228,
          height: 222,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 228,
                height: 192,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF43646E),
                      Color(0xFF28454A),
                      Color(0xFF1A3136),
                    ],
                  ),
                ),
                child: Center(child: PetAvatar(pet: _pet, size: 142)),
              ),
              ..._buildEquippedItemsOnPet(),
              Positioned(
                left: 0,
                right: 0,
                bottom: 12,
                child: Center(
                  child: Container(
                    width: 206,
                    height: 28,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          _StudioColors.stageTop,
                          _StudioColors.stageBottom,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x55005A1A),
                          blurRadius: 10,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _pet.isEgg ? '等待孵化的伙伴' : '${_pet.levelName} · ${_pet.name}',
          style: const TextStyle(
            color: _StudioColors.muted,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  List<Widget> _buildEquippedItemsOnPet() {
    final widgets = <Widget>[];
    if (_equippedItems.containsKey('hat')) {
      widgets.add(
        Positioned(
          top: 10,
          left: 90,
          child: Text(
            (_equippedItems['hat'] as Map<String, dynamic>)['emoji'] as String,
            style: const TextStyle(fontSize: 32),
          ),
        ),
      );
    }
    if (_equippedItems.containsKey('accessory')) {
      widgets.add(
        Positioned(
          right: 22,
          bottom: 50,
          child: Text(
            (_equippedItems['accessory'] as Map<String, dynamic>)['emoji']
                as String,
            style: const TextStyle(fontSize: 28),
          ),
        ),
      );
    }
    if (_equippedItems.containsKey('glasses')) {
      widgets.add(
        Positioned(
          top: 82,
          left: 98,
          child: Text(
            (_equippedItems['glasses'] as Map<String, dynamic>)['emoji']
                as String,
            style: const TextStyle(fontSize: 22),
          ),
        ),
      );
    }
    return widgets;
  }

  Widget _buildStatusCard() {
    return _StudioPanel(
      child: Column(
        children: [
          _StudioMetric(
            icon: Icons.auto_awesome_rounded,
            label: '可爱值',
            valueText: '等级 ${(_pet.level + 40).clamp(1, 99)}',
            value: _cutenessScore / 100,
            color: _StudioColors.blue,
          ),
          const SizedBox(height: 12),
          _StudioMetric(
            icon: Icons.favorite_rounded,
            label: '活力',
            valueText: '等级 ${(_pet.level + 8).clamp(1, 99)}',
            value: _strengthScore / 100,
            color: _StudioColors.red,
          ),
          const SizedBox(height: 12),
          _StudioMetric(
            icon: Icons.checkroom_rounded,
            label: '装扮完成度',
            valueText: '${_equippedItems.length}/${_slotDefinitions.length}',
            value: _styleScore / 100,
            color: _StudioColors.green,
          ),
        ],
      ),
    );
  }

  Widget _buildEvolutionCard() {
    const labels = ['蛋', '幼体', '成长', '进化', '大师'];
    return _StudioPanel(
      child: Column(
        children: [
          const Text(
            '成长旅程',
            style: TextStyle(
              color: _StudioColors.text,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(labels.length, (index) {
              return _EvolutionStep(
                label: labels[index],
                active: index == _stageIndex,
                passed: index < _stageIndex,
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildSlotCard() {
    return _StudioPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '当前装备栏',
            style: TextStyle(
              color: _StudioColors.text,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _slotDefinitions.map((slot) {
              final type = slot['type']!;
              final equipped = _equippedItems[type] as Map<String, dynamic>?;
              final hasItem = equipped != null;

              return GestureDetector(
                onTap: hasItem ? () => _unequipItem(type) : null,
                child: Container(
                  width: 96,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: hasItem
                        ? const Color(0xFFD8EFCE)
                        : const Color(0xFFF8F4E8),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: hasItem
                          ? const Color(0xFF98CD87)
                          : _StudioColors.panelBorder,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        hasItem ? (equipped['emoji'] as String? ?? '✨') : '＋',
                        style: TextStyle(
                          fontSize: hasItem ? 20 : 18,
                          color: hasItem
                              ? _StudioColors.text
                              : _StudioColors.muted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        slot['label']!,
                        style: const TextStyle(
                          color: _StudioColors.muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildWardrobeCard() {
    final items = _availableEquipment;
    return _StudioPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                '工作室衣橱',
                style: TextStyle(
                  color: _StudioColors.text,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                '${items.length} 件可选',
                style: const TextStyle(
                  color: _StudioColors.muted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  '暂时没有可穿戴道具',
                  style: TextStyle(color: _StudioColors.muted),
                ),
              ),
            )
          else
            SizedBox(
              height: 106,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final item = items[index];
                  final rarity = item['rarity']?.toString() ?? 'common';
                  return InkWell(
                    onTap: () => _equipItem(item),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 94,
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _rarityColor(rarity).withValues(alpha: 0.55),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            item['emoji']?.toString() ?? '✨',
                            style: const TextStyle(fontSize: 28),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item['name']?.toString() ?? '未知道具',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _StudioColors.text,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _rarityName(rarity),
                            style: TextStyle(
                              color: _rarityColor(rarity),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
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

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
      color: _StudioColors.background,
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: const [
                    BoxShadow(
                      color: _StudioColors.greenDark,
                      blurRadius: 0,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: FilledButton.icon(
                  onPressed: _refreshStudio,
                  style: FilledButton.styleFrom(
                    backgroundColor: _StudioColors.green,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  icon: const Icon(
                    Icons.refresh_rounded,
                    color: Color(0xFFEAFDDD),
                  ),
                  label: Text(
                    '刷新 ${_pet.name} 的状态',
                    style: const TextStyle(
                      color: Color(0xFFEAFDDD),
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _rarityColor(String rarity) {
    switch (rarity) {
      case 'uncommon':
        return _StudioColors.blue;
      case 'rare':
        return _StudioColors.gold;
      case 'epic':
        return const Color(0xFF8F49D3);
      case 'legendary':
        return const Color(0xFFCC6115);
      case 'common':
      default:
        return _StudioColors.muted;
    }
  }

  String _rarityName(String rarity) {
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

class _StudioPanel extends StatelessWidget {
  const _StudioPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _StudioColors.panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _StudioColors.panelBorder),
      ),
      child: child,
    );
  }
}

class _StudioMetric extends StatelessWidget {
  const _StudioMetric({
    required this.icon,
    required this.label,
    required this.valueText,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String valueText;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: _StudioColors.text,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Text(
              valueText,
              style: const TextStyle(
                color: _StudioColors.muted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 10,
            backgroundColor: const Color(0xFFDCD4C0),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _EvolutionStep extends StatelessWidget {
  const _EvolutionStep({
    required this.label,
    required this.active,
    required this.passed,
  });

  final String label;
  final bool active;
  final bool passed;

  @override
  Widget build(BuildContext context) {
    final background = active
        ? _StudioColors.gold
        : passed
        ? const Color(0xFFD8EFCE)
        : const Color(0xFFE7DECA);
    final icon = active
        ? Icons.pets_rounded
        : passed
        ? Icons.check_rounded
        : Icons.radio_button_unchecked_rounded;
    final iconColor = active
        ? _StudioColors.text
        : passed
        ? _StudioColors.green
        : _StudioColors.muted;

    return Column(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: background,
            shape: BoxShape.circle,
            border: Border.all(color: _StudioColors.panelBorder),
          ),
          child: Icon(icon, size: 16, color: iconColor),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: const TextStyle(
            color: _StudioColors.muted,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
