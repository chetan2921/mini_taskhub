import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/supabase_service.dart';
import 'task_model.dart';

/// Manages task state – fetching, adding, deleting, and toggling tasks.
class TaskProvider extends ChangeNotifier {
  List<Task> _tasks = [];
  bool _isLoading = false;
  String? _errorMessage;

  // ── Getters ────────────────────────────────────
  List<Task> get tasks => List.unmodifiable(_tasks);
  List<Task> get pendingTasks => _tasks.where((t) => !t.isCompleted).toList();
  List<Task> get completedTasks => _tasks.where((t) => t.isCompleted).toList();
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get totalTasks => _tasks.length;
  int get completedCount => completedTasks.length;
  int get pendingCount => pendingTasks.length;

  /// Fetches all tasks for the current user from Supabase.
  Future<void> fetchTasks() async {
    final userId = SupabaseService.currentUser?.id;
    if (userId == null) return;

    _setLoading(true);
    _clearError();
    try {
      final response = await SupabaseService.client
          .from('tasks')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      _tasks = (response as List)
          .map((json) => Task.fromJson(json as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      debugPrint('Supabase fetchTasks error: ${e.code} – ${e.message}');
      _setError(_dbErrorMessage(e));
    } catch (e) {
      debugPrint('fetchTasks error: $e');
      _setError('Failed to load tasks. Pull to refresh.');
    }
    _setLoading(false);
  }

  /// Adds a new task with the given [title].
  ///
  /// If [date] is provided, the task's `created_at` is set to that date;
  /// otherwise Supabase uses the current timestamp.
  Future<bool> addTask(String title, {DateTime? date}) async {
    final userId = SupabaseService.currentUser?.id;
    if (userId == null) {
      _setError('You must be logged in to add tasks.');
      return false;
    }

    _setLoading(true);
    _clearError();
    try {
      final insertData = <String, dynamic>{
        'user_id': userId,
        'title': title.trim(),
        'is_completed': false,
      };
      if (date != null) {
        insertData['created_at'] = date.toIso8601String();
      }

      final response = await SupabaseService.client
          .from('tasks')
          .insert(insertData)
          .select()
          .single();

      final created = Task.fromJson(response);
      _tasks.insert(0, created);
      _setLoading(false);
      notifyListeners();
      return true;
    } on PostgrestException catch (e) {
      debugPrint(
        'Supabase addTask error: ${e.code} – ${e.message} – ${e.details}',
      );
      _setError(_dbErrorMessage(e));
      _setLoading(false);
      return false;
    } catch (e) {
      debugPrint('addTask error: $e');
      _setError('Failed to add task: $e');
      _setLoading(false);
      return false;
    }
  }

  /// Deletes a task by [taskId].
  Future<bool> deleteTask(String taskId) async {
    _clearError();
    try {
      await SupabaseService.client.from('tasks').delete().eq('id', taskId);

      _tasks.removeWhere((t) => t.id == taskId);
      notifyListeners();
      return true;
    } on PostgrestException catch (e) {
      debugPrint('Supabase deleteTask error: ${e.code} – ${e.message}');
      _setError(_dbErrorMessage(e));
      notifyListeners();
      return false;
    } catch (e) {
      debugPrint('deleteTask error: $e');
      _setError('Failed to delete task.');
      notifyListeners();
      return false;
    }
  }

  /// Toggles the completion status of a task.
  Future<bool> toggleTask(String taskId) async {
    final index = _tasks.indexWhere((t) => t.id == taskId);
    if (index == -1) return false;

    final task = _tasks[index];
    final updated = task.copyWith(isCompleted: !task.isCompleted);

    // Optimistic update
    _tasks[index] = updated;
    notifyListeners();

    try {
      await SupabaseService.client
          .from('tasks')
          .update({'is_completed': updated.isCompleted})
          .eq('id', taskId);
      return true;
    } on PostgrestException catch (e) {
      debugPrint('Supabase toggleTask error: ${e.code} – ${e.message}');
      // Revert on failure
      _tasks[index] = task;
      _setError(_dbErrorMessage(e));
      notifyListeners();
      return false;
    } catch (e) {
      // Revert on failure
      _tasks[index] = task;
      _setError('Failed to update task.');
      notifyListeners();
      return false;
    }
  }

  /// Updates the title of a task by [taskId].
  Future<bool> updateTaskTitle(String taskId, String newTitle) async {
    final index = _tasks.indexWhere((t) => t.id == taskId);
    if (index == -1) return false;

    final task = _tasks[index];
    final updated = task.copyWith(title: newTitle.trim());

    // Optimistic update
    _tasks[index] = updated;
    notifyListeners();

    try {
      await SupabaseService.client
          .from('tasks')
          .update({'title': updated.title})
          .eq('id', taskId);
      return true;
    } on PostgrestException catch (e) {
      debugPrint('Supabase updateTaskTitle error: ${e.code} – ${e.message}');
      // Revert on failure
      _tasks[index] = task;
      _setError(_dbErrorMessage(e));
      notifyListeners();
      return false;
    } catch (e) {
      // Revert on failure
      _tasks[index] = task;
      _setError('Failed to update task title.');
      notifyListeners();
      return false;
    }
  }

  /// Clears all local state (useful on logout).
  void clearTasks() {
    _tasks = [];
    _errorMessage = null;
    notifyListeners();
  }

  // ── Private helpers ────────────────────────────
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String message) {
    _errorMessage = message;
  }

  void _clearError() {
    _errorMessage = null;
  }

  /// Converts Supabase DB errors into user-friendly messages.
  String _dbErrorMessage(PostgrestException e) {
    if (e.code == '42P01' || e.message.contains('relation')) {
      return 'Database table "tasks" not found. '
          'Please run the SQL setup from the README.';
    }
    // RLS violation
    if (e.code == '42501') {
      return 'Permission denied. Check your Supabase RLS policies.';
    }
    // Column not found
    if (e.code == '42703') {
      return 'Database column mismatch. Check your table schema.';
    }
    return e.message;
  }
}
