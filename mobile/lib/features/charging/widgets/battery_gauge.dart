import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';


//        ▁▁▁
//      ┌─────┐
//      │     │
//      │  ⚡ │   ← the percentage, and a bolt while power is flowing
//      │█████│
//      └─────┘


class BatteryGauge extends StatelessWidget {
  const BatteryGauge({
    super.key,
    required this.percent,
    required this.charging,
    this.paused = false,
  });

  final int percent;

  final bool charging;

  final bool paused;

  static const _width = 128.0;
  static const _height = 210.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final fill = paused ? c.primary : (charging ? c.success : c.muted);

    final level = (percent.clamp(0, 100)) / 100;

    return Semantics(
      label: 'Battery $percent percent, ${charging ? 'charging' : paused ? 'paused' : 'not charging'}',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 34,
            height: 10,
            decoration: BoxDecoration(
              color: c.outlineStrong,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
            ),
          ),

          Container(
            width: _width,
            height: _height,
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: c.surfaceMuted,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: c.outlineStrong, width: 2.5),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: AnimatedFractionallySizedBox(
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeOut,
                      widthFactor: 1,
                      heightFactor: level,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [fill, fill.withValues(alpha: 0.62)],
                          ),
                        ),
                      ),
                    ),
                  ),

                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (charging)
                          Icon(Icons.bolt_rounded, size: 30, color: c.ink)
                        else if (paused)
                          Icon(Icons.pause_rounded, size: 26, color: c.ink),
                        Text(
                          '$percent%',
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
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
