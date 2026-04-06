import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flutter/material.dart';

enum HomeSceneDevice { mobile, tablet }

class HomeSceneTaskSeed {
  const HomeSceneTaskSeed({required this.title, required this.points});

  final String title;
  final int points;
}

class HomeScenePetSeed {
  const HomeScenePetSeed({required this.petId, required this.petType});

  final int petId;
  final String petType;
}

class HomeSceneGame extends FlameGame<World> with RiverpodGameMixin<World> {
  HomeSceneGame({
    required this.device,
    this.onOpenFamily,
    this.onOpenShop,
    this.onTaskItemLongPress,
    this.onTaskAddTap,
    this.onOpenPetDetail,
  }) : super(world: World()) {
    _profile = _profileFor(
      device,
      onTaskTap: _showTaskPanel,
      onOpenFamily: onOpenFamily,
      onOpenShop: onOpenShop,
    );
  }

  final HomeSceneDevice device;
  final VoidCallback? onOpenFamily;
  final VoidCallback? onOpenShop;
  final void Function(String taskLabel, Offset globalPosition)?
  onTaskItemLongPress;
  final Future<void> Function()? onTaskAddTap;
  final void Function(int petId)? onOpenPetDetail;
  late final _SceneProfile _profile;

  late Vector2 _sceneSize;
  late final _SceneBackgroundComponent _background;
  final List<_AnimatedSceneComponent> _animatedComponents =
      <_AnimatedSceneComponent>[];
  _TaskPanelOverlay? _taskPanelOverlay;
  final List<_TaskPanelEntry> _taskEntries = <_TaskPanelEntry>[];
  final List<HomeScenePetSeed> _petEntries = <HomeScenePetSeed>[];
  Vector2? _lastUiLayoutSize;

  bool _ready = false;
  bool _exitTriggered = false;

  static const _IconTileStyle _leftTileStyle = _IconTileStyle(
    fill: Color(0xFFF4F0E5),
    border: Color(0xFF7A6D5C),
    shadow: Color(0x407A6D5C),
    iconBg: Color(0xFFE8C870),
    iconFg: Color(0xFF5A4A2B),
    label: Color(0xFF5A4A2B),
  );

  static const _IconTileStyle _rightPinkTileStyle = _IconTileStyle(
    fill: Color(0xFFE8BCAB),
    border: Color(0xFF7A5F55),
    shadow: Color(0x407A5F55),
    iconBg: Color(0xFFE2B28E),
    iconFg: Color(0xFF694A38),
    label: Color(0xFF694A38),
  );

  static const _IconTileStyle _rightGreenTileStyle = _IconTileStyle(
    fill: Color(0xFFAAC48B),
    border: Color(0xFF5C6F49),
    shadow: Color(0x405C6F49),
    iconBg: Color(0xFFE8CF83),
    iconFg: Color(0xFF5D4E2E),
    label: Color(0xFF4B5C3C),
  );

  static _SceneProfile _profileFor(
    HomeSceneDevice device, {
    required VoidCallback onTaskTap,
    VoidCallback? onOpenFamily,
    VoidCallback? onOpenShop,
  }) {
    return switch (device) {
      HomeSceneDevice.mobile => _mobileProfile(
        onTaskTap: onTaskTap,
        onOpenFamily: onOpenFamily,
        onOpenShop: onOpenShop,
      ),
      HomeSceneDevice.tablet => _tabletProfile(
        onTaskTap: onTaskTap,
        onOpenFamily: onOpenFamily,
        onOpenShop: onOpenShop,
      ),
    };
  }

  static _SceneProfile _mobileProfile({
    required VoidCallback onTaskTap,
    VoidCallback? onOpenFamily,
    VoidCallback? onOpenShop,
  }) {
    return _SceneProfile(
      backgroundAsset: 'scenes/m4.png',
      specs: <_UiSpec>[
        _IconTileSpec(
          rect: const _RectFactor(0.040, 0.052, 0.125, 0.065),
          icon: '\u{1F4DD}',
          label: '\u4EFB\u52A1',
          style: _leftTileStyle,
          entryDelay: 0.22,
          entryOffset: 70,
          onTap: onTaskTap,
        ),
        _IconTileSpec(
          rect: _RectFactor(0.040, 0.136, 0.125, 0.065),
          icon: '\u{1F46A}',
          label: '\u5BB6\u5EAD',
          style: _leftTileStyle,
          entryDelay: 0.30,
          entryOffset: 70,
          onTap: onOpenFamily,
        ),
        const _IconTileSpec(
          rect: _RectFactor(0.835, 0.052, 0.125, 0.065),
          icon: '\u2699',
          label: '\u8BBE\u7F6E',
          style: _rightPinkTileStyle,
          entryDelay: 0.38,
          entryOffset: 70,
        ),
        _IconTileSpec(
          rect: _RectFactor(0.835, 0.136, 0.125, 0.065),
          icon: '\u{1F6D2}',
          label: '\u5546\u5E97',
          style: _rightGreenTileStyle,
          entryDelay: 0.46,
          entryOffset: 70,
          onTap: onOpenShop,
        ),
      ],
    );
  }

  static _SceneProfile _tabletProfile({
    required VoidCallback onTaskTap,
    VoidCallback? onOpenFamily,
    VoidCallback? onOpenShop,
  }) {
    return _SceneProfile(
      backgroundAsset: 'scenes/ipad1.png',
      specs: <_UiSpec>[
        _IconTileSpec(
          rect: const _RectFactor(0.034, 0.070, 0.080, 0.120),
          icon: '\u{1F4DD}',
          label: '\u4EFB\u52A1',
          style: _leftTileStyle,
          entryDelay: 0.18,
          entryOffset: 46,
          onTap: onTaskTap,
        ),
        _IconTileSpec(
          rect: _RectFactor(0.034, 0.208, 0.080, 0.120),
          icon: '\u{1F46A}',
          label: '\u5BB6\u5EAD',
          style: _leftTileStyle,
          entryDelay: 0.24,
          entryOffset: 46,
          onTap: onOpenFamily,
        ),
        const _IconTileSpec(
          rect: _RectFactor(0.886, 0.070, 0.080, 0.120),
          icon: '\u2699',
          label: '\u8BBE\u7F6E',
          style: _rightPinkTileStyle,
          entryDelay: 0.30,
          entryOffset: 46,
        ),
        _IconTileSpec(
          rect: _RectFactor(0.886, 0.208, 0.080, 0.120),
          icon: '\u{1F6D2}',
          label: '\u5546\u5E97',
          style: _rightGreenTileStyle,
          entryDelay: 0.36,
          entryOffset: 46,
          onTap: onOpenShop,
        ),
      ],
    );
  }

