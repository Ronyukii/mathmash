import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Decorative mathematics overlay drawing subtle coordinate axes,
/// a parabola/sine curve, and floating algebra symbols (π, x, y, ∑, f(x), √).
class MathPatternOverlay extends StatelessWidget {
  const MathPatternOverlay({
    super.key,
    this.color = AppColors.white,
    this.opacity = 0.14,
    this.showGraph = true,
  });

  final Color color;
  final double opacity;
  final bool showGraph;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _MathPatternPainter(
          color: color,
          opacity: opacity,
          showGraph: showGraph,
        ),
        size: Size.infinite,
      ),
    );
  }
}

class _MathPatternPainter extends CustomPainter {
  const _MathPatternPainter({
    required this.color,
    required this.opacity,
    required this.showGraph,
  });

  final Color color;
  final double opacity;
  final bool showGraph;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final gridPaint = Paint()
      ..color = color.withValues(alpha: opacity * 0.45)
      ..strokeWidth = 0.8;

    // Subtle graph paper grid in top-right quadrant
    const step = 22.0;
    final gridStartX = size.width * 0.48;
    for (double x = gridStartX; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(gridStartX, y), Offset(size.width, y), gridPaint);
    }

    if (showGraph) {
      // Mini coordinate axes + smooth wave/parabola curve on right side
      final axisPaint = Paint()
        ..color = color.withValues(alpha: opacity * 0.9)
        ..strokeWidth = 1.2;
      final curvePaint = Paint()
        ..color = color.withValues(alpha: opacity * 1.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round;

      final axisY = size.height * 0.72;
      final axisX = size.width * 0.74;
      canvas.drawLine(
        Offset(size.width * 0.54, axisY),
        Offset(size.width * 0.96, axisY),
        axisPaint,
      );
      canvas.drawLine(
        Offset(axisX, size.height * 0.16),
        Offset(axisX, size.height * 0.90),
        axisPaint,
      );

      final path = Path();
      const samples = 24;
      for (var i = 0; i <= samples; i++) {
        final t = i / samples;
        final x = size.width * (0.56 + t * 0.38);
        final norm = (t - 0.5) * 2;
        final y = axisY - (0.35 - norm * norm * 0.5 + math.sin(t * math.pi * 2) * 0.12) * size.height * 0.42;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, curvePaint);
    }

    // Floating mathematical typography (π, x, y, ∑, √, f(x), =)
    final symbols = [
      ('π', Offset(size.width * 0.84, size.height * 0.10), 22.0, -0.15),
      ('x', Offset(size.width * 0.91, size.height * 0.58), 16.0, 0.08),
      ('y', Offset(size.width * 0.76, size.height * 0.14), 15.0, -0.05),
      ('∑', Offset(size.width * 0.06, size.height * 0.68), 22.0, 0.12),
      ('f(x)', Offset(size.width * 0.58, size.height * 0.12), 13.0, -0.08),
      ('√', Offset(size.width * 0.18, size.height * 0.12), 17.0, 0.1),
      ('±', Offset(size.width * 0.44, size.height * 0.76), 17.0, -0.12),
    ];

    for (final (text, pos, fontSize, angle) in symbols) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: color.withValues(alpha: opacity * 1.15),
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            fontStyle: text == 'x' || text == 'y' || text == 'f(x)'
                ? FontStyle.italic
                : FontStyle.normal,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(angle);
      painter.paint(canvas, Offset.zero);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _MathPatternPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.opacity != opacity ||
      oldDelegate.showGraph != showGraph;
}

/// Clean purple header card (Picture 2 style) layered with math symbols & graph.
class MathPurpleBanner extends StatelessWidget {
  const MathPurpleBanner({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = 24,
    this.showGraph = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final bool showGraph;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);

    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: AppColors.lavenderHeaderBottom.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.lavenderHeaderTop,
                      AppColors.lavenderHeaderMid,
                      AppColors.lavenderHeaderBottom,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: MathPatternOverlay(
                color: AppColors.white,
                opacity: 0.14,
                showGraph: showGraph,
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

/// Clean white elevated card (Picture 2 & Picture 5 style) with soft lavender shadow.
class MathLightCard extends StatelessWidget {
  const MathLightCard({
    super.key,
    required this.child,
    this.color = AppColors.white,
    this.borderColor = AppColors.cardBorder,
    this.borderRadius = 22,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  final Widget child;
  final Color color;
  final Color borderColor;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);

    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: AppColors.purple.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: color,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: borderColor, width: 1.1),
        ),
        clipBehavior: Clip.antiAlias,
        child: onTap != null
            ? InkWell(
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              )
            : Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Clean pill badge used across the light-purple theme.
class MathPillBadge extends StatelessWidget {
  const MathPillBadge({
    super.key,
    required this.label,
    this.icon,
    this.backgroundColor = AppColors.softTintLavender,
    this.foregroundColor = AppColors.primary,
    this.fontSize = 11.5,
  });

  final String label;
  final IconData? icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: fontSize + 2.5, color: foregroundColor),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: foregroundColor,
                fontSize: fontSize,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Clean rounded progress bar that never renders a stray sliver at 0%.
class MathProgressBar extends StatelessWidget {
  const MathProgressBar({
    super.key,
    required this.value,
    this.height = 10,
    this.fillColor = AppColors.quizLime,
    this.trackColor = AppColors.softTintLavender,
  });

  final double value;
  final double height;
  final Color fillColor;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(height),
      ),
      clipBehavior: Clip.antiAlias,
      child: clamped <= 0
          ? const SizedBox.expand()
          : FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: clamped,
              child: Container(
                decoration: BoxDecoration(
                  color: fillColor,
                  borderRadius: BorderRadius.circular(height),
                ),
              ),
            ),
    );
  }
}

/// Crisp math symbol badge (π, x, y, f(x), ∑) for playful algebra identity.
class MathSymbolBadge extends StatelessWidget {
  const MathSymbolBadge({
    super.key,
    required this.symbol,
    this.backgroundColor = AppColors.softTintLavender,
    this.textColor = AppColors.primary,
    this.size = 42,
    this.fontSize = 18,
    this.italic = false,
  });

  final String symbol;
  final Color backgroundColor;
  final Color textColor;
  final double size;
  final double fontSize;
  final bool italic;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Text(
        symbol,
        style: TextStyle(
          color: textColor,
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          fontStyle: italic ? FontStyle.italic : FontStyle.normal,
        ),
      ),
    );
  }
}

/// Section header for the light-purple theme.
class MathSectionHeader extends StatelessWidget {
  const MathSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.badgeText,
    this.badgeBackground = AppColors.softTintLavender,
    this.badgeForeground = AppColors.primary,
  });

  final String title;
  final String? subtitle;
  final String? badgeText;
  final Color badgeBackground;
  final Color badgeForeground;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17.5,
                  fontWeight: FontWeight.w900,
                  color: AppColors.dark,
                ),
              ),
            ),
            if (badgeText != null) ...[
              const SizedBox(width: 8),
              MathPillBadge(
                label: badgeText!,
                backgroundColor: badgeBackground,
                foregroundColor: badgeForeground,
              ),
            ],
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 3),
          Text(
            subtitle!,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.mutedText,
            ),
          ),
        ],
      ],
    );
  }
}
