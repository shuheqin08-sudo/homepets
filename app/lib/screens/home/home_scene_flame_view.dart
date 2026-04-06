import 'dart:math' as math;

import 'dart:ui' as ui;

import 'package:dio/dio.dart';

import 'package:flame_riverpod/flame_riverpod.dart';

import 'package:flutter/material.dart';

import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../../core/api_error_helper.dart';

import '../../models/pet.dart';

import '../../providers/auth_provider.dart';

import '../pet/pet_detail_screen.dart';

import 'game/home_scene_game.dart';

enum _TaskPanelRowAction { edit, delete, complete }

const String _taskEditorPanelAsset = 'assets/images/ui/task_editor_panel.png';

const String _taskContextMenuBoardAsset =
    'assets/images/ui/task_context_menu_board_compact.png';

const String _taskContextMenuEditButtonAsset =
    'assets/images/ui/task_context_menu_btn_edit.png';

const String _taskContextMenuDeleteButtonAsset =
    'assets/images/ui/task_context_menu_btn_delete.png';

const String _taskContextMenuCompleteButtonAsset =
    'assets/images/ui/task_context_menu_btn_cancel.png';

const double _taskEditorAssetWidth = 399;

const double _taskEditorAssetHeight = 307;

const int _taskTitleMaxLength = 200;

const int _taskPointsMin = 1;

const int _taskPointsMax = 1000;

class HomeSceneFlameView extends ConsumerStatefulWidget {
  const HomeSceneFlameView({super.key, required this.device});

  final HomeSceneDevice device;

  @override
  ConsumerState<HomeSceneFlameView> createState() => _HomeSceneFlameViewState();
}

class _HomeSceneFlameViewState extends ConsumerState<HomeSceneFlameView> {
  late HomeSceneGame _game;

  late GlobalKey<RiverpodAwareGameWidgetState<HomeSceneGame>> _gameKey;

  List<Pet> _pets = const <Pet>[];

  List<Map<String, dynamic>> _homeTasks = const <Map<String, dynamic>>[];

  bool get _isAdmin {
    final user = ref.read(authProvider).user;

    return user?.isAdmin == true;
  }

  @override
  void initState() {
    super.initState();

    _game = _createGame();

    _gameKey = GlobalKey<RiverpodAwareGameWidgetState<HomeSceneGame>>();

    _loadFamilyPets();

    _loadHomeTasks();
  }

