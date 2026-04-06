import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_error_helper.dart';
import '../../providers/auth_provider.dart';

class _QuestColors {
  static const background = Color(0xFFF6EFD9);
  static const panel = Color(0xFFF0E6CF);
  static const panelSoft = Color(0xFFF5EEDA);
  static const border = Color(0xFFDDD1B5);
  static const text = Color(0xFF3C2E17);
  static const muted = Color(0xFF7D7057);
  static const green = Color(0xFF0A7C27);
  static const blue = Color(0xFF1E78D7);
  static const blueSoft = Color(0xFFD8E7FF);
  static const yellow = Color(0xFFA37509);
  static const yellowSoft = Color(0xFFFFE3A8);
}

class QuestLogScreen extends ConsumerStatefulWidget {
  const QuestLogScreen({super.key});

  @override
  ConsumerState<QuestLogScreen> createState() => _QuestLogScreenState();
}

class _QuestLogScreenState extends ConsumerState<QuestLogScreen> {
  List<Map<String, dynamic>> _questLogs = [];
  bool _loading = false;
  _QuestFilter _filter = _QuestFilter.daily;

  @override
  void initState() {
    super.initState();
    _loadQuestLogs();
  }

  Future<void> _loadQuestLogs() async {
    final user = ref.read(authProvider).user;
    if (user?.familyId == null) {
      return;
    }

    setState(() => _loading = true);
    try {
      final logs = await _fetchQuestLogs(user!.familyId!);
      if (!mounted) {
        return;
      }

      setState(() {
        _questLogs = logs;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      showFriendlyApiErrorSnackBar(
        context,
        e,
        fallbackMessage: '加载任务日志失败，请稍后重试',
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<List<Map<String, dynamic>>> _fetchQuestLogs(int familyId) async {
    final dio = ref.read(apiClientProvider).dio;

    try {
      final response = await dio.get('/api/families/$familyId/quest-logs');
      return _normalizeQuestLogs(response.data as List);
    } on DioException catch (error) {
      if (error.response?.statusCode != 404) {
        rethrow;
      }
    }

    final responses = await Future.wait([
      dio.get('/api/families/$familyId/completions'),
      dio.get('/api/families/$familyId/tasks'),
    ]);

    final completions = (responses[0].data as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
    final tasks = (responses[1].data as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
    final tasksById = {for (final task in tasks) _asInt(task['id']): task};

    final logs = completions
        .map((item) => _normalizeQuestLog(item, tasksById: tasksById))
        .toList();
    return _sortQuestLogs(logs);
  }

  List<Map<String, dynamic>> _normalizeQuestLogs(List<dynamic> data) {
    final logs = data
        .map(
          (item) => _normalizeQuestLog(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
    return _sortQuestLogs(logs);
  }

  Map<String, dynamic> _normalizeQuestLog(
    Map<String, dynamic> raw, {
    Map<int, Map<String, dynamic>> tasksById = const {},
  }) {
    final taskId = _asInt(raw['task_id']);
    final task = tasksById[taskId];
    return {
      'id': _asInt(raw['id']),
      'task_id': taskId,
      'title':
          _stringValue(raw['title']) ??
          _stringValue(raw['task_title']) ??
          _stringValue(task?['title']) ??
          '未命名任务',
      'points': _asInt(raw['points'] ?? raw['task_points'] ?? task?['points']),
      'task_type':
          _stringValue(raw['task_type']) ??
          _stringValue(task?['task_type']) ??
          'daily',
      'description':
          _stringValue(raw['description']) ??
          _stringValue(raw['task_description']) ??
          _stringValue(task?['description']),
      'time_limit_minutes': _asNullableInt(
        raw['time_limit_minutes'] ?? task?['time_limit_minutes'],
      ),
      'is_task_active': raw['is_task_active'] is bool
          ? raw['is_task_active'] as bool
          : task?['is_active'] == true,
      'completed_at':
          _stringValue(raw['completed_at']) ??
          _stringValue(raw['created_at']) ??
          '',
      'status': _stringValue(raw['status']) ?? 'approved',
      'member_nickname': _stringValue(raw['member_nickname']),
    };
  }

  List<Map<String, dynamic>> _sortQuestLogs(List<Map<String, dynamic>> logs) {
    logs.sort((left, right) {
      final leftDate = DateTime.tryParse(
        _stringValue(left['completed_at']) ?? '',
      );
      final rightDate = DateTime.tryParse(
        _stringValue(right['completed_at']) ?? '',
      );
      if (leftDate == null && rightDate == null) {
        return 0;
      }
      if (leftDate == null) {
        return 1;
      }
      if (rightDate == null) {
        return -1;
      }
      return rightDate.compareTo(leftDate);
    });
    return logs;
  }

  Map<String, List<Map<String, dynamic>>> _groupByDate(
    List<Map<String, dynamic>> logs,
  ) {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final log in logs) {
      final completedAt = _stringValue(log['completed_at']) ?? '';
      if (completedAt.isEmpty) {
        continue;
      }

      final date = DateTime.tryParse(completedAt);
      if (date == null) {
        continue;
      }

      final dateKey =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      grouped.putIfAbsent(dateKey, () => []);
      grouped[dateKey]!.add(log);
    }
    return grouped;
  }

  List<Map<String, dynamic>> get _filteredLogs {
    return _questLogs.where((log) {
      final taskType = _stringValue(log['task_type']) ?? 'daily';
      return taskType == _filter.apiValue;
    }).toList();
  }

  String _formatTime(String dateTimeString) {
    final date = DateTime.tryParse(dateTimeString);
    if (date == null) {
      return '';
    }
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _formatDateHeader(String dateKey) {
    final date = DateTime.tryParse(dateKey);
    if (date == null) {
      return dateKey;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final dateOnly = DateTime(date.year, date.month, date.day);

    if (dateOnly == today) {
      return '今天';
    }
    if (dateOnly == yesterday) {
      return '昨天';
    }
    return '${date.month}/${date.day}';
  }

  String _rewardLabel(int points) {
    if (points < 0) {
      return '${points.abs()} 快乐值  ·  扣除';
    }

    final coins = math.max(points * 10, 20);
    final kibble = math.max((points / 5).ceil(), 1);
    return '$coins 金币  ·  $kibble 宠粮';
  }

  int get _totalPositivePoints {
    return _questLogs.fold<int>(
      0,
      (sum, log) => sum + math.max(_asInt(log['points']), 0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    if (!authState.isAuthenticated) {
      return _buildGuardScaffold(title: '任务日志', message: '请先登录后再查看成长记录。');
    }

    if (user?.familyId == null) {
      return _buildGuardScaffold(title: '任务日志', message: '加入家庭后，这里会记录每天完成的任务。');
    }

    final groupedLogs = _groupByDate(_filteredLogs);
    final dateKeys = groupedLogs.keys.toList()..sort((a, b) => b.compareTo(a));

    return Scaffold(
      backgroundColor: _QuestColors.background,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final contentWidth = constraints.maxWidth > 420
                ? 420.0
                : constraints.maxWidth;
            return Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: contentWidth,
                height: constraints.maxHeight,
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : RefreshIndicator(
                        onRefresh: _loadQuestLogs,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(14, 8, 14, 28),
                          children: [
                            _buildTopBar(),
                            _buildHeader(),
                            if (_questLogs.isEmpty)
                              _buildEmptyState(
                                title: '继续加油！',
                                message: '完成任务，让你的宠物岛继续成长并解锁更多奖励。',
                              )
                            else if (_filteredLogs.isEmpty)
                              _buildEmptyState(
                                title: '暂无${_filter.label}任务',
                                message: '切换筛选，或先完成一个新的${_filter.label}任务。',
                              )
                            else ...[
                              for (final dateKey in dateKeys) ...[
                                _buildDateChip(
                                  dateKey,
                                  groupedLogs[dateKey]!.length,
                                ),
                                const SizedBox(height: 8),
                                ...groupedLogs[dateKey]!.map(_buildQuestCard),
                                const SizedBox(height: 10),
                              ],
                            ],
                            _buildSummaryCard(),
                          ],
                        ),
                      ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildGuardScaffold({required String title, required String message}) {
    return Scaffold(
      backgroundColor: _QuestColors.background,
      appBar: AppBar(
        title: Text(title),
        backgroundColor: _QuestColors.background,
        foregroundColor: _QuestColors.text,
        surfaceTintColor: _QuestColors.background,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _QuestColors.muted, fontSize: 15),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _QuestColors.panelSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _QuestColors.border),
      ),
      child: Row(
        children: [
          if (Navigator.of(context).canPop()) ...[
            IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: _QuestColors.text,
                size: 18,
              ),
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              padding: EdgeInsets.zero,
            ),
            const SizedBox(width: 4),
          ],
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: const Color(0xFFFFE7BF),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0x40A37509)),
            ),
            alignment: Alignment.center,
            child: const Text('🐾', style: TextStyle(fontSize: 14)),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              '家庭宠物',
              style: TextStyle(
                color: _QuestColors.text,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
          ),
          IconButton(
            onPressed: _loadQuestLogs,
            icon: const Icon(
              Icons.refresh_rounded,
              color: _QuestColors.text,
              size: 18,
            ),
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '任务日志',
            style: TextStyle(
              color: _QuestColors.text,
              fontSize: 38,
              height: 1,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            '完成任务，让你的宠物岛继续成长！',
            style: TextStyle(color: _QuestColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 12),
          Row(
            children: _QuestFilter.values.map((filter) {
              return Padding(
                padding: EdgeInsets.only(
                  right: filter == _QuestFilter.values.last ? 0 : 8,
                ),
                child: _FilterPill(
                  label: filter.label,
                  active: _filter == filter,
                  icon: filter.icon,
                  color: filter.color,
                  onTap: () => setState(() => _filter = filter),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildDateChip(String dateKey, int count) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: _filter.color,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '${_formatDateHeader(dateKey)} · $count',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuestCard(Map<String, dynamic> log) {
    final title = _stringValue(log['title']) ?? '未命名任务';
    final points = _asInt(log['points']);
    final completedAt = _stringValue(log['completed_at']) ?? '';
    final time = _formatTime(completedAt);
    final taskType = _stringValue(log['task_type']) ?? 'daily';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: _QuestColors.panel,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _QuestColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: _iconBackgroundFor(taskType),
              shape: BoxShape.circle,
              border: Border.all(color: _iconBorderFor(taskType)),
            ),
            child: Center(
              child: Icon(
                _iconForTask(taskType, title),
                size: 22,
                color: _QuestColors.text,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _QuestColors.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _rewardLabel(points),
                  style: const TextStyle(
                    color: _QuestColors.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.1,
                  ),
                ),
                if (time.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    time,
                    style: const TextStyle(
                      color: _QuestColors.muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: _pillColorFor(taskType),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Text(
              '已完成',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({required String title, required String message}) {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
      decoration: BoxDecoration(
        color: _QuestColors.panelSoft,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: _QuestColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0xFFE7DECA),
              borderRadius: BorderRadius.circular(28),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.pets_rounded,
              color: _QuestColors.muted,
              size: 26,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              color: _QuestColors.text,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _QuestColors.muted,
              fontSize: 13,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    final totalLogs = _questLogs.length;
    final totalCoins = math.max(_totalPositivePoints * 10, 0);

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 22),
      decoration: BoxDecoration(
        color: _QuestColors.panelSoft,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: _QuestColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFE7DECA),
              borderRadius: BorderRadius.circular(26),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.pets_rounded,
              color: _QuestColors.muted,
              size: 26,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            '继续加油！',
            style: TextStyle(
              color: _QuestColors.text,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            totalLogs == 0
                ? '完成全部日常任务即可解锁宝箱奖励！'
                : '你已记录 $totalLogs 条任务日志，累计大约获得 $totalCoins 金币。',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _QuestColors.muted,
              fontSize: 12,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconForTask(String taskType, String title) {
    final lowerTitle = title.toLowerCase();
    if (lowerTitle.contains('breakfast') ||
        lowerTitle.contains('早餐') ||
        lowerTitle.contains('吃饭')) {
      return Icons.restaurant_rounded;
    }
    if (lowerTitle.contains('water') || lowerTitle.contains('喝水')) {
      return Icons.water_drop_rounded;
    }
    if (lowerTitle.contains('island') || lowerTitle.contains('岛')) {
      return Icons.sailing_rounded;
    }
    if (lowerTitle.contains('run') ||
        lowerTitle.contains('marathon') ||
        lowerTitle.contains('运动')) {
      return Icons.directions_run_rounded;
    }

    switch (taskType) {
      case 'limited':
        return Icons.water_drop_rounded;
      case 'challenge':
        return Icons.workspace_premium_rounded;
      case 'daily':
      default:
        return Icons.restaurant_rounded;
    }
  }

  Color _iconBackgroundFor(String taskType) {
    switch (taskType) {
      case 'limited':
        return _QuestColors.blueSoft;
      case 'challenge':
        return _QuestColors.yellowSoft;
      case 'daily':
      default:
        return const Color(0xFFCDEDBF);
    }
  }

  Color _iconBorderFor(String taskType) {
    switch (taskType) {
      case 'limited':
        return const Color(0xFFA9BFF2);
      case 'challenge':
        return const Color(0xFFD7B453);
      case 'daily':
      default:
        return const Color(0xFFA9D597);
    }
  }

  Color _pillColorFor(String taskType) {
    switch (taskType) {
      case 'limited':
        return _QuestColors.blue;
      case 'challenge':
        return _QuestColors.yellow;
      case 'daily':
      default:
        return _QuestColors.green;
    }
  }

  int _asInt(dynamic value, {int fallback = 0}) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse('$value') ?? fallback;
  }

  int? _asNullableInt(dynamic value) {
    if (value == null) {
      return null;
    }
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse('$value');
  }

  String? _stringValue(dynamic value) {
    if (value == null) {
      return null;
    }
    final text = value.toString();
    return text.isEmpty ? null : text;
  }
}

enum _QuestFilter { daily, limited, challenge }

extension on _QuestFilter {
  String get label {
    switch (this) {
      case _QuestFilter.daily:
        return '日常';
      case _QuestFilter.limited:
        return '限时';
      case _QuestFilter.challenge:
        return '挑战';
    }
  }

  String get apiValue {
    return name;
  }

  IconData get icon {
    switch (this) {
      case _QuestFilter.daily:
        return Icons.eco_rounded;
      case _QuestFilter.limited:
        return Icons.water_drop_rounded;
      case _QuestFilter.challenge:
        return Icons.workspace_premium_rounded;
    }
  }

  Color get color {
    switch (this) {
      case _QuestFilter.daily:
        return _QuestColors.green;
      case _QuestFilter.limited:
        return _QuestColors.blue;
      case _QuestFilter.challenge:
        return _QuestColors.yellow;
    }
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.active,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool active;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: active ? color : const Color(0xFFD8CFB7),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: Colors.white),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