  void replacePetEntries(List<HomeScenePetSeed> pets) {
    _petEntries
      ..clear()
      ..addAll(pets.where((item) => item.petId > 0));

    if (_ready) {
      _rebuildUiFromProfile();
    }
  }

  List<_PetSpriteSpec> _buildPetSpecs() {
    if (_petEntries.isEmpty) {
      return const <_PetSpriteSpec>[];
    }

    return switch (device) {
      HomeSceneDevice.mobile => _buildMobilePetSpecs(),
      HomeSceneDevice.tablet => _buildTabletPetSpecs(),
    };
  }

  List<_PetSpriteSpec> _buildMobilePetSpecs() {
    const maxColumns = 4;
    const centerXStart = 0.26;
    const centerXEnd = 0.74;
    const topStart = 0.69;
    const rowStep = 0.085;
    const width = 0.17;
    const height = 0.11;

    return List<_PetSpriteSpec>.generate(_petEntries.length, (index) {
      final pet = _petEntries[index];
      final column = index % maxColumns;
      final row = index ~/ maxColumns;
      final columnProgress = maxColumns == 1 ? 0.5 : column / (maxColumns - 1);
      final centerX =
          centerXStart + ((centerXEnd - centerXStart) * columnProgress);
      final top = topStart + (row * rowStep) + (column.isOdd ? 0.012 : 0);
      final petType = _normalizedPetType(pet.petType, index: index);
      return _PetSpriteSpec(
        rect: _RectFactor(centerX - (width * 0.5), top, width, height),
        assetPath: _petAssetPathForType(petType),
        cropRect: _petCropRectForType(petType),
        entryDelay: 0.68 + (index * 0.04),
        entryOffset: 44,
        onTap: () => onOpenPetDetail?.call(pet.petId),
      );
    });
  }

  List<_PetSpriteSpec> _buildTabletPetSpecs() {
    const maxColumns = 5;
    const centerXStart = 0.34;
    const centerXEnd = 0.70;
    const topStart = 0.73;
    const rowStep = 0.12;
    const width = 0.11;
    const height = 0.15;

    return List<_PetSpriteSpec>.generate(_petEntries.length, (index) {
      final pet = _petEntries[index];
      final column = index % maxColumns;
      final row = index ~/ maxColumns;
      final columnProgress = maxColumns == 1 ? 0.5 : column / (maxColumns - 1);
      final centerX =
          centerXStart + ((centerXEnd - centerXStart) * columnProgress);
      final top = topStart + (row * rowStep) + (column.isOdd ? 0.010 : 0);
      final petType = _normalizedPetType(pet.petType, index: index);
      return _PetSpriteSpec(
        rect: _RectFactor(centerX - (width * 0.5), top, width, height),
        assetPath: _petAssetPathForType(petType),
        cropRect: _petCropRectForType(petType),
        entryDelay: 0.58 + (index * 0.035),
        entryOffset: 34,
        onTap: () => onOpenPetDetail?.call(pet.petId),
      );
    });
  }

  String _normalizedPetType(String petType, {required int index}) {
    final normalized = petType.trim().toLowerCase();
    if (normalized == 'cat' || normalized == 'dog') {
      return normalized;
    }
    return index.isEven ? 'dog' : 'cat';
  }

  String _petAssetPathForType(String petType) {
    return switch (petType) {
      'cat' => 'images/pets/cat_lie.png',
      _ => 'images/pets/dog_sleep_clean.png',
    };
  }

  _RectFactor _petCropRectForType(String petType) {
    return switch (petType) {
      'cat' => const _RectFactor(0.140, 0.340, 0.740, 0.400),
      _ => const _RectFactor(0.220, 0.300, 0.560, 0.420),
    };
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (size.x <= 0 || size.y <= 0) {
      return;
    }

    _sceneSize = size.clone();
    camera.viewfinder.position = _sceneSize / 2;
    if (_ready) {
      _background.updateSceneSize(_sceneSize);
      _taskPanelOverlay?.updateSceneSize(_sceneSize);
      if (_needsUiRebuild()) {
        _rebuildUiFromProfile();
      }
    }
  }

  void _showTaskPanel() {
    if (!_ready || _taskPanelOverlay != null) {
      return;
    }
    final overlay = _TaskPanelOverlay(
      sceneSize: _sceneSize,
      isTablet: device == HomeSceneDevice.tablet,
      onRemoved: () => _taskPanelOverlay = null,
      onTaskItemLongPress: onTaskItemLongPress,
      onAddTaskTap: onTaskAddTap,
      taskEntries: List<_TaskPanelEntry>.from(_taskEntries),
    );
    _taskPanelOverlay = overlay;
    world.add(overlay);
  }

  void replaceTaskEntries(List<HomeSceneTaskSeed> tasks) {
    _taskEntries.clear();

    var index = 0;
    for (final task in tasks) {
      if (_taskEntries.length >= _TaskPanelOverlay._maxTaskCount) {
        break;
      }

      final normalized = task.title.trim();
      if (normalized.isEmpty) {
        continue;
      }

      _taskEntries.add(
        _TaskPanelEntry(
          label: normalized,
          highlighted: index.isEven,
          points: task.points > 0 ? task.points : 10,
        ),
      );
      index += 1;
    }

    _taskPanelOverlay?.replaceEntries(List<_TaskPanelEntry>.from(_taskEntries));
  }

  void removeTaskItem(String taskLabel) {
    final normalized = taskLabel.trim();
    final index = _taskEntries.indexWhere((item) => item.label == normalized);
    if (index < 0) {
      return;
    }
    _taskEntries.removeAt(index);
    _taskPanelOverlay?.removeTaskItem(normalized);
  }

