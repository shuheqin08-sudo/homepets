import 'package:flutter/widgets.dart';

import 'game/home_scene_game.dart';
import 'home_scene_flame_view.dart';

class HomeIslandIpadScreen extends StatelessWidget {
  const HomeIslandIpadScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const HomeSceneFlameView(device: HomeSceneDevice.tablet);
  }
}
