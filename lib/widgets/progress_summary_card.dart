import 'package:flutter/material.dart';

import '../services/progress_service.dart';
import '../theme/app_colors.dart';
import 'common/math_graphics.dart';

class ProgressSummaryCard extends StatefulWidget {
  const ProgressSummaryCard({
    super.key,
    this.refreshTick = 0,
  });

  final int refreshTick;

  @override
  State<ProgressSummaryCard> createState() => _ProgressSummaryCardState();
}

class _ProgressSummaryCardState extends State<ProgressSummaryCard> {
  late Future<Map<String, dynamic>> _summaryFuture;

  @override
  void initState() {
    super.initState();
    _summaryFuture = _loadSummary();
  }

  @override
  void didUpdateWidget(covariant ProgressSummaryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTick != widget.refreshTick) {
      _summaryFuture = _loadSummary();
    }
  }

  Future<Map<String, dynamic>> _loadSummary() async {
    try {
      final completed = await ProgressService.getCompletedExerciseCount();
      final average = await ProgressService.getAverageAccuracy();

      return {
        'completed': completed,
        'accuracy': average * 100,
      };
    } catch (_) {
      return {
        'completed': 0,
        'accuracy': 0.0,
      };
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _summaryFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: AppColors.primary,
                ),
              ),
            ),
          );
        }

        final data = snapshot.data ??
            {
              'completed': 0,
              'accuracy': 0.0,
            };

        final completed = data['completed'] as int;
        final accuracy = data['accuracy'] as double;
        final accuracyText = '${accuracy.toStringAsFixed(0)}%';

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.white.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Study Meter',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.dark,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  MathPillBadge(
                    label: '$completed exercises',
                    icon: Icons.assignment_turned_in_rounded,
                    backgroundColor: AppColors.softTintLavender,
                    foregroundColor: AppColors.primary,
                    fontSize: 11,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Accuracy',
                    style: TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    accuracyText,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              MathProgressBar(
                value: accuracy / 100,
                height: 10,
                fillColor: AppColors.chartElectricPurple,
                trackColor: AppColors.softTintLavender,
              ),
            ],
          ),
        );
      },
    );
  }
}
