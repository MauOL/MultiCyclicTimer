import 'package:flutter/material.dart';

/// Círculo de progreso con el tiempo restante en el centro.
class CircularTimeDisplay extends StatelessWidget {
  const CircularTimeDisplay({
    super.key,
    required this.progress,
    required this.time,
    this.topLabel,
    this.bottomLabel,
    this.size = 280,
  });

  final double progress;
  final String time;
  final String? topLabel;
  final String? bottomLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Positioned.fill(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: progress),
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
              builder: (BuildContext context, double value, Widget? _) {
                return CircularProgressIndicator(
                  value: value,
                  strokeWidth: 12,
                  strokeCap: StrokeCap.round,
                  backgroundColor:
                      scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                  valueColor: AlwaysStoppedAnimation<Color>(scheme.primary),
                );
              },
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (topLabel != null)
                Text(
                  topLabel!,
                  style: TextStyle(
                    fontSize: 13,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface.withValues(alpha: 0.55),
                  ),
                ),
              const SizedBox(height: 6),
              Text(
                time,
                style: const TextStyle(
                  fontSize: 54,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                  fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
              if (bottomLabel != null) ...<Widget>[
                const SizedBox(height: 6),
                Text(
                  bottomLabel!,
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.onSurface.withValues(alpha: 0.45),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}