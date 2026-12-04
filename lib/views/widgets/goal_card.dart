import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

class GoalCard extends StatelessWidget {
  const GoalCard({
    required this.title,
    required this.label,
    required this.caption,
    required this.taskCount,
    required this.completedCount,
    required this.onTap,
    this.description,
    super.key,
  });
  final String title;
  final String label;
  final String caption;
  final String? description;
  final int taskCount;
  final int completedCount;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: AppColors.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.muted,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.muted,
                  size: 20,
                ),
              ],
            ),
            if (description != null && description!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                description!,
                style: const TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    caption,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                Text(
                  '$completedCount/$taskCount tasks',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            if (taskCount > 0) ...[
              const SizedBox(height: 10),
              Semantics(
                label: '$completedCount of $taskCount tasks completed',
                child: LinearProgressIndicator(
                  value: completedCount / taskCount,
                  minHeight: 3,
                  borderRadius: BorderRadius.circular(3),
                  backgroundColor: AppColors.line,
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class GoalGrid extends StatelessWidget {
  const GoalGrid({required this.children, super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth >= 660
          ? (constraints.maxWidth - 16) / 2
          : constraints.maxWidth;
      return Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}
