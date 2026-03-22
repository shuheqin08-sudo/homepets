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

class PetEvolutionScreen extends ConsumerStatefulWidget {
  final Pet pet;
  
  const PetEvolutionScreen({super.key, required this.pet});

  @override
  ConsumerState<PetEvolutionScreen> createState() => _PetEvolutionScreenState();
}

class _PetEvolutionScreenState extends ConsumerState<PetEvolutionScreen> {
  late Pet _pet;
  bool _loading = false;
  bool _evolving = false;

  @override
  void initState() {
    super.initState();
    _pet = widget.pet;
    _loadPetData();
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

  Future<void> _evolvePet() async {
    setState(() => _evolving = true);
    try {
      final dio = ref.read(apiClientProvider).dio;
      final resp = await dio.post('/api/pets/${_pet.id}/evolve');
      setState(() => _pet = Pet.fromJson(resp.data));
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('进化成功！')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('进化失败: $e')),
        );
      }
    } finally {
      setState(() => _evolving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canEvolve = _pet.level < 5 && _pet.experience >= (_pet.levelThreshold ?? 0);
    final nextLevel = _pet.level + 1;
    final progressPercent = (_pet.progress * 100).toInt();

    return Scaffold(
      backgroundColor: _AppColors.background,
      appBar: AppBar(
        title: Text('${_pet.name} - 进化'),
        backgroundColor: _AppColors.primary,
        foregroundColor: _AppColors.onPrimary,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  // 当前宠物形象
                  _buildCurrentPetSection(),
                  const SizedBox(height: 32),
                  
                  // 进化进度条
                  _buildProgressBar(progressPercent),
                  const SizedBox(height: 32),
                  
                  // 下一阶段预览
                  if (_pet.level < 5) _buildNextStagePreview(nextLevel),
                  if (_pet.level < 5) const SizedBox(height: 32),
                  
                  // 进化条件说明
                  _buildEvolutionConditions(canEvolve),
                  const SizedBox(height: 32),
                  
                  // 进化按钮
                  if (canEvolve) _buildEvolveButton(),
                ],
              ),
            ),
    );
  }

  Widget _buildCurrentPetSection() {
    return Column(
      children: [
        // 宠物头像
        Container(
          width: 180,
          height: 180,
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
          child: Center(
            child: PetAvatar(pet: _pet, size: 100),
          ),
        ),
        const SizedBox(height: 16),
        
        // 宠物名称
        Text(
          _pet.name,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: _AppColors.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        
        // 当前等级
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: _AppColors.secondaryContainer,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            _pet.levelName,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: _AppColors.secondary,
            ),
          ),
        ),
        const SizedBox(height: 8),
        
        // 经验值
        Text(
          '经验: ${_pet.experience}',
          style: TextStyle(
            fontSize: 16,
            color: _AppColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildProgressBar(int progressPercent) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '进化进度',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _AppColors.onSurface,
              ),
            ),
            Text(
              '$progressPercent%',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: _AppColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: _pet.progress,
            minHeight: 20,
            backgroundColor: _AppColors.surfaceContainerHigh,
            valueColor: AlwaysStoppedAnimation<Color>(_AppColors.primary),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${_pet.experience} 经验',
              style: TextStyle(
                fontSize: 14,
                color: _AppColors.onSurfaceVariant,
              ),
            ),
            Text(
              '${_pet.levelThreshold ?? '∞'} 经验',
              style: TextStyle(
                fontSize: 14,
                color: _AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildNextStagePreview(int nextLevel) {
    final nextLevelName = _getLevelName(nextLevel);
    final nextEmoji = _getNextLevelEmoji(nextLevel);
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _AppColors.primary.withOpacity(0.2),
          width: 2,
        ),
      ),
      child: Column(
        children: [
          Text(
            '下一阶段预览',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: _AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          
          // 半透明预览
          Opacity(
            opacity: 0.6,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: _AppColors.primaryContainer.withOpacity(0.5),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  nextEmoji,
                  style: const TextStyle(fontSize: 60),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          Text(
            nextLevelName,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: _AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '等级 $nextLevel',
            style: TextStyle(
              fontSize: 16,
              color: _AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEvolutionConditions(bool canEvolve) {
    final requiredExp = _pet.levelThreshold ?? 0;
    final currentExp = _pet.experience;
    final isMaxLevel = _pet.level >= 5;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, color: _AppColors.tertiary),
              const SizedBox(width: 8),
              Text(
                '进化条件',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _AppColors.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          if (isMaxLevel)
            _buildConditionItem(
              icon: Icons.star,
              title: '已达到最高等级',
              subtitle: '宠物已进化至最终形态',
              isMet: true,
            )
          else ...[
            _buildConditionItem(
              icon: Icons.trending_up,
              title: '等级要求',
              subtitle: '当前等级: ${_pet.level} → 下一等级: ${_pet.level + 1}',
              isMet: true,
            ),
            const SizedBox(height: 12),
            _buildConditionItem(
              icon: Icons.bolt,
              title: '经验要求',
              subtitle: '需要 $requiredExp 经验 (当前: $currentExp)',
              isMet: currentExp >= requiredExp,
            ),
          ],
          
          const SizedBox(height: 16),
          
          // 状态提示
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: canEvolve 
                  ? _AppColors.primaryContainer.withOpacity(0.3)
                  : _AppColors.secondaryContainer.withOpacity(0.3),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: canEvolve 
                    ? _AppColors.primary.withOpacity(0.3)
                    : _AppColors.secondary.withOpacity(0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  canEvolve ? Icons.check_circle : Icons.warning,
                  color: canEvolve ? _AppColors.primary : _AppColors.secondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    canEvolve 
                        ? '满足进化条件，可以进化！'
                        : isMaxLevel 
                            ? '宠物已达到最高等级'
                            : '经验不足，请继续喂养宠物',
                    style: TextStyle(
                      color: canEvolve ? _AppColors.primary : _AppColors.secondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConditionItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isMet,
  }) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: isMet 
                ? _AppColors.primaryContainer 
                : _AppColors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            color: isMet ? _AppColors.primary : _AppColors.onSurfaceVariant,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _AppColors.onSurface,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 14,
                  color: _AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Icon(
          isMet ? Icons.check_circle : Icons.circle_outlined,
          color: isMet ? _AppColors.primary : _AppColors.onSurfaceVariant.withOpacity(0.5),
        ),
      ],
    );
  }

  Widget _buildEvolveButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _evolving ? null : _evolvePet,
        icon: _evolving 
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Icon(Icons.auto_awesome),
        label: Text(_evolving ? '进化中...' : '开始进化'),
        style: ElevatedButton.styleFrom(
          backgroundColor: _AppColors.primary,
          foregroundColor: _AppColors.onPrimary,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 4,
        ),
      ),
    );
  }

  String _getLevelName(int level) {
    const names = {
      1: '幼崽期',
      2: '跑跑怪',
      3: '捣蛋鬼',
      4: '大魔王',
      5: '大魔王',
    };
    return names[level] ?? '未知';
  }

  String _getNextLevelEmoji(int nextLevel) {
    const petEmojis = {
      'cat':     {1: '🐱', 2: '😺', 3: '😼', 4: '😸', 5: '🐱'},
      'dog':     {1: '🐶', 2: '🐕', 3: '🦮', 4: '🐺', 5: '🐶'},
      'rabbit':  {1: '🐰', 2: '🐇', 3: '🐹', 4: '🦔', 5: '🐰'},
      'bird':    {1: '🐤', 2: '🐦', 3: '🦅', 4: '🦜', 5: '🐦'},
      'turtle':  {1: '🐢', 2: '🐢', 3: '🦕', 4: '🐉', 5: '🐢'},
      'hamster': {1: '🐹', 2: '🐹', 3: '🐿️', 4: '🦡', 5: '🐹'},
      'fish':    {1: '🐟', 2: '🐠', 3: '🐡', 4: '🦈', 5: '🐟'},
      'fox':     {1: '🦊', 2: '🦊', 3: '🐺', 4: '🦁', 5: '🦊'},
      'panda':   {1: '🐼', 2: '🐼', 3: '🐻', 4: '🐻‍❄️', 5: '🐼'},
      'dragon':  {1: '🦎', 2: '🐍', 3: '🐲', 4: '🐉', 5: '🐉'},
    };
    return petEmojis[_pet.petType]?[nextLevel] ?? '🐾';
  }
}