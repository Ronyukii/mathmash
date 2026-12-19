import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import 'math_graphics.dart';

class DashboardTopicBarItem {
  const DashboardTopicBarItem({
    required this.label,
    required this.progress,
    required this.trailingLabel,
    required this.color,
  });

  final String label;
  final double progress;
  final String trailingLabel;
  final Color color;
}

/// Picture-5 inspired semi-circular gauge card with dotted tick scale
/// and horizontal color-coded topic progress bars.
class DashboardArcGaugeCard extends StatelessWidget {
  const DashboardArcGaugeCard({
    super.key,
    required this.title,
    required this.formLabel,
    required this.accuracyPercent,
    required this.activeTopics,
    required this.totalTopics,
    required this.topicBars,
  });

  final String title;
  final String formLabel;
  final int accuracyPercent;
  final int activeTopics;
  final int totalTopics;
  final List<DashboardTopicBarItem> topicBars;

  @override
  Widget build(BuildContext context) {
    final topicPercent =
        totalTopics > 0 ? ((activeTopics / totalTopics) * 100).round() : 0;
    final gaugeValue = accuracyPercent > 0
        ? (accuracyPercent / 100).clamp(0.0, 1.0)
        : (topicPercent / 100).clamp(0.0, 1.0);

    return MathLightCard(
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: AppColors.dark,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.softTintLavender,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.secondary.withValues(alpha: 0.45),
                  ),
                ),
                child: Text(
                  formLabel,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 146,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _SemiCircleGaugePainter(progress: gaugeValue),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ArcCenterMetric(
                        value: '$accuracyPercent%',
                        label: 'Accuracy',
                        dotColor: AppColors.chartOrange,
                      ),
                      const SizedBox(width: 24),
                      _ArcCenterMetric(
                        value: '$activeTopics/$totalTopics',
                        label: 'Topics',
                        dotColor: AppColors.chartElectricPurple,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < topicBars.length; i++) ...[
            _HorizontalTopicBar(item: topicBars[i]),
            if (i < topicBars.length - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _ArcCenterMetric extends StatelessWidget {
  const _ArcCenterMetric({
    required this.value,
    required this.label,
    required this.dotColor,
  });

  final String value;
  final String label;
  final Color dotColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: AppColors.dark,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.mutedText,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SemiCircleGaugePainter extends CustomPainter {
  const _SemiCircleGaugePainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 10);
    final radius = math.min(size.width * 0.40, size.height - 26);
    if (radius <= 12) return;

    // Outer dotted tick arc
    final outerRadius = radius + 14;
    final tickPaint = Paint()
      ..color = AppColors.mutedText.withValues(alpha: 0.35)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    const tickCount = 36;
    for (var i = 0; i <= tickCount; i++) {
      final angle = math.pi + (i / tickCount) * math.pi;
      final isMajor = i % 9 == 0;
      final inner = outerRadius - (isMajor ? 3 : 1);
      final outer = outerRadius + (isMajor ? 2 : 0.5);
      canvas.drawLine(
        Offset(
          center.dx + math.cos(angle) * inner,
          center.dy + math.sin(angle) * inner,
        ),
        Offset(
          center.dx + math.cos(angle) * outer,
          center.dy + math.sin(angle) * outer,
        ),
        tickPaint,
      );
    }

    // Track arc
    final rect = Rect.fromCircle(center: center, radius: radius);
    final trackPaint = Paint()
      ..color = AppColors.softTintLavender
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, math.pi, math.pi, false, trackPaint);

    // Subtle inner guide arc
    final innerGuidePaint = Paint()
      ..color = AppColors.softTintLavender
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - 14),
      math.pi,
      math.pi,
      false,
      innerGuidePaint,
    );

    // Filled gradient progress arc
    final sweep = math.pi * progress.clamp(0.0, 1.0);
    if (sweep > 0.02) {
      final fillPaint = Paint()
        ..shader = const LinearGradient(
          colors: [AppColors.chartElectricPurple, AppColors.chartSoftLilac],
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, math.pi, sweep, false, fillPaint);
    }

    // Decorative left-side purple dots matching Picture 5
    final dotPaint = Paint()..color = AppColors.chartElectricPurple;
    for (var i = 0; i < 3; i++) {
      final dotAngle = math.pi + 0.08 + i * 0.11;
      final dotPos = Offset(
        center.dx + math.cos(dotAngle) * (radius - 14),
        center.dy + math.sin(dotAngle) * (radius - 14),
      );
      canvas.drawCircle(dotPos, 2.5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SemiCircleGaugePainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _HorizontalTopicBar extends StatelessWidget {
  const _HorizontalTopicBar({required this.item});

  final DashboardTopicBarItem item;

  @override
  Widget build(BuildContext context) {
    final fillFraction = item.progress.clamp(0.18, 1.0);

    return Container(
      height: 28,
      decoration: BoxDecoration(
        color: AppColors.softTintLavender.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final barWidth =
                    math.max(92.0, constraints.maxWidth * fillFraction);
                return Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: barWidth.clamp(0.0, constraints.maxWidth),
                    height: 28,
                    padding: const EdgeInsets.symmetric(horizontal: 11),
                    alignment: Alignment.centerLeft,
                    decoration: BoxDecoration(
                      color: item.color,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              item.trailingLabel,
              style: const TextStyle(
                color: AppColors.dark,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Picture-5 inspired lavender-to-peach gradient highlight card with mini bar chart.
class DashboardGradientHighlightCard extends StatelessWidget {
  const DashboardGradientHighlightCard({
    super.key,
    required this.headlineValue,
    required this.title,
    required this.subtitle,
    required this.barValues,
  });

  final String headlineValue;
  final String title;
  final String subtitle;
  final List<double> barValues;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [
            Color(0xFFC2AEFF),
            Color(0xFFF3C6DE),
            Color(0xFFFCD3B4),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.secondary.withValues(alpha: 0.16),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            const Positioned.fill(
              child: MathPatternOverlay(
                color: AppColors.primary,
                opacity: 0.08,
                showGraph: false,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          headlineValue,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                            color: AppColors.dark,
                            letterSpacing: -0.6,
                          ),
                        ),
                      ),
                      Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.white.withValues(alpha: 0.65),
                          shape: BoxShape.circle,
                        ),
                        child: const Text(
                          'π',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.dark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.dark.withValues(alpha: 0.65),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      _MiniColumnChart(values: barValues),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniColumnChart extends StatelessWidget {
  const _MiniColumnChart({required this.values});

  final List<double> values;

  @override
  Widget build(BuildContext context) {
    final safeValues = values.isEmpty ? [0.25, 0.55, 0.9, 0.45] : values;
    final colors = [
      AppColors.chartSoftLilac,
      const Color(0xFF8C77F7),
      AppColors.chartElectricPurple,
      AppColors.chartSoftLilac,
    ];

    return SizedBox(
      height: 52,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < safeValues.length; i++) ...[
            Container(
              width: 14,
              height: (12 + safeValues[i].clamp(0.0, 1.0) * 38),
              decoration: BoxDecoration(
                color: colors[i % colors.length],
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            if (i < safeValues.length - 1) const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }
}

/// Picture-5 inspired segmented donut ring card ("Skill Breakdown").
class DashboardMasteryDonutCard extends StatelessWidget {
  const DashboardMasteryDonutCard({
    super.key,
    required this.title,
    required this.centerValue,
    required this.centerLabel,
    required this.exercisesCount,
    required this.challengesCount,
    required this.bestStreak,
    required this.dailyGoal,
  });

  final String title;
  final String centerValue;
  final String centerLabel;
  final int exercisesCount;
  final int challengesCount;
  final int bestStreak;
  final int dailyGoal;

  @override
  Widget build(BuildContext context) {
    return MathLightCard(
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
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
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: AppColors.dark,
                  ),
                ),
              ),
              const MathPillBadge(
                label: 'f(x)',
                backgroundColor: AppColors.softTintLavender,
                foregroundColor: AppColors.primary,
                fontSize: 11,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              SizedBox(
                width: 122,
                height: 122,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(122, 122),
                      painter: _SegmentedDonutPainter(
                        weights: [
                          math.max(1, exercisesCount).toDouble(),
                          math.max(1, challengesCount).toDouble(),
                          math.max(1, bestStreak).toDouble(),
                          math.max(1, dailyGoal ~/ 5).toDouble(),
                        ],
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          centerValue,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: AppColors.dark,
                          ),
                        ),
                        Text(
                          centerLabel,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _DonutLegendRow(
                      color: AppColors.chartOrange,
                      label: 'Exercises',
                      value: '$exercisesCount',
                    ),
                    const SizedBox(height: 8),
                    _DonutLegendRow(
                      color: AppColors.chartOrchid,
                      label: 'Challenges',
                      value: '$challengesCount',
                    ),
                    const SizedBox(height: 8),
                    _DonutLegendRow(
                      color: AppColors.chartGreen,
                      label: 'Best streak',
                      value: '$bestStreak',
                    ),
                    const SizedBox(height: 8),
                    _DonutLegendRow(
                      color: AppColors.chartTeal,
                      label: 'Daily goal',
                      value: '$dailyGoal Qs',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutLegendRow extends StatelessWidget {
  const _DonutLegendRow({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.mutedText,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w900,
            color: AppColors.dark,
          ),
        ),
      ],
    );
  }
}

class _SegmentedDonutPainter extends CustomPainter {
  const _SegmentedDonutPainter({required this.weights});

  final List<double> weights;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 12;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final colors = [
      AppColors.chartOrange,
      AppColors.chartOrchid,
      AppColors.chartGreen,
      AppColors.chartTeal,
    ];
    final total = weights.fold<double>(0, (sum, w) => sum + w);
    if (total <= 0) return;

    double startAngle = -math.pi / 2;
    const gap = 0.08;

    for (var i = 0; i < weights.length; i++) {
      final sweep = ((weights[i] / total) * math.pi * 2) - gap;
      if (sweep > 0) {
        final paint = Paint()
          ..color = colors[i % colors.length]
          ..style = PaintingStyle.stroke
          ..strokeWidth = i == 0 ? 15 : 12
          ..strokeCap = StrokeCap.butt;
        canvas.drawArc(rect, startAngle, sweep, false, paint);
      }
      startAngle += (weights[i] / total) * math.pi * 2;
    }
  }

  @override
  bool shouldRepaint(covariant _SegmentedDonutPainter oldDelegate) =>
      oldDelegate.weights != weights;
}
