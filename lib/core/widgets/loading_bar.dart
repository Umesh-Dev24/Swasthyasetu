import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Animated horizontal loading bar used on the Splash screen.
/// Animates from 0 → 100% over [duration].
class AnimatedLoadingBar extends StatefulWidget {
  const AnimatedLoadingBar({
    super.key,
    this.width = 180,
    this.height = 3,
    this.duration = const Duration(milliseconds: 1800),
    this.trackColor,
    this.fillGradient,
    this.onComplete,
  });

  final double width;
  final double height;
  final Duration duration;
  final Color? trackColor;
  final LinearGradient? fillGradient;
  final VoidCallback? onComplete;

  @override
  State<AnimatedLoadingBar> createState() => _AnimatedLoadingBarState();
}

class _AnimatedLoadingBarState extends State<AnimatedLoadingBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _progress = CurvedAnimation(
      parent: _controller,
      curve: const Cubic(0.65, 0, 0.35, 1),
    );
    _controller.forward().then((_) => widget.onComplete?.call());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.height / 2),
        child: Stack(
          children: [
            // Track
            Container(
              width: widget.width,
              height: widget.height,
              color: widget.trackColor ?? AppColors.splashLoadingTrack,
            ),
            // Fill
            AnimatedBuilder(
              animation: _progress,
              builder: (_, __) => FractionallySizedBox(
                widthFactor: _progress.value,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: widget.fillGradient ??
                        const LinearGradient(
                          colors: [
                            AppColors.onPrimary,
                            Color(0xCCFFFFFF),
                          ],
                        ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