  int? taskPointsOf(String taskLabel) {
    final normalized = taskLabel.trim();
    final index = _taskEntries.indexWhere((item) => item.label == normalized);
    if (index < 0) {
      return null;
    }
    return _taskEntries[index].points;
  }

  bool addTaskItem(String taskLabel, {int points = 10}) {
    final normalized = taskLabel.trim();
    if (normalized.isEmpty ||
        _taskEntries.length >= _TaskPanelOverlay._maxTaskCount) {
      return false;
    }
    if (_taskEntries.any((item) => item.label == normalized)) {
      return false;
    }

    final safePoints = points > 0 ? points : 10;
    final index = _taskEntries.length;
    final entry = _TaskPanelEntry(
      label: normalized,
      highlighted: index.isEven,
      points: safePoints,
    );
    _taskEntries.add(entry);
    _taskPanelOverlay?.addTaskItemFromEntry(entry);
    return true;
  }

  bool updateTaskItem({
    required String oldTaskLabel,
    required String newTaskLabel,
    int? points,
  }) {
    final oldNormalized = oldTaskLabel.trim();
    final normalized = newTaskLabel.trim();
    if (oldNormalized.isEmpty || normalized.isEmpty) {
      return false;
    }

    final index = _taskEntries.indexWhere(
      (item) => item.label == oldNormalized,
    );
    if (index < 0) {
      return false;
    }

    final hasDuplicate = _taskEntries.any(
      (item) => item.label == normalized && item.label != oldNormalized,
    );
    if (hasDuplicate) {
      return false;
    }

    final currentPoints = _taskEntries[index].points;
    final safePoints = points == null
        ? currentPoints
        : (points > 0 ? points : currentPoints);

    _taskEntries[index] = _taskEntries[index].copyWith(
      label: normalized,
      points: safePoints,
    );
    _taskPanelOverlay?.updateTaskItem(
      oldTaskLabel: oldNormalized,
      newTaskLabel: normalized,
    );
    return true;
  }

  @override
  Color backgroundColor() => const Color(0xFFF6E8CB);

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    _sceneSize = size.clone();
    camera.viewfinder.position = _sceneSize / 2;
    images.prefix = 'assets/';

    final backgroundSprite = Sprite(
      await images.load(_profile.backgroundAsset),
    );
    _background = _SceneBackgroundComponent(
      sprite: backgroundSprite,
      sceneSize: _sceneSize,
    );
    await world.add(_background);

    _addAmbientDust();
    if (_sceneSize.x > 0 && _sceneSize.y > 0) {
      _rebuildUiFromProfile();
    }

    _ready = true;
  }

  void startExitAnimation() {
    if (!_ready || _exitTriggered) {
      return;
    }
    _exitTriggered = true;

    _background.startExit();
    _taskPanelOverlay?.startExit();

    for (var i = 0; i < _animatedComponents.length; i++) {
      _animatedComponents[i].playExit(delay: 0.018 * i);
    }
  }

  void _addAmbientDust() {
    final dustSpecs = <({double x, double y, double radius, double delay})>[
      (x: 0.18, y: 0.22, radius: 7, delay: 0.10),
      (x: 0.32, y: 0.18, radius: 6, delay: 0.22),
      (x: 0.52, y: 0.28, radius: 5, delay: 0.28),
      (x: 0.66, y: 0.20, radius: 7, delay: 0.34),
      (x: 0.76, y: 0.36, radius: 6, delay: 0.42),
      (x: 0.24, y: 0.64, radius: 8, delay: 0.48),
      (x: 0.56, y: 0.70, radius: 7, delay: 0.56),
      (x: 0.82, y: 0.80, radius: 6, delay: 0.64),
    ];

    for (final spec in dustSpecs) {
      final dust = CircleComponent(
        radius: spec.radius,
        position: Vector2(_sceneSize.x * spec.x, _sceneSize.y * spec.y),
        anchor: Anchor.center,
        paint: Paint()..color = const Color(0xFFDDB980).withValues(alpha: 0),
        priority: 2,
      );

      dust.add(
        OpacityEffect.to(
          0.36,
          EffectController(
            duration: 0.7,
            startDelay: 0.35 + spec.delay,
            curve: Curves.easeOut,
          ),
        ),
      );

      dust.add(
        MoveEffect.by(
          Vector2(0, -(10 + (spec.radius * 1.4))),
          EffectController(
            duration: 2.8 + spec.delay,
            alternate: true,
            infinite: true,
            startDelay: 0.9 + spec.delay,
            curve: Curves.easeInOutSine,
          ),
        ),
      );

      world.add(dust);
    }
  }

  bool _needsUiRebuild() {
    final lastSize = _lastUiLayoutSize;
    if (lastSize == null) {
      return true;
    }
    return (lastSize.x - _sceneSize.x).abs() > 0.5 ||
        (lastSize.y - _sceneSize.y).abs() > 0.5;
  }

  void _rebuildUiFromProfile() {
    for (final component in List<_AnimatedSceneComponent>.from(
      _animatedComponents,
    )) {
      component.removeFromParent();
    }
    _animatedComponents.clear();

    final sceneSpecs = <_UiSpec>[..._profile.specs, ..._buildPetSpecs()];

    for (final spec in sceneSpecs) {
      _addAnimated(spec.build(_sceneSize));
    }
    _lastUiLayoutSize = _sceneSize.clone();
  }

  void _addAnimated(_AnimatedSceneComponent component) {
    _animatedComponents.add(component);
    world.add(component);
  }
}

class _SceneProfile {
  const _SceneProfile({required this.backgroundAsset, required this.specs});

  final String backgroundAsset;
  final List<_UiSpec> specs;
}

class _RectFactor {
  const _RectFactor(this.left, this.top, this.width, this.height);

  final double left;
  final double top;
  final double width;
  final double height;

  Rect resolve(Vector2 sceneSize) {
    return Rect.fromLTWH(
      sceneSize.x * left,
      sceneSize.y * top,
      sceneSize.x * width,
      sceneSize.y * height,
    );
  }
}

abstract class _UiSpec {
  const _UiSpec({
    required this.rect,
    required this.entryDelay,
    required this.entryOffset,
  });

  final _RectFactor rect;
  final double entryDelay;
  final double entryOffset;

