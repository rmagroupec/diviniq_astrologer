import 'package:flutter/material.dart';

class RingingWave extends StatelessWidget {
  final Animation<double> animation;

  const RingingWave({super.key, required this.animation});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: List.generate(3, (index) {
        final delay = index * 0.3;
        final value =
            ((animation.value + delay) % 1.0);

        return Container(
          width: 140 + (value * 80),
          height: 140 + (value * 80),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.purpleAccent.withOpacity(
                (1 - value).clamp(0.0, 1.0),
              ),
              width: 2,
            ),
          ),
        );
      }),
    );
  }
}
