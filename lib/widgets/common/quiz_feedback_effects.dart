import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Picture-4 inspired bright lime progress bar on a translucent purple track.
class QuizProgressBar extends StatelessWidget {
  const QuizProgressBar({
    super.key,
    required this.value,
    this.height = 10,
  });

  final double value;
  final double height;

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(height),
      ),
      clipBehavior: Clip.antiAlias,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: clamped),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        builder: (context, animatedValue, _) {
          return FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: animatedValue,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.quizLime,
                borderRadius: BorderRadius.circular(height),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Picture-4 inspired A/B/C/D answer option tile with:
/// - Horizontal damped shake animation on wrong answer
/// - Spring pop + sparkle burst animation on correct answer
class QuizAnswerOptionTile extends StatefulWidget {
  const QuizAnswerOptionTile({
    super.key,
    required this.index,
    required this.label,
    required this.answered,
    required this.isSelected,
    required this.isCorrect,
    required this.onTap,
  });

  final int index;
  final String label;
  final bool answered;
  final bool isSelected;
  final bool isCorrect;
  final VoidCallback? onTap;

  @override
  State<QuizAnswerOptionTile> createState() => _QuizAnswerOptionTileState();
}

class _QuizAnswerOptionTileState extends State<QuizAnswerOptionTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
  }

  @override
  void didUpdateWidget(covariant QuizAnswerOptionTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.answered && widget.answered) {
      if (widget.isSelected && !widget.isCorrect) {
        _controller.forward(from: 0);
      } else if (widget.isSelected && widget.isCorrect) {
        _controller.forward(from: 0);
      }
    } else if (oldWidget.answered && !widget.answered) {
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isWrongSelection =
        widget.answered && widget.isSelected && !widget.isCorrect;
    final bool isRightHighlight = widget.answered && widget.isCorrect;
    final bool isRightSelection =
        widget.answered && widget.isSelected && widget.isCorrect;
    final bool isDimmed =
        widget.answered && !widget.isSelected && !widget.isCorrect;

    Color fillColor = AppColors.white.withValues(alpha: 0.12);
    Color borderColor = AppColors.white.withValues(alpha: 0.78);
    Color textColor = AppColors.white;
    Color badgeBg = AppColors.white;
    Color badgeText = AppColors.primary;

    if (isRightHighlight) {
      fillColor = AppColors.quizCorrect;
      borderColor = AppColors.white;
      textColor = AppColors.white;
      badgeBg = AppColors.white;
      badgeText = const Color(0xFF157A43);
    } else if (isWrongSelection) {
      fillColor = AppColors.quizWrong;
      borderColor = AppColors.white;
      textColor = AppColors.white;
      badgeBg = AppColors.white;
      badgeText = const Color(0xFFB52238);
    } else if (isDimmed) {
      fillColor = AppColors.white.withValues(alpha: 0.06);
      borderColor = AppColors.white.withValues(alpha: 0.30);
      textColor = AppColors.white.withValues(alpha: 0.65);
      badgeBg = AppColors.white.withValues(alpha: 0.75);
      badgeText = AppColors.primary;
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        double dx = 0;
        double scale = 1.0;

        if (isWrongSelection && _controller.value > 0) {
          final t = _controller.value;
          dx = math.sin(t * math.pi * 6) * (1 - t) * 12;
        } else if (isRightSelection && _controller.value > 0) {
          final t = _controller.value;
          scale = 1.0 + math.sin(t * math.pi) * 0.045;
        }

        return Transform.translate(
          offset: Offset(dx, 0),
          child: Transform.scale(
            scale: scale,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                child!,
                if (isRightSelection &&
                    _controller.value > 0 &&
                    _controller.value < 1)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _SparkleBurstPainter(
                          progress: _controller.value,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
      child: Material(
        color: fillColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: borderColor, width: 1.7),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.answered ? null : widget.onTap,
          splashColor: AppColors.quizYellow.withValues(alpha: 0.35),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    String.fromCharCode(65 + widget.index),
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                      color: badgeText,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    widget.label,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (isRightHighlight)
                  const Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.white,
                    size: 22,
                  ),
                if (isWrongSelection)
                  const Icon(
                    Icons.cancel_rounded,
                    color: AppColors.white,
                    size: 22,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-screen non-blocking celebration sparkle burst (correct) or
/// coral edge pulse (wrong) layered over the quiz canvas.
class QuizFeedbackBurstOverlay extends StatefulWidget {
  const QuizFeedbackBurstOverlay({
    super.key,
    required this.effectTick,
    required this.isCorrect,
  });

  final int effectTick;
  final bool isCorrect;

  @override
  State<QuizFeedbackBurstOverlay> createState() =>
      _QuizFeedbackBurstOverlayState();
}

class _QuizFeedbackBurstOverlayState extends State<QuizFeedbackBurstOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
  }

  @override
  void didUpdateWidget(covariant QuizFeedbackBurstOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.effectTick != oldWidget.effectTick && widget.effectTick > 0) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          if (_controller.value == 0 || _controller.value == 1) {
            return const SizedBox.shrink();
          }

          if (widget.isCorrect) {
            return CustomPaint(
              painter: _CelebrationConfettiPainter(
                progress: _controller.value,
              ),
              size: Size.infinite,
            );
          }

          final flashOpacity = math.sin(_controller.value * math.pi) * 0.24;
          return DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(
                color: AppColors.quizWrong.withValues(alpha: flashOpacity * 2.2),
                width: 6,
              ),
              color: AppColors.quizWrong.withValues(alpha: flashOpacity * 0.45),
            ),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _SparkleBurstPainter extends CustomPainter {
  _SparkleBurstPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final opacity = (1.0 - progress).clamp(0.0, 1.0);
    final colors = [
      AppColors.quizYellow,
      AppColors.quizLime,
      AppColors.white,
    ];
    final center = Offset(size.width * 0.5, size.height * 0.5);

    for (var i = 0; i < 10; i++) {
      final angle = (i / 10) * math.pi * 2;
      final dist = 24 + progress * 48;
      final x = center.dx + math.cos(angle) * dist * 1.4;
      final y = center.dy + math.sin(angle) * dist * 0.7;
      final radius = (1 - progress) * 4.5 + 1.5;

      final paint = Paint()
        ..color = colors[i % colors.length].withValues(alpha: opacity);
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SparkleBurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _CelebrationConfettiPainter extends CustomPainter {
  _CelebrationConfettiPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final opacity = (1.0 - progress).clamp(0.0, 1.0);
    final colors = [
      AppColors.quizYellow,
      AppColors.quizLime,
      AppColors.quizCorrect,
      AppColors.peach,
      AppColors.white,
    ];
    final origin = Offset(size.width * 0.5, size.height * 0.28);

    for (var i = 0; i < 18; i++) {
      final angle = (i / 18) * math.pi * 2 - math.pi / 2;
      final speed = 70 + (i % 4) * 35;
      final x = origin.dx + math.cos(angle) * speed * progress;
      final y = origin.dy +
          math.sin(angle) * speed * progress +
          45 * progress * progress;

      final paint = Paint()
        ..color = colors[i % colors.length].withValues(alpha: opacity);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(progress * 4 + i);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 8, height: 5),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _CelebrationConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Helper wrapper that horizontally shakes its child whenever [shakeTick] changes.
class QuizShakeContainer extends StatefulWidget {
  const QuizShakeContainer({
    super.key,
    required this.shakeTick,
    required this.child,
  });

  final int shakeTick;
  final Widget child;

  @override
  State<QuizShakeContainer> createState() => _QuizShakeContainerState();
}

class _QuizShakeContainerState extends State<QuizShakeContainer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void didUpdateWidget(covariant QuizShakeContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shakeTick != oldWidget.shakeTick && widget.shakeTick > 0) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        final dx = t == 0 ? 0.0 : math.sin(t * math.pi * 5) * (1 - t) * 10;
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: widget.child,
    );
  }
}