  _AnimatedSceneComponent build(Vector2 sceneSize);
}

class _IconTileSpec extends _UiSpec {
  const _IconTileSpec({
    required super.rect,
    required this.icon,
    required this.label,
    required this.style,
    this.onTap,
    required super.entryDelay,
    required super.entryOffset,
  });

  final String icon;
  final String label;
  final _IconTileStyle style;
  final VoidCallback? onTap;

  @override
  _AnimatedSceneComponent build(Vector2 sceneSize) {
    final resolved = rect.resolve(sceneSize);
    return _IconTileComponent(
      rect: resolved,
      icon: icon,
      label: label,
      style: style,
      onTap: onTap,
      entryDelay: entryDelay,
      entryOffset: entryOffset,
    );
  }
}

class _PetSpriteSpec extends _UiSpec {
  const _PetSpriteSpec({
    required super.rect,
    required this.assetPath,
    this.cropRect,
    this.onTap,
    required super.entryDelay,
    required super.entryOffset,
  });

  final String assetPath;
  final _RectFactor? cropRect;
  final VoidCallback? onTap;

  @override
  _AnimatedSceneComponent build(Vector2 sceneSize) {
    final resolved = rect.resolve(sceneSize);
    return _PetSpriteComponent(
      rect: resolved,
      assetPath: assetPath,
      cropRect: cropRect,
      onTap: onTap,
      entryDelay: entryDelay,
      entryOffset: entryOffset,
    );
  }
}

class _SceneBackgroundComponent extends SpriteComponent {
  _SceneBackgroundComponent({
    required Sprite sprite,
    required Vector2 sceneSize,
  }) : _sceneSize = sceneSize.clone(),
       _sourceSize = sprite.srcSize.clone(),
       super(
         sprite: sprite,
         anchor: Anchor.center,
         position: sceneSize / 2,
         priority: 0,
       ) {
    paint.blendMode = BlendMode.srcOver;
  }

  Vector2 _sceneSize;
  final Vector2 _sourceSize;
  bool _exitStarted = false;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _applyCoverLayout();
    opacity = 0;
    scale = Vector2.all(1.018);

    add(
      OpacityEffect.to(
        1,
        EffectController(duration: 0.68, curve: Curves.easeOut),
      ),
    );

    add(
      ScaleEffect.to(
        Vector2.all(1),
        EffectController(duration: 1.32, curve: Curves.easeOutCubic),
      ),
    );
  }

  void updateSceneSize(Vector2 sceneSize) {
    _sceneSize = sceneSize.clone();
    _applyCoverLayout();
  }

  void _applyCoverLayout() {
    final scaleFactor = math.max(
      _sceneSize.x / _sourceSize.x,
      _sceneSize.y / _sourceSize.y,
    );
    size = _sourceSize * scaleFactor;
    position = _sceneSize / 2;
  }

  void startExit() {
    if (_exitStarted) {
      return;
    }
    _exitStarted = true;

    add(
      OpacityEffect.to(
        0,
        EffectController(duration: 0.24, curve: Curves.easeIn),
      ),
    );
  }
}

abstract class _AnimatedSceneComponent extends PositionComponent
    with HasPaint, TapCallbacks {
  _AnimatedSceneComponent({
    required super.position,
    required super.size,
    required this.entryDelay,
    required this.entryOffset,
    this.onTap,
  }) : super(anchor: Anchor.topLeft);

  final double entryDelay;
  final double entryOffset;
  final VoidCallback? onTap;

  late final Vector2 _restPosition;
  bool _exitStarted = false;
  double _targetScale = 1;
  bool _pressed = false;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    _restPosition = position.clone();
    position = _restPosition + Vector2(0, entryOffset);
    opacity = 0;

    add(
      MoveEffect.to(
        _restPosition,
        EffectController(
          duration: 0.44,
          startDelay: entryDelay,
          curve: Curves.easeOutCubic,
        ),
      ),
    );

    add(
      OpacityEffect.to(
        1,
        EffectController(
          duration: 0.36,
          startDelay: entryDelay,
          curve: Curves.easeOut,
        ),
      ),
    );
  }

  void playExit({required double delay}) {
    if (_exitStarted) {
      return;
    }
    _exitStarted = true;

    add(
      MoveEffect.by(
        Vector2(0, -(entryOffset * 0.7 + 18)),
        EffectController(
          duration: 0.28,
          startDelay: delay,
          curve: Curves.easeIn,
        ),
      ),
    );

    add(
      OpacityEffect.to(
        0,
        EffectController(
          duration: 0.24,
          startDelay: delay,
          curve: Curves.easeIn,
        ),
      ),
    );
  }

  @override
  bool containsLocalPoint(Vector2 point) {
    return point.x >= 0 &&
        point.y >= 0 &&
        point.x <= size.x &&
        point.y <= size.y;
  }

  @override
  void update(double dt) {
    super.update(dt);
    final nextScale =
        scale.x + ((_targetScale - scale.x) * math.min(1, dt * 16));
    scale.setValues(nextScale, nextScale);
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (_exitStarted) {
      return;
    }
    _pressed = true;
    _targetScale = 0.94;
    super.onTapDown(event);
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (_pressed && !_exitStarted) {
      onTap?.call();
    }
    _pressed = false;
    _targetScale = 1;
    super.onTapUp(event);
  }

  @override
  void onTapCancel(TapCancelEvent event) {
    _pressed = false;
    _targetScale = 1;
    super.onTapCancel(event);
  }
}

class _IconTileComponent extends _AnimatedSceneComponent {
  _IconTileComponent({
    required Rect rect,
    required this.icon,
    required this.label,
    required this.style,
    required super.entryDelay,
    required super.entryOffset,
    super.onTap,
  }) : super(
         position: Vector2(rect.left, rect.top),
         size: Vector2(rect.width, rect.height),
       );

  final String icon;
  final String label;
  final _IconTileStyle style;

