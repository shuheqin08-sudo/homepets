import 'package:flutter/material.dart';
import '../models/pet.dart';

class PetAvatar extends StatelessWidget {
  final Pet pet;
  final double size;

  const PetAvatar({super.key, required this.pet, this.size = 48});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Pet emoji
          Text(pet.displayEmoji, style: TextStyle(fontSize: size * 0.8)),
          // Crown on top
          if (pet.hasCrown)
            Positioned(
              top: 0,
              left: size * 0.3,
              child: Text('👑', style: TextStyle(fontSize: size * 0.35)),
            ),
        ],
      ),
    );
  }
}
