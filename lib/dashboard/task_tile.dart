import 'package:flutter/material.dart';

import '../app/theme.dart';
import 'task_model.dart';

/// Task tile matching the "Ongoing Projects" card from the Figma screenshot.
///
/// Shows:  bold title  ·  "Team members"  ·  avatar row  ·  "Due on" date
///         circular progress ring with percentage on the right.
class TaskTile extends StatefulWidget {
  final Task task;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  const TaskTile({
    super.key,
    required this.task,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  State<TaskTile> createState() => _TaskTileState();
}

class _TaskTileState extends State<TaskTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _progressCtrl;
  late Animation<double> _progressAnim;

  @override
  void initState() {
    super.initState();
    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _progressAnim =
        Tween<double>(
          begin: 0,
          end: widget.task.isCompleted ? 1.0 : 0.0,
        ).animate(
          CurvedAnimation(parent: _progressCtrl, curve: Curves.easeOutCubic),
        );
    _progressCtrl.forward();
  }

  @override
  void didUpdateWidget(TaskTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.task.isCompleted != widget.task.isCompleted) {
      _progressAnim =
          Tween<double>(
            begin: _progressAnim.value,
            end: widget.task.isCompleted ? 1.0 : 0.0,
          ).animate(
            CurvedAnimation(parent: _progressCtrl, curve: Curves.easeOutCubic),
          );
      _progressCtrl
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _progressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(widget.task.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.15),
          borderRadius: BorderRadius.zero,
        ),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: AppColors.error,
          size: 26,
        ),
      ),
      confirmDismiss: (_) async {
        widget.onDelete();
        return false;
      },
      child: GestureDetector(
        onTap: widget.onToggle,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.zero,
          ),
          child: Row(
            children: [
              // ── Left content ──────────────────
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Task title – bold, Figma style
                    Text(
                      widget.task.title,
                      style: TextStyle(
                        color: widget.task.isCompleted
                            ? AppColors.textSecondary
                            : AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        decoration: widget.task.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                        decorationColor: AppColors.textSecondary,
                        height: 1.25,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 5),

                    // "Team members" label
                    const Text(
                      'Team members',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 5),

                    // Avatar row (mock – circles)
                    Row(
                      children: List.generate(
                        3,
                        (i) => Container(
                          width: 24,
                          height: 24,
                          margin: EdgeInsets.only(left: i == 0 ? 0 : 0),
                          transform: Matrix4.translationValues(i * -6.0, 0, 0),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: [
                              const Color(0xFFFFC107),
                              const Color(0xFF42A5F5),
                              const Color(0xFFEF5350),
                            ][i],
                            border: Border.all(color: AppColors.card, width: 2),
                          ),
                          child: Center(
                            child: Text(
                              ['A', 'B', 'C'][i],
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Due date – yellow like Figma
                    Text(
                      'Due on : ${_formatDate(widget.task.createdAt)}',
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 12),

              // ── Circular progress ring ─────────
              AnimatedBuilder(
                animation: _progressAnim,
                builder: (ctx, child) {
                  final pct = (_progressAnim.value * 100).round();
                  return SizedBox(
                    width: 52,
                    height: 52,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 52,
                          height: 52,
                          child: CircularProgressIndicator(
                            value: _progressAnim.value,
                            strokeWidth: 3.5,
                            backgroundColor: AppColors.accent.withValues(
                              alpha: 0.15,
                            ),
                            color: AppColors.accent,
                            strokeCap: StrokeCap.round,
                          ),
                        ),
                        Text(
                          '$pct%',
                          style: const TextStyle(
                            color: AppColors.accent,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime d) {
    const m = [
      'Jan',
      'Feb',
      'March',
      'April',
      'May',
      'June',
      'July',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${d.day} ${m[d.month - 1]}';
  }
}