  @override
  void reassemble() {
    super.reassemble();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _syncGameTasksFromServer();
      _syncGamePetsFromServer();
    });
  }

  @override
  void didUpdateWidget(covariant HomeSceneFlameView oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.device == widget.device) {
      return;
    }

    _game.startExitAnimation();

    _game = _createGame();

    _gameKey = GlobalKey<RiverpodAwareGameWidgetState<HomeSceneGame>>();

    _syncGameTasksFromServer();
    _syncGamePetsFromServer();
  }

  HomeSceneGame _createGame() {
    return HomeSceneGame(
      device: widget.device,

      onOpenFamily: _openFamily,

      onOpenShop: _openShop,

      onTaskItemLongPress: _showTaskPanelRowActions,

      onTaskAddTap: _handleTaskAddTap,

      onOpenPetDetail: _openPetDetail,
    );
  }

  void _openFamily() {
    if (!mounted) {
      return;
    }

    context.go('/family');
  }

  void _openShop() {
    if (!mounted) {
      return;
    }

    context.go('/shop');
  }

  Future<void> _showTaskPanelRowActions(
    String taskLabel,

    Offset localPosition,
  ) async {
    if (!mounted) {
      return;
    }

    if (!_isAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '\u4ec5\u7ba1\u7406\u5458\u53ef\u7f16\u8f91\u3001\u5220\u9664\u6216\u5b8c\u6210\u4efb\u52a1',
          ),
        ),
      );

      return;
    }

    final overlayBox =
        Overlay.of(context).context.findRenderObject() as RenderBox?;

    final gameBox = _gameKey.currentContext?.findRenderObject() as RenderBox?;

    if (overlayBox == null || gameBox == null) {
      return;
    }

    final globalPosition = gameBox.localToGlobal(localPosition);

    final anchorInOverlay = overlayBox.globalToLocal(globalPosition);

    final action = await _showSpriteTaskContextMenu(anchorInOverlay);

    if (!mounted) {
      return;
    }

    switch (action) {
      case _TaskPanelRowAction.edit:
        await _editTaskByLabel(taskLabel);

        break;

      case _TaskPanelRowAction.delete:
        await _deleteTaskByLabel(taskLabel);

        break;

      case _TaskPanelRowAction.complete:
        await _completeTaskByLabel(taskLabel);

        break;

      case null:
        break;
    }
  }

  Future<_TaskPanelRowAction?> _showSpriteTaskContextMenu(
    Offset anchorInOverlay,
  ) {
    return showGeneralDialog<_TaskPanelRowAction>(
      context: context,

      barrierLabel: 'task_context_menu',

      barrierDismissible: true,

      barrierColor: Colors.transparent,

      transitionDuration: const Duration(milliseconds: 120),

      pageBuilder: (context, animation, secondaryAnimation) {
        return _TaskContextSpriteMenu(anchorInOverlay: anchorInOverlay);
      },

      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    );
  }

  Future<void> _editTaskByLabel(String taskLabel) async {
    var targetTask = _findHomeTaskByLabel(taskLabel);

    if (targetTask == null) {
      await _loadHomeTasks();

      targetTask = _findHomeTaskByLabel(taskLabel);
    }

    if (!mounted || targetTask == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '\u672a\u627e\u5230\u8be5\u4efb\u52a1\uff0c\u8bf7\u91cd\u8bd5',
          ),
        ),
      );

      return;
    }

    final editedTask = await _showTaskEditorDialog(
      initialTaskLabel: (targetTask['title'] ?? taskLabel).toString(),

      initialTaskPoints: _asInt(targetTask['points'], fallback: 10),

      isEditing: true,
    );

    if (!mounted || editedTask == null) {
      return;
    }

    final taskId = _asInt(targetTask['id'], fallback: -1);

    if (taskId <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '\u4efb\u52a1\u6570\u636e\u5f02\u5e38\uff0c\u8bf7\u5237\u65b0\u540e\u91cd\u8bd5',
          ),
        ),
      );

      return;
    }

    try {
      final dio = ref.read(apiClientProvider).dio;

      final oldTaskLabel = (targetTask['title'] ?? taskLabel).toString().trim();

      await dio.put(
        '/api/tasks/$taskId',

        data: {'title': editedTask.taskLabel, 'points': editedTask.points},
      );

      _game.updateTaskItem(
        oldTaskLabel: oldTaskLabel,

        newTaskLabel: editedTask.taskLabel,

        points: editedTask.points,
      );

      await _loadHomeTasks();
    } catch (error) {
      if (mounted) {
        showFriendlyApiErrorSnackBar(
          context,

          error,

          fallbackMessage:
              '\u4fdd\u5b58\u4efb\u52a1\u5931\u8d25\uff0c\u8bf7\u7a0d\u540e\u91cd\u8bd5',
        );
      }
    }
  }

  Future<void> _deleteTaskByLabel(String taskLabel) async {
    final shouldDelete = await _confirmDeleteTask(taskLabel);

    if (!mounted || !shouldDelete) {
      return;
    }

    var targetTask = _findHomeTaskByLabel(taskLabel);

    if (targetTask == null) {
      await _loadHomeTasks();

      targetTask = _findHomeTaskByLabel(taskLabel);
    }

    if (!mounted || targetTask == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '\u672a\u627e\u5230\u8be5\u4efb\u52a1\uff0c\u8bf7\u91cd\u8bd5',
          ),
        ),
      );

      return;
    }

    final taskId = _asInt(targetTask['id'], fallback: -1);

    if (taskId <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '\u4efb\u52a1\u6570\u636e\u5f02\u5e38\uff0c\u8bf7\u5237\u65b0\u540e\u91cd\u8bd5',
          ),
        ),
      );

      return;
    }

    try {
      final dio = ref.read(apiClientProvider).dio;

      await dio.delete('/api/tasks/$taskId');

      _game.removeTaskItem((targetTask['title'] ?? taskLabel).toString());

      await _loadHomeTasks();
    } catch (error) {
      if (mounted) {
        showFriendlyApiErrorSnackBar(
          context,

          error,

          fallbackMessage:
              '\u5220\u9664\u4efb\u52a1\u5931\u8d25\uff0c\u8bf7\u7a0d\u540e\u91cd\u8bd5',
        );
      }
    }
  }

  Future<void> _completeTaskByLabel(String taskLabel) async {
    var targetTask = _findHomeTaskByLabel(taskLabel);

    if (targetTask == null) {
      await _loadHomeTasks();

      targetTask = _findHomeTaskByLabel(taskLabel);
    }

    if (!mounted || targetTask == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '\u672a\u627e\u5230\u8be5\u4efb\u52a1\uff0c\u8bf7\u91cd\u8bd5',
          ),
        ),
      );

      return;
    }

    final taskId = _asInt(targetTask['id'], fallback: -1);

    if (taskId <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '\u4efb\u52a1\u6570\u636e\u5f02\u5e38\uff0c\u8bf7\u5237\u65b0\u540e\u91cd\u8bd5',
          ),
        ),
      );

      return;
    }

    final memberId = await _pickCompletionMemberId();

    if (!mounted || memberId == null) {
      return;
    }

    try {
      final dio = ref.read(apiClientProvider).dio;

      await dio.post(
        '/api/tasks/$taskId/completions',
        data: {'member_id': memberId},
      );

      await _loadHomeTasks();

      await _loadFamilyPets();

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('\u4efb\u52a1\u5b8c\u6210\u6210\u529f')),
      );
    } catch (error) {
      if (mounted) {
        showFriendlyApiErrorSnackBar(
          context,

          error,

          fallbackMessage:
              '\u63d0\u4ea4\u5b8c\u6210\u5931\u8d25\uff0c\u8bf7\u7a0d\u540e\u91cd\u8bd5',
        );
      }
    }
  }

  Future<int?> _pickCompletionMemberId() async {
    final familyId = ref.read(authProvider).user?.familyId;

    if (familyId == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '\u5f53\u524d\u8d26\u53f7\u8fd8\u672a\u52a0\u5165\u5bb6\u5ead',
            ),
          ),
        );
      }

      return null;
    }

    try {
      final dio = ref.read(apiClientProvider).dio;

      final response = await dio.get('/api/families/$familyId/members');

      final payload = response.data;

      if (payload is! List) {
        return null;
      }

      final members = payload
          .map((item) => Map<String, dynamic>.from(item as Map))
          .where((member) => _asInt(member['id'], fallback: -1) > 0)
          .toList();

      if (members.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('\u5f53\u524d\u5bb6\u5ead\u6682\u65e0\u6210\u5458'),
            ),
          );
        }

        return null;
      }

      if (!mounted) {
        return null;
      }

      return _showCompletionMemberDialog(members);
    } catch (error) {
      if (mounted) {
        showFriendlyApiErrorSnackBar(
          context,

          error,

          fallbackMessage:
              '\u52a0\u8f7d\u5bb6\u5ead\u6210\u5458\u5931\u8d25\uff0c\u8bf7\u7a0d\u540e\u91cd\u8bd5',
        );
      }

      return null;
    }
  }

  Future<int?> _showCompletionMemberDialog(List<Map<String, dynamic>> members) {
    final initialMemberId = _asInt(members.first['id'], fallback: -1);

    return showDialog<int>(
      context: context,

      builder: (dialogContext) {
        var selectedMemberId = initialMemberId > 0 ? initialMemberId : null;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('\u9009\u62e9\u5b8c\u6210\u4eba\u5458'),

              content: DropdownButtonFormField<int>(
                isExpanded: true,

                initialValue: selectedMemberId,

                decoration: const InputDecoration(
                  labelText: '\u5b8c\u6210\u6210\u5458',
                ),

                items: members
                    .map(
                      (member) => DropdownMenuItem<int>(
                        value: _asInt(member['id'], fallback: -1),

                        child: Text(_memberDisplayName(member)),
                      ),
                    )
                    .toList(),

                onChanged: (value) =>
                    setDialogState(() => selectedMemberId = value),
              ),

              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),

                  child: const Text('\u53d6\u6d88'),
                ),

                FilledButton(
                  onPressed: selectedMemberId == null
                      ? null
                      : () => Navigator.of(dialogContext).pop(selectedMemberId),

                  child: const Text('\u786e\u8ba4\u5b8c\u6210'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _memberDisplayName(Map<String, dynamic> member) {
    final nickname = (member['nickname'] ?? '').toString().trim();

    if (nickname.isNotEmpty) {
      return nickname;
    }

    final username = (member['username'] ?? '').toString().trim();

    if (username.isNotEmpty) {
      return username;
    }

    final memberId = _asInt(member['id'], fallback: 0);

    return '\u6210\u5458#$memberId';
  }

  Future<void> _handleTaskAddTap() async {
    if (!mounted) {
      return;
    }

    if (!_isAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '\u4ec5\u7ba1\u7406\u5458\u53ef\u65b0\u589e\u4efb\u52a1',
          ),
        ),
      );

      return;
    }

    final newTask = await _showTaskEditorDialog(isEditing: false);

    if (!mounted || newTask == null) {
      return;
    }

    try {
      await _createTaskWithCompatibility(newTask);

      _game.addTaskItem(newTask.taskLabel, points: newTask.points);

      await _loadHomeTasks();
    } catch (error) {
      if (mounted) {
        showFriendlyApiErrorSnackBar(
          context,

          error,

          fallbackMessage:
              '\u521b\u5efa\u4efb\u52a1\u5931\u8d25\uff0c\u8bf7\u7a0d\u540e\u91cd\u8bd5',
        );
      }
    }
  }

  Future<void> _createTaskWithCompatibility(_TaskEditorResult task) async {
    final dio = ref.read(apiClientProvider).dio;

    final user = ref.read(authProvider).user;

    try {
      await dio.post('/api/tasks', data: _taskMutationPayload(task));
    } on DioException catch (error) {
      final statusCode = error.response?.statusCode;

      if (statusCode != 400 && statusCode != 422) {
        rethrow;
      }

      await dio.post(
        '/api/tasks',

        data: _taskMutationPayload(
          task,

          includeCompatibilityFields: true,

          familyId: user?.familyId,
        ),
      );
    }
  }

  Map<String, dynamic> _taskMutationPayload(
    _TaskEditorResult task, {

    bool includeCompatibilityFields = false,

    int? familyId,
  }) {
    final payload = <String, dynamic>{
      'title': task.taskLabel,

      'points': task.points,
    };

    if (includeCompatibilityFields) {
      payload['task_type'] = 'daily';

      payload['is_active'] = true;

      if (familyId != null) {
        payload['family_id'] = familyId;
      }
    }

    return payload;
  }

  Future<_TaskEditorResult?> _showTaskEditorDialog({
    required bool isEditing,

    String? initialTaskLabel,

    int? initialTaskPoints,
  }) {
    return showGeneralDialog<_TaskEditorResult>(
      context: context,

      barrierLabel: 'task_editor_dialog',

      barrierDismissible: true,

      barrierColor: Colors.black.withValues(alpha: 0.14),

      transitionDuration: const Duration(milliseconds: 160),

      pageBuilder: (context, animation, secondaryAnimation) {
        return _TaskEditorSpriteDialog(
          isEditing: isEditing,

          initialTaskLabel: initialTaskLabel,

          initialTaskPoints: initialTaskPoints,
        );
      },

      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: animation,

          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1).animate(animation),

            child: child,
          ),
        );
      },
    );
  }

  Future<bool> _confirmDeleteTask(String taskLabel) async {
    final result = await showDialog<bool>(
      context: context,

      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('\u5220\u9664\u4efb\u52a1'),

          content: Text(
            '\u786e\u8ba4\u5220\u9664\u4efb\u52a1\u300c$taskLabel\u300d\u5417\uff1f',
          ),

          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),

              child: const Text('\u53d6\u6d88'),
            ),

            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),

              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFB86A57),

                foregroundColor: Colors.white,
              ),

              child: const Text('\u5220\u9664'),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }

  Future<void> _loadHomeTasks() async {
    final familyId = ref.read(authProvider).user?.familyId;

    if (familyId == null) {
      _homeTasks = const <Map<String, dynamic>>[];

      _syncGameTasksFromServer();

      return;
    }

    try {
      final dio = ref.read(apiClientProvider).dio;

      final response = await dio.get('/api/families/$familyId/tasks');

      final payload = response.data;

      if (payload is! List) {
        return;
      }

      final tasks = payload
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();

      if (!mounted) {
        return;
      }

      _homeTasks = tasks;

      _syncGameTasksFromServer();
    } catch (error) {
      if (mounted) {
        showFriendlyApiErrorSnackBar(
          context,

          error,

          fallbackMessage:
              '\u52a0\u8f7d\u4efb\u52a1\u5931\u8d25\uff0c\u8bf7\u7a0d\u540e\u91cd\u8bd5',
        );
      }
    }
  }

  void _syncGameTasksFromServer() {
    final seeds = _homeTasks
        .where((item) => item['is_active'] != false)
        .map(
          (item) => HomeSceneTaskSeed(
            title: (item['title'] ?? '').toString(),

            points: _asInt(item['points'], fallback: 10),
          ),
        )
        .toList();

    _game.replaceTaskEntries(seeds);
  }

  void _syncGamePetsFromServer() {
    final sortedPets = List<Pet>.from(_pets)
      ..sort((left, right) => left.ownerId.compareTo(right.ownerId));

    final renderedOwnerIds = <int>{};
    final seeds = <HomeScenePetSeed>[];

    for (var index = 0; index < sortedPets.length; index++) {
      final pet = sortedPets[index];
      if (!renderedOwnerIds.add(pet.ownerId)) {
        continue;
      }
      seeds.add(
        HomeScenePetSeed(
          petId: pet.id,
          petType: _normalizeHomePetType(pet.petType, index: seeds.length),
        ),
      );
    }

    _game.replacePetEntries(seeds);
  }

  String _normalizeHomePetType(String petType, {required int index}) {
    final normalized = petType.trim().toLowerCase();
    if (normalized == 'dog' || normalized == 'cat') {
      return normalized;
    }
    return index.isEven ? 'dog' : 'cat';
  }

  Map<String, dynamic>? _findHomeTaskByLabel(String taskLabel) {
    final normalized = taskLabel.trim();

    if (normalized.isEmpty) {
      return null;
    }

    for (final task in _homeTasks) {
      if ((task['title'] ?? '').toString().trim() == normalized) {
        return task;
      }
    }

    return null;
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

  Future<void> _loadFamilyPets() async {
    final familyId = ref.read(authProvider).user?.familyId;

    if (familyId == null) {
      _pets = const <Pet>[];
      _syncGamePetsFromServer();
      return;
    }

    try {
      final dio = ref.read(apiClientProvider).dio;

      final response = await dio.get('/api/families/$familyId/pets');

      final payload = response.data;

      if (payload is! List) {
        return;
      }

      final pets = payload
          .map(
            (item) => Pet.fromJson(
              Map<String, dynamic>.from(item as Map<dynamic, dynamic>),
            ),
          )
          .toList();

      if (!mounted) {
        return;
      }

      setState(() => _pets = pets);
      _syncGamePetsFromServer();
    } catch (_) {}
  }

  Pet? _findPetById(int petId) {
    for (final pet in _pets) {
      if (pet.id == petId) {
        return pet;
      }
    }

    return null;
  }

  void _openPetDetail(int petId) {
    final selectedPet = _findPetById(petId);

    if (selectedPet != null) {
      _pushPetDetail(selectedPet);

      return;
    }

    _loadFamilyPets().then((_) {
      if (!mounted) {
        return;
      }

      final refreshedPet = _findPetById(petId);

      if (refreshedPet == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('当前家庭还没有宠物，先去创建一个吧')));

        return;
      }

      _pushPetDetail(refreshedPet);
    });
  }

  void _pushPetDetail(Pet pet) {
    Navigator.of(context, rootNavigator: true)
        .push(MaterialPageRoute(builder: (_) => PetDetailScreen(pet: pet)))
        .then((_) {
          if (!mounted) {
            return;
          }

          _loadFamilyPets();
        });
  }

  @override
  void dispose() {
    _game.startExitAnimation();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFF6E8CB),

      child: RiverpodAwareGameWidget<HomeSceneGame>(
        key: _gameKey,

        game: _game,

        loadingBuilder: (BuildContext context) {
          return const Center(child: CircularProgressIndicator());
        },

        errorBuilder: (BuildContext context, Object error) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),

              child: Text(
                '\u9996\u9875\u573a\u666f\u52a0\u8f7d\u5931\u8d25\uff1a$error',

                textAlign: TextAlign.center,

                style: const TextStyle(
                  color: Color(0xFF6F4D35),

                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TaskContextSpriteMenu extends StatelessWidget {
  const _TaskContextSpriteMenu({required this.anchorInOverlay});

  final Offset anchorInOverlay;

  static const double _menuWidth = 190;

  static const double _menuHeight = _menuWidth * (169 / 135);

  static const double _screenPadding = 8;

  Offset _resolveMenuOffset(Size screenSize) {
    var left = anchorInOverlay.dx + 8;

    var top = anchorInOverlay.dy + 8;

    if (left + _menuWidth > screenSize.width - _screenPadding) {
      left = screenSize.width - _menuWidth - _screenPadding;
    }

    if (left < _screenPadding) {
      left = _screenPadding;
    }

    if (top + _menuHeight > screenSize.height - _screenPadding) {
      top = anchorInOverlay.dy - _menuHeight - 8;
    }

    if (top < _screenPadding) {
      top = _screenPadding;
    }

    return Offset(left, top);
  }

  @override
  Widget build(BuildContext context) {
    final offset = _resolveMenuOffset(MediaQuery.sizeOf(context));

    return Material(
      color: Colors.transparent,

      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,

              onTap: () => Navigator.of(context).pop(),
            ),
          ),

          Positioned(
            left: offset.dx,

            top: offset.dy,

            child: SizedBox(
              width: _menuWidth,

              height: _menuHeight,

              child: Stack(
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      _taskContextMenuBoardAsset,

                      fit: BoxFit.fill,
                    ),
                  ),

                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(26, 18, 26, 16),

                      child: Column(
                        children: [
                          _TaskContextSpriteButton(
                            assetPath: _taskContextMenuEditButtonAsset,

                            label: '\u7f16\u8f91',

                            onTap: () => Navigator.of(
                              context,
                            ).pop(_TaskPanelRowAction.edit),
                          ),

                          const SizedBox(height: 7),

                          _TaskContextSpriteButton(
                            assetPath: _taskContextMenuDeleteButtonAsset,

                            label: '\u5220\u9664',

                            textColor: const Color(0xFF6A3A2D),

                            onTap: () => Navigator.of(
                              context,
                            ).pop(_TaskPanelRowAction.delete),
                          ),

                          const SizedBox(height: 7),

                          _TaskContextSpriteButton(
                            assetPath: _taskContextMenuCompleteButtonAsset,

                            label: '\u5b8c\u6210',

                            textColor: const Color(0xFF4F6B3A),

                            useSpriteBackground: false,

                            plainBackgroundColor: const Color(0xFFE7E8DD),

                            onTap: () => Navigator.of(
                              context,
                            ).pop(_TaskPanelRowAction.complete),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskContextSpriteButton extends StatefulWidget {
  const _TaskContextSpriteButton({
    required this.assetPath,

    required this.label,

    required this.onTap,

    this.textColor = const Color(0xFF4D3623),

    this.useSpriteBackground = true,

    this.plainBackgroundColor = const Color(0xFFE8DDD0),
  });

  final String assetPath;

  final String label;

  final VoidCallback onTap;

  final Color textColor;

  final bool useSpriteBackground;

  final Color plainBackgroundColor;

  @override
  State<_TaskContextSpriteButton> createState() =>
      _TaskContextSpriteButtonState();
}

class _TaskContextSpriteButtonState extends State<_TaskContextSpriteButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 120 / 54,

      child: GestureDetector(
        behavior: HitTestBehavior.opaque,

        onTapDown: (_) => setState(() => _pressed = true),

        onTapCancel: () => setState(() => _pressed = false),

        onTapUp: (_) => setState(() => _pressed = false),

        onTap: widget.onTap,

        child: AnimatedScale(
          scale: _pressed ? 0.975 : 1,

          duration: const Duration(milliseconds: 80),

          curve: Curves.easeOut,

          child: Stack(
            fit: StackFit.expand,

            children: [
              if (widget.useSpriteBackground)
                Image.asset(widget.assetPath, fit: BoxFit.fill)
              else
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: widget.plainBackgroundColor,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: const Color(0xFF9F876E),
                      width: 1.4,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x22000000),
                        offset: Offset(0, 1.2),
                        blurRadius: 2,
                      ),
                    ],
                  ),
                ),

              Center(
                child: Text(
                  widget.label,

                  style: TextStyle(
                    color: widget.textColor,

                    fontWeight: FontWeight.w800,

                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskEditorResult {
  const _TaskEditorResult({required this.taskLabel, required this.points});

  final String taskLabel;

  final int points;
}

class _TaskEditorSpriteDialog extends StatefulWidget {
  const _TaskEditorSpriteDialog({
    required this.isEditing,

    this.initialTaskLabel,

    this.initialTaskPoints,
  });

  final bool isEditing;

  final String? initialTaskLabel;

  final int? initialTaskPoints;

  @override
  State<_TaskEditorSpriteDialog> createState() =>
      _TaskEditorSpriteDialogState();
}

class _TaskEditorSpriteDialogState extends State<_TaskEditorSpriteDialog> {
  late final TextEditingController _taskNameController;
  late final TextEditingController _taskPointsController;
  String? _validationMessage;

  @override
  void initState() {
    super.initState();
    _taskNameController = TextEditingController(
      text: widget.initialTaskLabel ?? '',
    );
    final initialPoints = (widget.initialTaskPoints ?? 10).clamp(
      _taskPointsMin,
      _taskPointsMax,
    );
    _taskPointsController = TextEditingController(text: '$initialPoints');
  }

  @override
  void dispose() {
    _taskNameController.dispose();
    _taskPointsController.dispose();
    super.dispose();
  }

  void _save() {
    final trimmedName = _taskNameController.text.trim();
    final points = int.tryParse(_taskPointsController.text.trim());

    final validationMessage = _validateTaskInput(
      taskName: trimmedName,
      points: points,
    );
    if (validationMessage != null) {
      setState(() => _validationMessage = validationMessage);
      return;
    }

    if (_validationMessage != null) {
      setState(() => _validationMessage = null);
    }

    Navigator.of(
      context,
    ).pop(_TaskEditorResult(taskLabel: trimmedName, points: points!));
  }

  String? _validateTaskInput({required String taskName, required int? points}) {
    if (taskName.isEmpty) {
      return '\u8bf7\u8f93\u5165\u4efb\u52a1\u540d';
    }
    if (taskName.length > _taskTitleMaxLength) {
      return '\u4efb\u52a1\u540d\u6700\u591a $_taskTitleMaxLength \u5b57';
    }
    if (points == null) {
      return '\u8bf7\u8f93\u5165\u79ef\u5206';
    }
    if (points < _taskPointsMin || points > _taskPointsMax) {
      return '\u79ef\u5206\u9700\u5728 $_taskPointsMin-$_taskPointsMax \u4e4b\u95f4';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final panelAspectRatio = _taskEditorAssetWidth / _taskEditorAssetHeight;
    final panelWidth = math.min(screenSize.width * 0.995, 560.0);
    final basePanelHeight = panelWidth / panelAspectRatio;
    final heightBoostFactor = basePanelHeight < 320 ? 1.10 : 1.04;
    final panelHeight = math.min(
      screenSize.height * 0.9,
      basePanelHeight * heightBoostFactor,
    );

    final horizontalInset = math.max(44.0, panelWidth * 0.12);
    final verticalInset = math.max(48.0, panelHeight * 0.16);
    final contentPadding = EdgeInsets.fromLTRB(
      horizontalInset,
      verticalInset,
      horizontalInset,
      verticalInset,
    );
    final frameScale = basePanelHeight < 320 ? 1.12 : 1.08;

    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                child: ColoredBox(
                  color: const Color(0xB3261A10).withValues(alpha: 0.46),
                ),
              ),
            ),
          ),
          SafeArea(
            child: AnimatedPadding(
              duration: const Duration(milliseconds: 150),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.only(bottom: viewInsets.bottom * 0.85),
              child: Center(
                child: SizedBox(
                  width: panelWidth,
                  height: panelHeight,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: Transform.scale(
                            scale: frameScale,
                            child: Image.asset(
                              _taskEditorPanelAsset,
                              width: _taskEditorAssetWidth,
                              height: _taskEditorAssetHeight,
                              fit: BoxFit.fill,
                              alignment: Alignment.center,
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: Padding(
                          padding: contentPadding,
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0x1AF8F1E6),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFF2F2218),
                                      width: 1.2,
                                    ),
                                  ),
                                  child: Text(
                                    widget.isEditing
                                        ? '\u7f16\u8f91\u4efb\u52a1'
                                        : '\u6dfb\u52a0\u4efb\u52a1',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Color(0xFF4D3623),
                                      fontWeight: FontWeight.w900,
                                      fontSize: 18,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.fromLTRB(
                                    12,
                                    8,
                                    10,
                                    8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0x1AF8F1E6),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: const Color(0xFF2F2218),
                                      width: 1.1,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _TaskEditorField(
                                        label: '\u4efb\u52a1\u540d',
                                        controller: _taskNameController,
                                        hintText:
                                            '\u4f8b\u5982\uff1a\u6574\u7406\u73a9\u5177',
                                        maxLength: _taskTitleMaxLength,
                                        textInputAction: TextInputAction.next,
                                      ),
                                      const SizedBox(height: 6),
                                      const Divider(
                                        height: 1,
                                        thickness: 1,
                                        color: Color(0xFF3E2E21),
                                      ),
                                      const SizedBox(height: 6),
                                      _TaskEditorField(
                                        label: '\u79ef\u5206',
                                        controller: _taskPointsController,
                                        hintText: '\u4f8b\u5982\uff1a10',
                                        keyboardType: TextInputType.number,
                                        maxLength: 4,
                                        inputFormatters: [
                                          FilteringTextInputFormatter
                                              .digitsOnly,
                                          LengthLimitingTextInputFormatter(4),
                                        ],
                                        textInputAction: TextInputAction.done,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 6),
                                if (_validationMessage != null)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 6),
                                    child: Text(
                                      _validationMessage!,
                                      style: const TextStyle(
                                        color: Color(0xFF8A3228),
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () =>
                                            Navigator.of(context).pop(),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: const Color(
                                            0xFF5C4A38,
                                          ),
                                          side: const BorderSide(
                                            color: Color(0xFF8E6C4D),
                                            width: 1.3,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          backgroundColor: const Color(
                                            0xFFF0E6D3,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 9,
                                          ),
                                        ),
                                        child: const Text('\u53d6\u6d88'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: FilledButton(
                                        onPressed: _save,
                                        style: FilledButton.styleFrom(
                                          backgroundColor: const Color(
                                            0xFFB67B56,
                                          ),
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 9,
                                          ),
                                        ),
                                        child: Text(
                                          widget.isEditing
                                              ? '\u4fdd\u5b58\u4fee\u6539'
                                              : '\u6dfb\u52a0\u4efb\u52a1',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskEditorField extends StatelessWidget {
  const _TaskEditorField({
    required this.label,

    required this.controller,

    required this.hintText,

    this.keyboardType,

    this.inputFormatters,

    this.maxLength,

    this.textInputAction,
  });

  final String label;

  final TextEditingController controller;

  final String hintText;

  final TextInputType? keyboardType;

  final List<TextInputFormatter>? inputFormatters;

  final int? maxLength;

  final TextInputAction? textInputAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Text(
          label,

          style: const TextStyle(
            color: Color(0xFF4D3623),

            fontWeight: FontWeight.w800,

            fontSize: 13,
          ),
        ),

        const SizedBox(height: 2),

        TextField(
          controller: controller,

          keyboardType: keyboardType,

          inputFormatters: inputFormatters,

          maxLength: maxLength,

          textInputAction: textInputAction,

          cursorColor: const Color(0xFF2F2218),

          style: const TextStyle(
            color: Color(0xFF4E3A27),

            fontWeight: FontWeight.w700,

            fontSize: 14,
          ),

          decoration: InputDecoration(
            hintText: hintText,

            hintStyle: const TextStyle(color: Color(0xA36F563D), fontSize: 13),

            isDense: true,

            counterText: '',

            contentPadding: const EdgeInsets.symmetric(
              horizontal: 2,

              vertical: 6,
            ),

            enabledBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Color(0xFF7A624A), width: 1.0),
            ),

            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Color(0xFF2F2218), width: 1.3),
            ),
          ),
        ),
      ],
    );
  }
}
