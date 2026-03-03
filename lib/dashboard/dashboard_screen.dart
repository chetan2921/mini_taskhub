import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/theme.dart';
import '../auth/auth_provider.dart';
import '../profile/profile_screen.dart';
import 'add_task_dialog.dart';
import 'task_model.dart';
import 'task_provider.dart';

/// Dashboard with horizontal calendar, filter tabs, and smooth task list.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  /// 0 = All Tasks, 1 = Completed, 2 = Pending
  int _selectedFilter = 0;

  /// Currently selected date on the calendar strip.
  late DateTime _selectedDate;

  /// First date shown in the calendar (today).
  late DateTime _today;

  /// Days before today to show in the calendar.
  static const _daysBefore = 3;

  /// Total number of days in the calendar strip.
  static const _calendarDays = 37;

  /// Scroll controller for the calendar – auto-centers today.
  late ScrollController _calendarScrollCtrl;

  @override
  void initState() {
    super.initState();
    _today = _stripTime(DateTime.now());
    _selectedDate = _today;

    // Each tile is 52 wide + 8 margin = 60 per tile.
    // Scroll so that index _daysBefore (today) is centered.
    const tileWidth = 60.0;
    final screenWidth =
        WidgetsBinding
            .instance
            .platformDispatcher
            .views
            .first
            .physicalSize
            .width /
        WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio;
    final initialOffset =
        (_daysBefore * tileWidth) - (screenWidth / 2) + (tileWidth / 2);
    _calendarScrollCtrl = ScrollController(
      initialScrollOffset: initialOffset > 0 ? initialOffset : 0,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TaskProvider>().fetchTasks();
    });
  }

  DateTime _stripTime(DateTime d) => DateTime(d.year, d.month, d.day);

  List<Task> _filteredTasks(TaskProvider tasks) {
    // First, filter by selected date.
    final dateTasks = tasks.tasks.where((t) {
      final taskDate = _stripTime(t.createdAt);
      return taskDate == _selectedDate;
    }).toList();

    // Then apply the tab filter.
    switch (_selectedFilter) {
      case 1:
        return dateTasks.where((t) => t.isCompleted).toList();
      case 2:
        return dateTasks.where((t) => !t.isCompleted).toList();
      default:
        return dateTasks;
    }
  }

  void _showAddTaskSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddTaskSheet(selectedDate: _selectedDate),
    );
  }

  void _showEditDialog(String taskId, String currentTitle) {
    final controller = TextEditingController(text: currentTitle);
    showDialog(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return AlertDialog(
          backgroundColor: theme.colorScheme.surface,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          title: Text(
            'Update Task',
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: TextStyle(color: theme.colorScheme.onSurface, fontSize: 15),
            decoration: const InputDecoration(hintText: 'Task title'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final newTitle = controller.text.trim();
                if (newTitle.isNotEmpty) {
                  context.read<TaskProvider>().updateTaskTitle(
                    taskId,
                    newTitle,
                  );
                }
                Navigator.pop(ctx);
              },
              style: ElevatedButton.styleFrom(minimumSize: const Size(80, 40)),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  /// Smoothly removes a task tile with a combined size + fade animation.
  void _deleteTaskAnimated(TaskProvider tasks, String taskId) {
    tasks.deleteTask(taskId);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final tasks = context.watch<TaskProvider>();
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final email = auth.user?.email ?? '';
    final name = email.split('@').first;
    final displayName = name.isNotEmpty
        ? name[0].toUpperCase() + name.substring(1)
        : 'User';

    final filteredTasks = _filteredTasks(tasks);

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ─────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Welcome Back!',
                          style: TextStyle(
                            color: AppColors.accent,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          displayName,
                          style: TextStyle(
                            color: cs.onSurface,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ProfileScreen()),
                    ),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          displayName[0].toUpperCase(),
                          style: const TextStyle(
                            color: Colors.black,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Calendar strip with magnification ────
            SizedBox(
              height: 100,
              child: AnimatedBuilder(
                animation: _calendarScrollCtrl,
                builder: (ctx, _) {
                  return ListView.builder(
                    controller: _calendarScrollCtrl,
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _calendarDays,
                    itemBuilder: (ctx, i) {
                      final date = _today.add(Duration(days: i - _daysBefore));
                      final isSelected = date == _selectedDate;
                      final isToday = date == _today;

                      double scale = 0.85;
                      if (_calendarScrollCtrl.hasClients) {
                        const tileW = 60.0;
                        final viewportCenter =
                            _calendarScrollCtrl.offset +
                            _calendarScrollCtrl.position.viewportDimension / 2;
                        final tileCenter = (i * tileW) + (tileW / 2) + 16;
                        final distance = (viewportCenter - tileCenter).abs();
                        scale = (1.2 - (distance / 250).clamp(0.0, 0.35)).clamp(
                          0.85,
                          1.2,
                        );
                      }

                      return _CalendarDayTile(
                        date: date,
                        isSelected: isSelected,
                        isToday: isToday,
                        scale: scale,
                        onTap: () => setState(() => _selectedDate = date),
                      );
                    },
                  );
                },
              ),
            ),

            const SizedBox(height: 24),

            // ── Filter tabs: Tasks / Completed / Pending ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Builder(
                builder: (ctx) {
                  // Date-specific task counts for tabs.
                  final dateTasks = tasks.tasks.where((t) {
                    return _stripTime(t.createdAt) == _selectedDate;
                  }).toList();
                  final dateTotal = dateTasks.length;
                  final dateCompleted = dateTasks
                      .where((t) => t.isCompleted)
                      .length;
                  final datePending = dateTasks
                      .where((t) => !t.isCompleted)
                      .length;

                  return Row(
                    children: [
                      _FilterTab(
                        label: 'Tasks',
                        count: dateTotal,
                        isSelected: _selectedFilter == 0,
                        onTap: () => setState(() => _selectedFilter = 0),
                      ),
                      const SizedBox(width: 10),
                      _FilterTab(
                        label: 'Completed',
                        count: dateCompleted,
                        isSelected: _selectedFilter == 1,
                        onTap: () => setState(() => _selectedFilter = 1),
                      ),
                      const SizedBox(width: 10),
                      _FilterTab(
                        label: 'Pending',
                        count: datePending,
                        isSelected: _selectedFilter == 2,
                        onTap: () => setState(() => _selectedFilter = 2),
                      ),
                    ],
                  );
                },
              ),
            ),

            const SizedBox(height: 24),

            // ── Task list ──────────────────────────
            Expanded(
              child: tasks.isLoading && tasks.tasks.isEmpty
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.accent),
                    )
                  : filteredTasks.isEmpty
                  ? _buildEmptyState(context)
                  : RefreshIndicator(
                      color: AppColors.accent,
                      onRefresh: () => tasks.fetchTasks(),
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        itemCount: filteredTasks.length,
                        itemBuilder: (ctx, i) {
                          final task = filteredTasks[i];
                          return _TaskItem(
                            key: ValueKey(task.id),
                            task: task,
                            onToggle: () => tasks.toggleTask(task.id),
                            onEdit: () => _showEditDialog(task.id, task.title),
                            onDelete: () => _deleteTaskAnimated(tasks, task.id),
                          );
                        },
                      ),
                    ),
            ),

            // ── Add Task button ──────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 12, 28, 24),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _showAddTaskSheet,
                  child: const Text('Add Task'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final labels = ['tasks', 'completed tasks', 'pending tasks'];
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.task_outlined,
            size: 64,
            color: cs.onSurface.withValues(alpha: 0.25),
          ),
          const SizedBox(height: 16),
          Text(
            'No ${labels[_selectedFilter]} yet',
            style: TextStyle(
              color: cs.onSurface.withValues(alpha: 0.5),
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap Add Task to create one',
            style: TextStyle(
              color: cs.onSurface.withValues(alpha: 0.35),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// Task item with smooth delete animation
// ═══════════════════════════════════════════════════════
class _TaskItem extends StatefulWidget {
  final Task task;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TaskItem({
    super.key,
    required this.task,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<_TaskItem> createState() => _TaskItemState();
}

class _TaskItemState extends State<_TaskItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _sizeAnim;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _sizeAnim = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    _fadeAnim = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _animateDelete() async {
    await _controller.forward();
    widget.onDelete();
  }

  String _formatDate(DateTime d) {
    const m = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${d.day} ${m[d.month - 1]}, ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final cardColor = theme.cardTheme.color ?? cs.surface;
    final borderColor = theme.dividerColor;

    return SizeTransition(
      sizeFactor: _sizeAnim,
      axisAlignment: -1.0,
      child: FadeTransition(
        opacity: _fadeAnim,
        child: Dismissible(
          key: ValueKey('dismiss_${widget.task.id}'),
          direction: DismissDirection.endToStart,
          movementDuration: const Duration(milliseconds: 300),
          dismissThresholds: const {DismissDirection.endToStart: 0.4},
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 24),
            margin: const EdgeInsets.only(bottom: 8),
            color: AppColors.error.withValues(alpha: 0.15),
            child: const Icon(Icons.delete_outline, color: AppColors.error),
          ),
          confirmDismiss: (_) async {
            await _animateDelete();
            return false;
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: cardColor,
              border: Border.all(
                color: widget.task.isCompleted
                    ? AppColors.accent.withValues(alpha: 0.3)
                    : borderColor,
                width: 1,
              ),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              leading: GestureDetector(
                onTap: widget.onToggle,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: widget.task.isCompleted
                        ? AppColors.accent
                        : Colors.transparent,
                    border: Border.all(
                      color: widget.task.isCompleted
                          ? AppColors.accent
                          : cs.onSurface.withValues(alpha: 0.4),
                      width: 2,
                    ),
                  ),
                  child: widget.task.isCompleted
                      ? const Icon(Icons.check, size: 18, color: Colors.black)
                      : null,
                ),
              ),
              title: Text(
                widget.task.title,
                style: TextStyle(
                  color: widget.task.isCompleted
                      ? cs.onSurface.withValues(alpha: 0.4)
                      : cs.onSurface,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  decoration: widget.task.isCompleted
                      ? TextDecoration.lineThrough
                      : null,
                  decorationColor: cs.onSurface.withValues(alpha: 0.4),
                ),
              ),
              subtitle: Text(
                _formatDate(widget.task.createdAt),
                style: TextStyle(
                  color: cs.onSurface.withValues(alpha: 0.45),
                  fontSize: 12,
                ),
              ),
              trailing: IconButton(
                icon: const Icon(
                  Icons.edit_outlined,
                  color: AppColors.accent,
                  size: 20,
                ),
                onPressed: widget.onEdit,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// Calendar day tile for the horizontal date strip
// ═══════════════════════════════════════════════════════
class _CalendarDayTile extends StatelessWidget {
  final DateTime date;
  final bool isSelected;
  final bool isToday;
  final double scale;
  final VoidCallback onTap;

  const _CalendarDayTile({
    required this.date,
    required this.isSelected,
    required this.isToday,
    required this.scale,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final cardColor = theme.cardTheme.color ?? cs.surface;
    final borderColor = theme.dividerColor;

    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final dayLabel = days[date.weekday - 1];

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 52,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        alignment: Alignment.center,
        child: Transform.scale(
          scale: scale,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 52,
            height: 76,
            decoration: BoxDecoration(
              color: isSelected ? AppColors.accent : cardColor,
              border: Border.all(
                color: isSelected
                    ? AppColors.accent
                    : isToday
                    ? AppColors.accent.withValues(alpha: 0.5)
                    : borderColor,
                width: isToday && !isSelected ? 1.5 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  dayLabel,
                  style: TextStyle(
                    color: isSelected
                        ? Colors.black
                        : cs.onSurface.withValues(alpha: 0.5),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${date.day}',
                  style: TextStyle(
                    color: isSelected ? Colors.black : cs.onSurface,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (isToday) ...[
                  const SizedBox(height: 3),
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected ? Colors.black : AppColors.accent,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// Filter tab chip
// ═══════════════════════════════════════════════════════
class _FilterTab extends StatelessWidget {
  final String label;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterTab({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final cardColor = theme.cardTheme.color ?? cs.surface;
    final borderColor = theme.dividerColor;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.accent : cardColor,
            border: Border.all(
              color: isSelected ? AppColors.accent : borderColor,
              width: 1,
            ),
          ),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.black : cs.onSurface,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$count',
                style: TextStyle(
                  color: isSelected ? Colors.black : AppColors.accent,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
