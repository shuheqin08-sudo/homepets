import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../models/pet.dart';
import '../../widgets/pet_avatar.dart';
import '../pet/pet_detail_screen.dart';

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

class MemberHomeScreen extends ConsumerStatefulWidget {
  const MemberHomeScreen({super.key});

  @override
  ConsumerState<MemberHomeScreen> createState() => _MemberHomeScreenState();
}

class _MemberHomeScreenState extends ConsumerState<MemberHomeScreen> {
  List<Pet> _myPets = [];
  List<Map<String, dynamic>> _todayTasks = [];
  List<Map<String, dynamic>> _recentActivities = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final user = ref.read(authProvider).user;
    if (user?.familyId == null) return;
    try {
      final dio = ref.read(apiClientProvider).dio;
      final familyId = user!.familyId!;
      final userId = user.id;

      final results = await Future.wait([
        dio.get('/api/families/$familyId/pets'),
        dio.get('/api/families/$familyId/tasks'),
        dio.get('/api/families/$familyId/completions'),
      ]);

      final allPets = (results[0].data as List).map((e) => Pet.fromJson(e)).toList();
      _myPets = allPets.where((p) => p.ownerId == userId).toList();

      final allTasks = (results[1].data as List).cast<Map<String, dynamic>>();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      _todayTasks = allTasks.where((t) {
        final dueDate = t['due_date'] as String?;
        if (dueDate == null) return false;
        final date = DateTime.tryParse(dueDate);
        if (date == null) return false;
        final taskDay = DateTime(date.year, date.month, date.day);
        return taskDay.isAtSameMomentAs(today);
      }).toList();

      final allCompletions = (results[2].data as List).cast<Map<String, dynamic>>();
      final myCompletions = allCompletions.where((c) => c['member_id'] == userId).toList();
      myCompletions.sort((a, b) {
        final dateA = a['created_at'] as String? ?? '';
        final dateB = b['created_at'] as String? ?? '';
        return dateB.compareTo(dateA);
      });
      _recentActivities = myCompletions.take(10).toList();

      setState(() => _loading = false);
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    return Scaffold(
      backgroundColor: _AppColors.background,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: CustomScrollView(
                slivers: [
                  // Header
                  SliverToBoxAdapter(
                    child: _WelcomeHeader(user: user),
                  ),
                  // Today's tasks overview
                  SliverToBoxAdapter(
                    child: _TodayTasksSection(tasks: _todayTasks),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                  // My pets quick access
                  SliverToBoxAdapter(
                    child: _MyPetsSection(pets: _myPets),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                  // Recent activities timeline
                  SliverToBoxAdapter(
                    child: _RecentActivitiesSection(activities: _recentActivities),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 32)),
                ],
              ),
            ),
    );
  }
}

class _WelcomeHeader extends StatelessWidget {
  final dynamic user;

  const _WelcomeHeader({required this.user});

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    String greeting;
    String emoji;
    if (hour < 6) {
      greeting = '夜深了';
      emoji = '🌙';
    } else if (hour < 12) {
      greeting = '早上好';
      emoji = '☀️';
    } else if (hour < 18) {
      greeting = '下午好';
      emoji = '🌤️';
    } else {
      greeting = '晚上好';
      emoji = '🌆';
    }

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _AppColors.primary,
            Color(0xFF008825),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _AppColors.primary.withAlpha(40),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$emoji $greeting，${user?.nickname ?? '用户'}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  '今天也要和宠物们一起加油哦~',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(40),
              shape: BoxShape.circle,
            ),
            child: const Text('🐾', style: TextStyle(fontSize: 28)),
          ),
        ],
      ),
    );
  }
}

class _TodayTasksSection extends StatelessWidget {
  final List<Map<String, dynamic>> tasks;