  @override
  void render(Canvas canvas) {
    final alpha = opacity.clamp(0, 1).toDouble();

    final shadowRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, size.y * 0.07, size.x, size.y),
      Radius.circular(size.y * 0.28),
    );
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.x, size.y),
      Radius.circular(size.y * 0.28),
    );

    canvas.drawRRect(
      shadowRect,
      Paint()..color = _applyOpacity(style.shadow, alpha),
    );
    canvas.drawRRect(
      bodyRect,
      Paint()..color = _applyOpacity(style.fill, alpha),
    );
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..color = _applyOpacity(style.border, alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    final iconCenter = Offset(size.x * 0.28, size.y * 0.5);
    canvas.drawCircle(
      iconCenter,
      size.y * 0.24,
      Paint()..color = _applyOpacity(style.iconBg, alpha),
    );

    _drawCenteredText(
      canvas,
      text: icon,
      center: iconCenter,
      fontSize: size.y * 0.42,
      color: _applyOpacity(style.iconFg, alpha),
      weight: FontWeight.w700,
    );

    _drawCenteredText(
      canvas,
      text: label,
      center: Offset(size.x * 0.68, size.y * 0.52),
      fontSize: size.y * 0.23,
      color: _applyOpacity(style.label, alpha),
      weight: FontWeight.w700,
    );
  }
}

class _PetSpriteComponent extends _AnimatedSceneComponent
    with HasGameReference<HomeSceneGame> {
  _PetSpriteComponent({
    required Rect rect,
    required this.assetPath,
    this.cropRect,
    required super.entryDelay,
    required super.entryOffset,
    super.onTap,
  }) : super(
         position: Vector2(rect.left, rect.top),
         size: Vector2(rect.width, rect.height),
       );

  final String assetPath;
  final _RectFactor? cropRect;

  Sprite? _sprite;
  final Paint _spritePaint = Paint();

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    final image = await game.images.load(assetPath);
    final clip = cropRect;
    if (clip == null) {
      _sprite = Sprite(image);
      return;
    }

    final sourceSize = Vector2(image.width.toDouble(), image.height.toDouble());
    final sourceRect = clip.resolve(sourceSize);
    _sprite = Sprite(
      image,
      srcPosition: Vector2(sourceRect.left, sourceRect.top),
      srcSize: Vector2(sourceRect.width, sourceRect.height),
    );
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final sprite = _sprite;
    if (sprite == null) {
      return;
    }

    _spritePaint.color = const Color(
      0xFFFFFFFF,
    ).withValues(alpha: opacity.clamp(0, 1).toDouble());
    sprite.render(canvas, size: size, overridePaint: _spritePaint);
  }
}

class _TaskPanelEntry {
  const _TaskPanelEntry({
    required this.label,
    required this.highlighted,
    this.points = 10,
  });

  final String label;
  final bool highlighted;
  final int points;

  _TaskPanelEntry copyWith({String? label, bool? highlighted, int? points}) {
    return _TaskPanelEntry(
      label: label ?? this.label,
      highlighted: highlighted ?? this.highlighted,
      points: points ?? this.points,
    );
  }
}

