import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_error_helper.dart';
import '../../models/pet.dart';
import '../../providers/auth_provider.dart';
import '../pet/pet_detail_screen.dart';
import '../quest/quest_log_screen.dart';
import 'completed_task_detail_screen.dart';

class _TaskColors {
  static const background = Color(0xFFF6EFD9);
  static const panel = Color(0xFFF0E6CF);
  static const panelSoft = Color(0xFFF5EEDA);
  static const border = Color(0xFFDDD1B5);
  static const text = Color(0xFF3C2E17);
  static const muted = Color(0xFF7D7057);
  static const green = Color(0xFF0A7C27);
  static const blue = Color(0xFF1E78D7);
  static const danger = Color(0xFFB44935);
}

enum _TaskMenuAction { edit, delete, cancel }

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  List<Map<String, dynamic>> _tasks = [];
  List<Map<String, dynamic>> _recentCompletions = [];
  List<Map<String, dynamic>> _members = [];
  bool _loading = false;
  int _todayCompleted = 0;
  int _weekCompleted = 0;
  ui.Image? _taskMenuSpriteImage;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  @override
  void dispose() {
    _taskMenuSpriteImage?.dispose();
    super.dispose();
  }

  Future<void> _loadTasks() async {
    final user = ref.read(authProvider).user;
    if (user?.familyId == null) {
      return;
    }

    setState(() => _loading = true);
    try {
      final dio = ref.read(apiClientProvider).dio;
      final responses = await Future.wait([
        dio.get('/api/families/${user!.familyId}/tasks/overview'),
        dio.get('/api/families/${user.familyId}/members'),
      ]);

      if (!mounted) {
        return;
      }

      final overview = Map<String, dynamic>.from(responses[0].data as Map);
      setState(() {
        _tasks = ((overview['active_tasks'] ?? const []) as List)
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
        _recentCompletions =
            ((overview['recent_completions'] ?? const []) as List)
                .map((item) => Map<String, dynamic>.from(item as Map))
                .toList();
        _members = (responses[1].data as List)
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
        _todayCompleted = _asInt(overview['today_completed_count']);
        _weekCompleted = _asInt(overview['week_completed_count']);
      });
    } catch (error) {
      if (mounted) {
        showFriendlyApiErrorSnackBar(
          context,
          error,
          fallbackMessage: '加载任务失败，请稍后重试',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<ui.Image> _loadTaskMenuSpriteImage() async {
    final image = _taskMenuSpriteImage;
    if (image != null) {
      return image;
    }

    final data = await rootBundle.load(
      'assets/images/ui/task_context_menu_sheet.png',
    );
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    _taskMenuSpriteImage = frame.image;
    return frame.image;
  }

  Future<Map<String, dynamic>?> _showTaskEditDialog({
    required String title,
    String initialTitle = '',
    int initialPoints = 10,
  }) async {
    final titleController = TextEditingController(text: initialTitle);
    final pointsController = TextEditingController(text: '$initialPoints');
    String? titleError;
    String? pointsError;

    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: _TaskColors.text,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(
                        labelText: '任务名',
                        errorText: titleError,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: pointsController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: '积分',
                        errorText: pointsError,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            child: const Text('取消'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: () {
                              final trimmedTitle = titleController.text.trim();
                              final points = int.tryParse(
                                pointsController.text.trim(),
                              );
                              setDialogState(() {
                                titleError = trimmedTitle.isEmpty
                                    ? '请输入任务名'
                                    : null;
                                pointsError = points == null ? '请输入有效整数' : null;
                              });
                              if (trimmedTitle.isEmpty || points == null) {
                                return;
                              }
                              Navigator.pop(dialogContext, {
                                'title': trimmedTitle,
                                'points': points,
                              });
                            },
                            child: const Text('保存修改'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _createTask() async {
    final result = await _showTaskEditDialog(title: '创建任务');
    if (result == null) {
      return;
    }
    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.post('/api/tasks', data: result);
      await _loadTasks();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('任务已创建')));
      }
    } catch (error) {
      if (mounted) {
        showFriendlyApiErrorSnackBar(
          context,
          error,
          fallbackMessage: '创建任务失败，请稍后重试',
        );
      }
    }
  }

  Future<void> _editTask(Map<String, dynamic> task) async {
    final result = await _showTaskEditDialog(
      title: '编辑任务',
      initialTitle: (task['title'] ?? '').toString(),
      initialPoints: _asInt(task['points'], fallback: 10),
    );
    if (result == null) {
      return;
    }
    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.put('/api/tasks/${task['id']}', data: result);
      await _loadTasks();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('任务已更新')));
      }
    } catch (error) {
      if (mounted) {
        showFriendlyApiErrorSnackBar(
          context,
          error,
          fallbackMessage: '保存失败，请稍后重试',
        );
      }
    }
  }

  Future<void> _deleteTask(Map<String, dynamic> task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定删除任务「${(task['title'] ?? '').toString()}」吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              '确认删除',
              style: TextStyle(color: _TaskColors.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.delete('/api/tasks/${task['id']}');
      await _loadTasks();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('任务已删除')));
      }
    } catch (error) {
      if (mounted) {
        showFriendlyApiErrorSnackBar(
          context,
          error,
          fallbackMessage: '删除失败，请稍后重试',
        );
      }
    }
  }

  Future<void> _showTaskMenu(
    LongPressStartDetails details,
    Map<String, dynamic> task,
  ) async {
    _TaskMenuAction? action;
    try {
      final spriteImage = await _loadTaskMenuSpriteImage();
      if (!mounted) {
        return;
      }
      action = await showGeneralDialog<_TaskMenuAction>(
        context: context,
        barrierLabel: 'task_menu',
        barrierDismissible: true,
        barrierColor: Colors.transparent,
        transitionDuration: const Duration(milliseconds: 120),
        pageBuilder: (context, animation, secondaryAnimation) {
          return _TaskSpriteMenuOverlay(
            spriteImage: spriteImage,
            pressPosition: details.globalPosition,
          );
        },
        transitionBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      final overlayBox =
          Overlay.of(context).context.findRenderObject() as RenderBox?;
      if (overlayBox != null) {
        final position = RelativeRect.fromRect(
          Rect.fromLTWH(
            details.globalPosition.dx,
            details.globalPosition.dy,
            1,
            1,
          ),
          Offset.zero & overlayBox.size,
        );
        action = await showMenu<_TaskMenuAction>(
          context: context,
          position: position,
          items: const [
            PopupMenuItem(value: _TaskMenuAction.edit, child: Text('编辑')),
            PopupMenuItem(value: _TaskMenuAction.delete, child: Text('删除')),
            PopupMenuItem(value: _TaskMenuAction.cancel, child: Text('取消')),
          ],
        );
      }
    }

    if (action == _TaskMenuAction.edit) {
      await _editTask(task);
      return;
    }
    if (action == _TaskMenuAction.delete) {
      await _deleteTask(task);
    }
  }

  Future<void> _submitTask(int taskId) async {
    final user = ref.read(authProvider).user;
    final isAdmin = user?.isAdmin == true;
    int? memberId;

    if (isAdmin) {
      memberId = await showDialog<int>(
        context: context,
        builder: (dialogContext) {
          int? selectedMember;
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: const Text('选择完成成员'),
                content: DropdownButton<int>(
                  isExpanded: true,
                  value: selectedMember,
                  hint: const Text('请选择成员'),
                  items: _members.map((member) {
                    return DropdownMenuItem<int>(
                      value: member['id'] as int,
                      child: Text((member['nickname'] ?? '').toString()),
                    );
                  }).toList(),
                  onChanged: (value) =>
                      setDialogState(() => selectedMember = value),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('取消'),
                  ),
                  TextButton(
                    onPressed: () =>
                        Navigator.pop(dialogContext, selectedMember),
                    child: const Text('确定'),
                  ),
                ],
              );
            },
          );
        },
      );
      if (memberId == null) {
        return;
      }
    } else {
      memberId = user?.id;
    }
    if (memberId == null) {
      return;
    }

    try {
      final dio = ref.read(apiClientProvider).dio;
      await dio.post(
        '/api/tasks/$taskId/completions',
        data: {'member_id': memberId},
      );
      await _loadTasks();

      final petsResponse = await dio.get(
        '/api/families/${user!.familyId}/pets',
      );
      final pets = (petsResponse.data as List)
          .map((item) => Pet.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
      Pet? memberPet;
      for (final pet in pets) {
        if (pet.ownerId == memberId) {
          memberPet = pet;
          break;
        }
      }
      if (memberPet != null && mounted) {
        await Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute(builder: (_) => PetDetailScreen(pet: memberPet!)),
        );
      }
    } catch (error) {
      if (mounted) {
        showFriendlyApiErrorSnackBar(
          context,
          error,
          fallbackMessage: '提交任务失败，请稍后重试',
        );
      }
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

  String _formatCompletionTime(dynamic value) {
    final date = DateTime.tryParse((value ?? '').toString());
    if (date == null) {
      return '';
    }
    return '${date.month}/${date.day} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final isAdmin = user?.isAdmin == true && !authState.viewOnly;

    return Scaffold(
      backgroundColor: _TaskColors.background,
      appBar: AppBar(
        backgroundColor: _TaskColors.panelSoft,
        title: const Text('任务列表'),
        actions: [
          IconButton(
            icon: const Icon(Icons.menu_book_rounded),
            onPressed: () {
              Navigator.of(
                context,
                rootNavigator: true,
              ).push(MaterialPageRoute(builder: (_) => const QuestLogScreen()));
            },
          ),
          if (isAdmin)
            IconButton(
              icon: const Icon(Icons.add_rounded),
              onPressed: _createTask,
            ),
        ],
      ),
      body: !authState.isAuthenticated
          ? const Center(child: Text('请先登录后再查看任务'))
          : user?.familyId == null
          ? const Center(child: Text('加入家庭后，这里会展示当前任务'))
          : _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadTasks,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
                children: [
                  _buildStatsCard(),
                  const SizedBox(height: 12),
                  if (_tasks.isEmpty) _buildEmptyCard(isAdmin),
                  ..._tasks.map((task) => _buildTaskCard(task, isAdmin)),
                  const SizedBox(height: 12),
                  _buildRecentCompletionSection(),
                ],
              ),
            ),
    );
  }

  Widget _buildStatsCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _TaskColors.panelSoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _TaskColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildStatTile(
              '今日完成',
              '$_todayCompleted',
              Icons.today_rounded,
              _TaskColors.green,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _buildStatTile(
              '本周完成',
              '$_weekCompleted',
              Icons.insights_rounded,
              _TaskColors.blue,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatTile(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _TaskColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _TaskColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: _TaskColors.muted),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCard(bool isAdmin) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _TaskColors.panelSoft,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _TaskColors.border),
      ),
      child: Column(
        children: [
          const Text(
            '暂无任务',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text('先创建一个任务吧', style: TextStyle(color: _TaskColors.muted)),
          if (isAdmin) ...[
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: _createTask,
              icon: const Icon(Icons.add),
              label: const Text('创建任务'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTaskCard(Map<String, dynamic> task, bool isAdmin) {
    final status = (task['status'] ?? 'pending').toString();
    final points = _asInt(task['points']);
    final color = status == 'completed' ? _TaskColors.green : _TaskColors.blue;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _TaskColors.panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _TaskColors.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onLongPressStart: isAdmin
              ? (details) => _showTaskMenu(details, task)
              : null,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.14),
                  child: Icon(Icons.task_alt_rounded, color: color),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (task['title'] ?? '').toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${points >= 0 ? '+' : ''}$points 积分',
                        style: const TextStyle(
                          fontSize: 12,
                          color: _TaskColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                status == 'pending'
                    ? FilledButton(
                        onPressed: () => _submitTask(task['id'] as int),
                        child: const Text('完成'),
                      )
                    : const Chip(label: Text('已完成')),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRecentCompletionSection() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _TaskColors.panelSoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _TaskColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '最近完成',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (_recentCompletions.isEmpty)
            const Text('还没有完成记录', style: TextStyle(color: _TaskColors.muted))
          else
            ..._recentCompletions.map((log) => _buildRecentCompletionCard(log)),
        ],
      ),
    );
  }

  Widget _buildRecentCompletionCard(Map<String, dynamic> log) {
    final points = _asInt(log['points']);
    final isTaskActive = log['is_task_active'] == true;
    final memberNickname = (log['member_nickname'] ?? '').toString();
    final color = isTaskActive ? _TaskColors.green : _TaskColors.muted;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute(
                builder: (_) => CompletedTaskDetailScreen(log: log),
              ),
            );
          },
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _TaskColors.panel,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _TaskColors.border),
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle_outline_rounded, color: color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${(log['title'] ?? '').toString()} · ${points >= 0 ? '+' : ''}$points'
                    '${memberNickname.isEmpty ? '' : ' · $memberNickname'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _formatCompletionTime(log['completed_at']),
                  style: const TextStyle(fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TaskMenuSpriteRegions {
  const _TaskMenuSpriteRegions._();

  // Computed sprite regions from assets/task_context_menu_sheet.png
  // panel: x=2,y=197,w=138,h=171
  // button normal: x=186,y=198,w=122,h=56
  // button pressed: x=186,y=256,w=121,h=53
  // button disabled: x=185,y=312,w=122,h=56
  static const Rect panel = Rect.fromLTWH(2, 197, 138, 171);
  static const Rect buttonNormal = Rect.fromLTWH(186, 198, 122, 56);
  static const Rect buttonPressed = Rect.fromLTWH(186, 256, 121, 53);
  static const Rect buttonDisabled = Rect.fromLTWH(185, 312, 122, 56);
}

class _TaskSpriteMenuOverlay extends StatefulWidget {
  const _TaskSpriteMenuOverlay({
    required this.spriteImage,
    required this.pressPosition,
  });

  final ui.Image spriteImage;
  final Offset pressPosition;

  @override
  State<_TaskSpriteMenuOverlay> createState() => _TaskSpriteMenuOverlayState();
}

class _TaskSpriteMenuOverlayState extends State<_TaskSpriteMenuOverlay> {
  static const double _menuWidth = 220;
  static const double _rowWidth = 174;
  static const double _rowStartY = 8;
  static const double _rowGap = 6;
  static const double _screenPadding = 8;

  _TaskMenuAction? _pressedAction;

  double get _menuHeight =>
      _menuWidth *
      (_TaskMenuSpriteRegions.panel.height /
          _TaskMenuSpriteRegions.panel.width);
  double get _rowHeight =>
      _rowWidth *
      (_TaskMenuSpriteRegions.buttonNormal.height /
          _TaskMenuSpriteRegions.buttonNormal.width);
  double get _rowLeft => (_menuWidth - _rowWidth) / 2;

  Rect _rowRect(int index) {
    final top = _rowStartY + index * (_rowHeight + _rowGap);
    return Rect.fromLTWH(_rowLeft, top, _rowWidth, _rowHeight);
  }

  Offset _menuOffset(Size screenSize) {
    final preferredBelow = widget.pressPosition.dy + 8;
    var left = widget.pressPosition.dx;
    var top = preferredBelow;

    if (left + _menuWidth > screenSize.width - _screenPadding) {
      left = screenSize.width - _menuWidth - _screenPadding;
    }
    if (left < _screenPadding) {
      left = _screenPadding;
    }

    if (top + _menuHeight > screenSize.height - _screenPadding) {
      top = widget.pressPosition.dy - _menuHeight - 8;
    }
    if (top < _screenPadding) {
      top = _screenPadding;
    }
    return Offset(left, top);
  }

  void _closeWith(_TaskMenuAction action) {
    Navigator.of(context).pop(action);
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final menuOffset = _menuOffset(screenSize);

    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _closeWith(_TaskMenuAction.cancel),
            ),
          ),
          Positioned(
            left: menuOffset.dx,
            top: menuOffset.dy,
            child: SizedBox(
              width: _menuWidth,
              height: _menuHeight,
              child: Stack(
                children: [
                  CustomPaint(
                    size: Size(_menuWidth, _menuHeight),
                    painter: _TaskSpriteMenuPainter(
                      spriteImage: widget.spriteImage,
                      pressedAction: _pressedAction,
                      rowRects: List<Rect>.generate(3, _rowRect),
                    ),
                  ),
                  _buildMenuHitArea(
                    index: 0,
                    action: _TaskMenuAction.edit,
                    label: '编辑',
                    textColor: _TaskColors.text,
                  ),
                  _buildMenuHitArea(
                    index: 1,
                    action: _TaskMenuAction.delete,
                    label: '删除',
                    textColor: _TaskColors.danger,
                  ),
                  _buildMenuHitArea(
                    index: 2,
                    action: _TaskMenuAction.cancel,
                    label: '取消',
                    textColor: _TaskColors.muted,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuHitArea({
    required int index,
    required _TaskMenuAction action,
    required String label,
    required Color textColor,
  }) {
    final rect = _rowRect(index);
    return Positioned(
      left: rect.left,
      top: rect.top,
      width: rect.width,
      height: rect.height,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressedAction = action),
        onTapCancel: () => setState(() => _pressedAction = null),
        onTapUp: (_) => setState(() => _pressedAction = null),
        onTap: () => _closeWith(action),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
        ),
      ),
    );
  }
}

class _TaskSpriteMenuPainter extends CustomPainter {
  const _TaskSpriteMenuPainter({
    required this.spriteImage,
    required this.pressedAction,
    required this.rowRects,
  });

  final ui.Image spriteImage;
  final _TaskMenuAction? pressedAction;
  final List<Rect> rowRects;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    canvas.drawImageRect(
      spriteImage,
      _TaskMenuSpriteRegions.panel,
      Offset.zero & size,
      paint,
    );

    for (var index = 0; index < rowRects.length; index++) {
      final action = _TaskMenuAction.values[index];
      final isPressed = pressedAction == action;
      final srcRect = switch (action) {
        _TaskMenuAction.cancel =>
          isPressed
              ? _TaskMenuSpriteRegions.buttonPressed
              : _TaskMenuSpriteRegions.buttonDisabled,
        _ =>
          isPressed
              ? _TaskMenuSpriteRegions.buttonPressed
              : _TaskMenuSpriteRegions.buttonNormal,
      };
      canvas.drawImageRect(spriteImage, srcRect, rowRects[index], paint);
    }
  }

  @override
  bool shouldRepaint(covariant _TaskSpriteMenuPainter oldDelegate) {
    return oldDelegate.pressedAction != pressedAction ||
        oldDelegate.spriteImage != spriteImage;
  }
}