  const _TodayTasksSection({required this.tasks});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '今日任务',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _AppColors.onSurface,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _AppColors.secondaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${tasks.length} 项',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _AppColors.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (tasks.isEmpty)
            _buildEmptyTasks()
          else
            SizedBox(
              height: 120,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: tasks.length,
                itemBuilder: (context, index) => _TaskCard(task: tasks[index]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyTasks() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        children: [
          Text('🎉', style: TextStyle(fontSize: 36)),
          SizedBox(height: 8),
          Text(
            '今天没有任务',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _AppColors.onSurface,
            ),
          ),
          SizedBox(height: 4),
          Text(
            '好好休息一下吧~',
            style: TextStyle(
              fontSize: 12,
              color: _AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  final Map<String, dynamic> task;

  const _TaskCard({required this.task});

  @override
  Widget build(BuildContext context) {
    final title = task['title'] as String? ?? '未命名任务';
    final points = task['points'] ?? 0;
    final isCompleted = task['is_completed'] == true;
    final emoji = task['emoji'] as String? ?? '📋';

    return Container(
      width: 160,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isCompleted ? _AppColors.primaryContainer.withAlpha(80) : _AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: isCompleted
            ? Border.all(color: _AppColors.primary.withAlpha(80))
            : null,
        boxShadow: [
          BoxShadow(
            color: _AppColors.primary.withAlpha(15),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 24)),
              const Spacer(),
              if (isCompleted)
                const Icon(Icons.check_circle, color: _AppColors.primary, size: 20),
            ],
          ),
          const Spacer(),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: isCompleted ? _AppColors.primary : _AppColors.onSurface,
              decoration: isCompleted ? TextDecoration.lineThrough : null,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            points >= 0 ? '+$points 经验' : '$points 经验',
            style: TextStyle(
              fontSize: 11,
              color: points >= 0 ? _AppColors.primary : Colors.red,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _MyPetsSection extends StatelessWidget {
  final List<Pet> pets;

  const _MyPetsSection({required this.pets});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '我的宠物',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _AppColors.onSurface,
                ),
              ),
              Text(
                '${pets.length} 只',
                style: const TextStyle(
                  color: _AppColors.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (pets.isEmpty)
            _buildEmptyPets(context)
          else
            SizedBox(
              height: 140,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: pets.length,
                itemBuilder: (context, index) => _PetQuickCard(pet: pets[index]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyPets(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        children: [
          Text('🥚', style: TextStyle(fontSize: 36)),
          SizedBox(height: 8),
          Text(
            '还没有宠物',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _AppColors.onSurface,
            ),
          ),
          SizedBox(height: 4),
          Text(
            '完成任务可以孵化宠物蛋哦',
            style: TextStyle(
              fontSize: 12,
              color: _AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _PetQuickCard extends StatelessWidget {
  final Pet pet;

  const _PetQuickCard({required this.pet});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PetDetailScreen(pet: pet)),
      ),
      child: Container(
        width: 120,
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: _AppColors.primary.withAlpha(15),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            PetAvatar(pet: pet, size: 48),
            const SizedBox(height: 8),
            Text(
              pet.name,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _AppColors.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            _LevelBadge(text: pet.levelName, color: _AppColors.tertiaryContainer),
          ],
        ),
      ),
    );
  }
}

class _RecentActivitiesSection extends StatelessWidget {
  final List<Map<String, dynamic>> activities;

  const _RecentActivitiesSection({required this.activities});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '最近活动',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: _AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          if (activities.isEmpty)
            _buildEmptyActivities()
          else
            Container(
              decoration: BoxDecoration(
                color: _AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: _AppColors.primary.withAlpha(10),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: activities.length,
                separatorBuilder: (context, index) => const Divider(
                  height: 1,
                  color: _AppColors.surfaceContainerHigh,
                ),
                itemBuilder: (context, index) => _ActivityTile(activity: activities[index]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyActivities() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        children: [
          Text('📝', style: TextStyle(fontSize: 36)),
          SizedBox(height: 8),
          Text(
            '暂无活动记录',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _AppColors.onSurface,
            ),
          ),
          SizedBox(height: 4),
          Text(
            '完成任务后会在这里显示',
            style: TextStyle(
              fontSize: 12,
              color: _AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  final Map<String, dynamic> activity;

  const _ActivityTile({required this.activity});

  @override
  Widget build(BuildContext context) {
    final taskTitle = activity['task_title'] as String? ?? '任务';
    final taskPoints = activity['task_points'] ?? 0;
    final isPositive = (taskPoints as int) >= 0;
    final createdAt = activity['created_at'] as String? ?? '';
    final timeAgo = _formatTimeAgo(createdAt);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isPositive
                  ? _AppColors.primaryContainer.withAlpha(80)
                  : Colors.red.withAlpha(25),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isPositive ? Icons.check_circle : Icons.remove_circle,
              color: isPositive ? _AppColors.primary : Colors.red,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  taskTitle,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: _AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  timeAgo,
                  style: const TextStyle(
                    fontSize: 11,
                    color: _AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${isPositive ? '+' : ''}$taskPoints',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: isPositive ? _AppColors.primary : Colors.red,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimeAgo(String dateStr) {
    if (dateStr.isEmpty) return '';
    final date = DateTime.tryParse(dateStr);
    if (date == null) return '';

    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) return '刚刚';
    if (diff.inMinutes < 60) return '${diff.inMinutes}分钟前';
    if (diff.inHours < 24) return '${diff.inHours}小时前';
    if (diff.inDays < 7) return '${diff.inDays}天前';
    return '${date.month}/${date.day}';
  }
}

class _LevelBadge extends StatelessWidget {
  final String text;
  final Color color;

  const _LevelBadge({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: _AppColors.onSurface,
        ),
      ),
    );
  }
}