class _TaskPanelOverlay extends PositionComponent
    with HasGameReference<HomeSceneGame>, TapCallbacks {
  _TaskPanelOverlay({
    required Vector2 sceneSize,
    required this.isTablet,
    required this.onRemoved,
    required this.onTaskItemLongPress,
    required this.onAddTaskTap,
    required this.taskEntries,
  }) : _sceneSize = sceneSize.clone(),
       super(
         position: Vector2.zero(),
         size: sceneSize.clone(),
         anchor: Anchor.topLeft,
         priority: 88,
       );

  static const String _taskSheetAsset = 'images/ui/task_sheet.png';
  static const String _taskTopAsset = 'images/ui/task_top.png';
  static const _RectFactor _sheetBoardRect = _RectFactor(
    0.0467,
    0.1582,
    0.4399,
    0.6373,
  );

  final bool isTablet;
  final VoidCallback onRemoved;
  final void Function(String taskLabel, Offset globalPosition)?
  onTaskItemLongPress;
  final Future<void> Function()? onAddTaskTap;
  final List<_TaskPanelEntry> taskEntries;
  Vector2 _sceneSize;

  static const int _maxTaskCount = 10;
  static const double _rowWidthFactor = 0.74;
  static const double _rowHeightFactor = 0.112;
  static const double _addButtonWidthFactor = 0.44;
  static const double _addButtonHeightFactor = 0.108;
  static const double _firstRowTopPaddingFactor = 0.25;
  static const double _minRowGapFactor = 0.16;
  static const double _panelBottomPaddingFactor = 0.105;
  static const double _rowToButtonGapFactor = 0.30;
  static const double _titleYFactor = 0.075;
  static const double _minPanelHeightFactor = 0.72;

  late final PositionComponent _panelRoot;
  late final Vector2 _basePanelSize;
  late final SpriteComponent _panelBoard;
  late final _TaskPanelActionButton _addTaskButton;
  late final PositionComponent _titleComponent;
  final List<_TaskPanelItem> _taskItems = <_TaskPanelItem>[];
  RectangleComponent? _backdropLayer;
  bool _panelReady = false;
  bool _exitStarted = false;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    final backdrop = RectangleComponent(
      position: Vector2.zero(),
      size: _sceneSize.clone(),
      anchor: Anchor.topLeft,
      paint: Paint()..color = const Color(0x5A0F0A05),
      priority: 0,
    );
    _backdropLayer = backdrop;
    add(backdrop);

    final sheetImage = await game.images.load(_taskSheetAsset);
    final sheetSize = Vector2(
      sheetImage.width.toDouble(),
      sheetImage.height.toDouble(),
    );
    final boardSprite = _spriteFromSheet(
      sheetImage,
      sheetSize,
      _sheetBoardRect,
    );
    final titleImage = await game.images.load(_taskTopAsset);
    final titleSprite = Sprite(titleImage);

    _basePanelSize = _panelBoardSize();
    final panelCenter = _sceneSize / 2;

    _panelRoot = PositionComponent(
      position: Vector2(panelCenter.x, panelCenter.y + (_sceneSize.y * 0.06)),
      size: _basePanelSize.clone(),
      anchor: Anchor.center,
      scale: Vector2.all(0.36),
      priority: 2,
    );
    add(_panelRoot);

    final boardComponent = SpriteComponent(
      sprite: boardSprite,
      position: _panelRoot.size / 2,
      size: _panelRoot.size,
      anchor: Anchor.center,
      priority: 0,
    );
    _panelBoard = boardComponent;
    _panelRoot.add(boardComponent);

    _panelRoot.add(
      MoveEffect.to(
        panelCenter,
        EffectController(duration: 0.72, curve: Curves.easeOutCubic),
      ),
    );
    _panelRoot.add(
      ScaleEffect.to(
        Vector2.all(1),
        EffectController(duration: 0.82, curve: Curves.easeOutBack),
      ),
    );

    const rowDelayBase = 0.70;
    const rowDelayStep = 0.24;
    final initialEntries = taskEntries;
    final initialLayout = _buildLayout(initialEntries.length);
    _resizePanelBoard(initialLayout.panelHeight);
    final rowWidth = _basePanelSize.x * _rowWidthFactor;
    final rowHeight = _basePanelSize.y * _rowHeightFactor;
    final firstRowY = initialLayout.firstRowCenterY;
    final rowGap = initialLayout.rowGap;
    for (var index = 0; index < initialEntries.length; index++) {
      final entry = initialEntries[index];
      final item =
          _buildTaskPanelItem(
              label: entry.label,
              highlighted: entry.highlighted,
              size: Vector2(rowWidth, rowHeight),
            )
            ..position = Vector2(
              _panelRoot.size.x * 0.5,
              -(_sceneSize.y * 1.05),
            )
            ..anchor = Anchor.center;

      _taskItems.add(item);
      _panelRoot.add(item);
      item.add(
        MoveEffect.to(
          Vector2(
            _panelRoot.size.x * 0.5,
            firstRowY + (index * (rowHeight + rowGap)),
          ),
          EffectController(
            duration: 1.32,
            startDelay: rowDelayBase + (rowDelayStep * index),
            curve: Curves.easeOutBack,
          ),
        ),
      );
    }

    final addTaskButton =
        _TaskPanelActionButton(
            label: '\u6DFB\u52A0\u4EFB\u52A1',
            size: Vector2(
              _basePanelSize.x * _addButtonWidthFactor,
              _basePanelSize.y * _addButtonHeightFactor,
            ),
          )
          ..position = Vector2(_panelRoot.size.x * 0.5, -(_sceneSize.y * 1.02))
          ..anchor = Anchor.center;
    _addTaskButton = addTaskButton;
    _panelRoot.add(addTaskButton);
    addTaskButton.add(
      MoveEffect.to(
        Vector2(_panelRoot.size.x * 0.5, initialLayout.addButtonCenterY),
        EffectController(
          duration: 1.04,
          startDelay:
              rowDelayBase + (initialEntries.length * rowDelayStep) - 0.08,
          curve: Curves.easeOutBack,
        ),
      ),
    );

    final titleAspectRatio = titleImage.height / titleImage.width;
    final titleWidth = _panelRoot.size.x * 0.30;
    final titleSize = Vector2(titleWidth, titleWidth * titleAspectRatio);
    final titleTopY = initialLayout.titleCenterY;
    final title = PositionComponent(
      position: Vector2(_panelRoot.size.x * 0.5, -(_sceneSize.y * 1.10)),
      size: titleSize,
      anchor: Anchor.center,
      priority: 3,
    );
    title.add(
      SpriteComponent(
        sprite: titleSprite,
        position: title.size / 2,
        size: title.size,
        anchor: Anchor.center,
      ),
    );
    title.add(
      TextComponent(
        text: '\u4efb\u52a1\u6e05\u5355',
        position: Vector2(title.size.x * 0.5, title.size.y * 0.52),
        anchor: Anchor.center,
        textRenderer: TextPaint(
          style: TextStyle(
            color: const Color(0xFF5B4327),
            fontSize: isTablet ? 28 : 20,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
    _titleComponent = title;
    _panelRoot.add(title);
    title.add(
      MoveEffect.to(
        Vector2(_panelRoot.size.x * 0.5, titleTopY),
        EffectController(
          duration: 1.08,
          startDelay:
              rowDelayBase + (initialEntries.length * rowDelayStep) + 0.16,
          curve: Curves.easeOutBack,
        ),
      ),
    );

    _panelReady = true;
  }

  @override
  bool containsLocalPoint(Vector2 point) {
    return point.x >= 0 &&
        point.y >= 0 &&
        point.x <= size.x &&
        point.y <= size.y;
  }

  _TaskPanelLayout _buildLayout(int rowCount) {
    final safeRowCount = math.max(1, rowCount);
    final rowHeight = _basePanelSize.y * _rowHeightFactor;
    final addButtonHeight = _basePanelSize.y * _addButtonHeightFactor;
    final topPadding = _basePanelSize.y * _firstRowTopPaddingFactor;
    final minGap = rowHeight * _minRowGapFactor;
    final bottomPadding = _basePanelSize.y * _panelBottomPaddingFactor;

    final requiredPanelHeight =
        topPadding +
        (safeRowCount * rowHeight) +
        ((safeRowCount - 1) * minGap) +
        addButtonHeight +
        bottomPadding +
        (rowHeight * _rowToButtonGapFactor);
    final minPanelHeight = _basePanelSize.y * _minPanelHeightFactor;
    final panelHeight = math.max(minPanelHeight, requiredPanelHeight);

    final addButtonCenterY =
        panelHeight - bottomPadding - (addButtonHeight * 0.5);
    final rowsBottomCenter =
        addButtonCenterY -
        (addButtonHeight * 0.5) -
        (rowHeight * _rowToButtonGapFactor) -
        (rowHeight * 0.5);

    double rowGap = 0;
    if (safeRowCount > 1) {
      rowGap =
          ((rowsBottomCenter - topPadding) / (safeRowCount - 1)) - rowHeight;
      rowGap = math.max(minGap, rowGap);
    }

    return _TaskPanelLayout(
      panelHeight: panelHeight,
      firstRowCenterY: topPadding,
      rowGap: rowGap,
      addButtonCenterY: addButtonCenterY,
      titleCenterY: panelHeight * _titleYFactor,
    );
  }

  void _resizePanelBoard(double panelHeight) {
    final nextSize = Vector2(_basePanelSize.x, panelHeight);
    if ((_panelRoot.size.y - panelHeight).abs() < 0.1) {
      return;
    }

    _panelRoot.size = nextSize;
    _panelBoard.size = nextSize;
    _panelBoard.position = nextSize / 2;
  }

  _TaskPanelItem _buildTaskPanelItem({
    required String label,
    required bool highlighted,
    required Vector2 size,
  }) {
    return _TaskPanelItem(
      highlighted: highlighted,
      label: label,
      onLongPress: (itemLabel, scenePoint) {
        onTaskItemLongPress?.call(
          itemLabel,
          Offset(scenePoint.x, scenePoint.y),
        );
      },
      size: size,
    );
  }

  void replaceEntries(List<_TaskPanelEntry> entries) {
    taskEntries
      ..clear()
      ..addAll(entries);

    if (!_panelReady) {
      return;
    }

    for (final item in _taskItems) {
      item.removeFromParent();
    }
    _taskItems.clear();

    final rowWidth = _basePanelSize.x * _rowWidthFactor;
    final rowHeight = _basePanelSize.y * _rowHeightFactor;
    for (final entry in entries) {
      final item =
          _buildTaskPanelItem(
              label: entry.label,
              highlighted: entry.highlighted,
              size: Vector2(rowWidth, rowHeight),
            )
            ..position = Vector2(
              _panelRoot.size.x * 0.5,
              _panelRoot.size.y * 0.5,
            )
            ..anchor = Anchor.center;
      _taskItems.add(item);
      _panelRoot.add(item);
    }

    _relayoutTaskRows(animated: false);
  }

  bool addTaskItemFromEntry(_TaskPanelEntry entry) {
    if (!_panelReady) {
      return false;
    }

    final normalized = entry.label.trim();
    if (normalized.isEmpty || _taskItems.length >= _maxTaskCount) {
      return false;
    }

    if (_taskItems.any((item) => item.label == normalized)) {
      return false;
    }

    final rowWidth = _basePanelSize.x * _rowWidthFactor;
    final rowHeight = _basePanelSize.y * _rowHeightFactor;
    final item =
        _buildTaskPanelItem(
            label: normalized,
            highlighted: entry.highlighted,
            size: Vector2(rowWidth, rowHeight),
          )
          ..position = Vector2(
            _panelRoot.size.x * 0.5,
            _panelRoot.size.y + rowHeight,
          )
          ..anchor = Anchor.center;

    _taskItems.add(item);
    _panelRoot.add(item);
    _relayoutTaskRows(animated: true);
    return true;
  }

  bool updateTaskItem({
    required String oldTaskLabel,
    required String newTaskLabel,
  }) {
    if (!_panelReady) {
      return false;
    }

    final normalized = newTaskLabel.trim();
    if (normalized.isEmpty) {
      return false;
    }

    final index = _taskItems.indexWhere((item) => item.label == oldTaskLabel);
    if (index < 0) {
      return false;
    }

    final hasDuplicate = _taskItems.any(
      (item) => item.label == normalized && item.label != oldTaskLabel,
    );
    if (hasDuplicate) {
      return false;
    }

    if (normalized == oldTaskLabel) {
      return true;
    }

    final oldItem = _taskItems[index];
    final replacement =
        _buildTaskPanelItem(
            label: normalized,
            highlighted: oldItem.highlighted,
            size: oldItem.size.clone(),
          )
          ..position = oldItem.position.clone()
          ..anchor = Anchor.center;

    _taskItems[index] = replacement;
    _panelRoot.add(replacement);
    oldItem.removeFromParent();
    return true;
  }

  void removeTaskItem(String taskLabel) {
    if (!_panelReady) {
      return;
    }

    final index = _taskItems.indexWhere((item) => item.label == taskLabel);
    if (index < 0) {
      return;
    }

    final removed = _taskItems.removeAt(index);
    removed.removeFromParent();
    _relayoutTaskRows(animated: true);
  }

  void _clearMoveEffects(PositionComponent component) {
    final effects = component.children.whereType<MoveEffect>().toList();
    for (final effect in effects) {
      effect.removeFromParent();
    }
  }

  void _relayoutTaskRows({required bool animated}) {
    final rowCount = _taskItems.length;
    final rowHeight = _basePanelSize.y * _rowHeightFactor;
    final layout = _buildLayout(rowCount);

    _resizePanelBoard(layout.panelHeight);

    for (var i = 0; i < _taskItems.length; i++) {
      final item = _taskItems[i];
      _clearMoveEffects(item);
      final target = Vector2(
        _panelRoot.size.x * 0.5,
        layout.firstRowCenterY + (i * (rowHeight + layout.rowGap)),
      );
      if (animated) {
        item.add(
          MoveEffect.to(
            target,
            EffectController(duration: 0.22, curve: Curves.easeOutCubic),
          ),
        );
      } else {
        item.position = target;
      }
    }

    final addButtonTarget = Vector2(
      _panelRoot.size.x * 0.5,
      layout.addButtonCenterY,
    );
    _clearMoveEffects(_addTaskButton);
    if (animated) {
      _addTaskButton.add(
        MoveEffect.to(
          addButtonTarget,
          EffectController(duration: 0.22, curve: Curves.easeOutCubic),
        ),
      );
    } else {
      _addTaskButton.position = addButtonTarget;
    }

    final titleTarget = Vector2(_panelRoot.size.x * 0.5, layout.titleCenterY);
    _clearMoveEffects(_titleComponent);
    if (animated) {
      _titleComponent.add(
        MoveEffect.to(
          titleTarget,
          EffectController(duration: 0.22, curve: Curves.easeOutCubic),
        ),
      );
    } else {
      _titleComponent.position = titleTarget;
    }
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (_exitStarted) {
      return;
    }

    if (!_panelReady) {
      startExit();
      super.onTapDown(event);
      return;
    }

    final panelPoint = _panelRoot.parentToLocal(event.localPosition);
    for (final item in _taskItems) {
      if (_isPointInCenteredComponent(item, panelPoint)) {
        super.onTapDown(event);
        return;
      }
    }

    if (_isPointInCenteredComponent(_addTaskButton, panelPoint)) {
      onAddTaskTap?.call();
      super.onTapDown(event);
      return;
    }

    final tappedInsidePanel = _panelRoot.containsLocalPoint(panelPoint);
    if (!tappedInsidePanel) {
      startExit();
    }

    super.onTapDown(event);
  }

  bool _isPointInCenteredComponent(
    PositionComponent component,
    Vector2 pointInParent,
  ) {
    final left = component.position.x - (component.size.x * 0.5);
    final right = component.position.x + (component.size.x * 0.5);
    final top = component.position.y - (component.size.y * 0.5);
    final bottom = component.position.y + (component.size.y * 0.5);
    return pointInParent.x >= left &&
        pointInParent.x <= right &&
        pointInParent.y >= top &&
        pointInParent.y <= bottom;
  }

  void updateSceneSize(Vector2 sceneSize) {
    _sceneSize = sceneSize.clone();
    size = _sceneSize.clone();
    _backdropLayer?.size = _sceneSize.clone();
  }

  void startExit() {
    if (_exitStarted) {
      return;
    }
    _exitStarted = true;
    removeFromParent();
  }

  Vector2 _panelBoardSize() {
    final edge = math.min(
      _sceneSize.x * (isTablet ? 0.58 : 0.78),
      _sceneSize.y * (isTablet ? 0.64 : 0.52),
    );
    return Vector2.all(edge);
  }

  Sprite _spriteFromSheet(
    ui.Image image,
    Vector2 sourceSize,
    _RectFactor factor,
  ) {
    final rect = factor.resolve(sourceSize);
    return Sprite(
      image,
      srcPosition: Vector2(rect.left, rect.top),
      srcSize: Vector2(rect.width, rect.height),
    );
  }

  @override
  void onRemove() {
    onRemoved();
    super.onRemove();
  }
}

class _TaskPanelLayout {
  const _TaskPanelLayout({
    required this.panelHeight,
    required this.firstRowCenterY,
    required this.rowGap,
    required this.addButtonCenterY,
    required this.titleCenterY,
  });

  final double panelHeight;
  final double firstRowCenterY;
  final double rowGap;
  final double addButtonCenterY;
  final double titleCenterY;
}

class _TaskPanelActionButton extends PositionComponent {
  _TaskPanelActionButton({required this.label, required Vector2 size})
    : super(size: size, anchor: Anchor.center);

  final String label;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    add(
      _TaskRowBackgroundComponent(
        highlighted: true,
        position: size / 2,
        size: size,
        anchor: Anchor.center,
      ),
    );
    add(
      TextComponent(
        text: '+ $label',
        position: size / 2,
        anchor: Anchor.center,
        textRenderer: TextPaint(
          style: TextStyle(
            color: const Color(0xFF5A4228),
            fontSize: size.y * 0.36,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}

class _TaskPanelItem extends PositionComponent with TapCallbacks {
  _TaskPanelItem({
    required this.highlighted,
    required this.label,
    required this.onLongPress,
    required Vector2 size,
  }) : super(size: size, anchor: Anchor.center);

  final bool highlighted;
  final String label;
  final void Function(String label, Vector2 scenePoint)? onLongPress;
  bool _legacyIconCleanupDone = false;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    add(
      _TaskRowBackgroundComponent(
        highlighted: highlighted,
        position: size / 2,
        size: size,
        anchor: Anchor.center,
      ),
    );
    add(
      TextComponent(
        text: label,
        position: Vector2(size.x * 0.12, size.y * 0.52),
        anchor: Anchor.centerLeft,
        textRenderer: TextPaint(
          style: TextStyle(
            color: const Color(0xFF5A4228),
            fontSize: size.y * 0.34,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  @override
  void update(double dt) {
    if (!_legacyIconCleanupDone) {
      // Hot reload may preserve old row icon sprites on existing instances.
      // Remove right-aligned small sprites that match the legacy icon shape.
      final legacyIconSprites = children.whereType<SpriteComponent>().where((
        sprite,
      ) {
        final isRightAligned = sprite.position.x >= size.x * 0.70;
        final isIconLikeSize =
            sprite.size.x <= size.y * 1.25 && sprite.size.y <= size.y * 1.25;
        return isRightAligned && isIconLikeSize;
      }).toList();
      for (final sprite in legacyIconSprites) {
        sprite.removeFromParent();
      }
      _legacyIconCleanupDone = true;
    }
    super.update(dt);
  }

  @override
  void onLongTapDown(TapDownEvent event) {
    onLongPress?.call(label, event.canvasPosition.clone());
    super.onLongTapDown(event);
  }
}

class _TaskRowBackgroundComponent extends PositionComponent {
  _TaskRowBackgroundComponent({
    required this.highlighted,
    required super.position,
    required super.size,
    required super.anchor,
  });

  final bool highlighted;
  final Paint _fillPaint = Paint();
  final Paint _strokePaint = Paint()..style = PaintingStyle.stroke;

  @override
  void render(Canvas canvas) {
    final radius = Radius.circular(size.y * 0.21);
    final rect = Rect.fromLTWH(0, 0, size.x, size.y);
    final rrect = RRect.fromRectAndRadius(rect, radius);

    _fillPaint.color = highlighted
        ? const Color(0xFFF3E3B8)
        : const Color(0xFFF6EFE2);
    _strokePaint
      ..color = const Color(0xA27E6243)
      ..strokeWidth = math.max(1.2, size.y * 0.045);

    canvas.drawRRect(rrect, _fillPaint);
    canvas.drawRRect(rrect, _strokePaint);
  }
}

class _IconTileStyle {
  const _IconTileStyle({
    required this.fill,
    required this.border,
    required this.shadow,
    required this.iconBg,
    required this.iconFg,
    required this.label,
  });

  final Color fill;
  final Color border;
  final Color shadow;
  final Color iconBg;
  final Color iconFg;
  final Color label;
}

Color _applyOpacity(Color color, double opacity) {
  return color.withValues(alpha: (color.a * opacity).clamp(0, 1).toDouble());
}

void _drawCenteredText(
  Canvas canvas, {
  required String text,
  required Offset center,
  required double fontSize,
  required Color color,
  FontWeight weight = FontWeight.w700,
}) {
  final textPainter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: weight,
        height: 1,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  textPainter.paint(
    canvas,
    Offset(
      center.dx - textPainter.width / 2,
      center.dy - textPainter.height / 2,
    ),
  );
}
