import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/task_model.dart';
import '../data/database_helper.dart';

class TaskProvider with ChangeNotifier {
  List<Task> _tasks = [];
  bool _isLoading = false;
  
  // Search and filter state
  String _searchQuery = '';
  String _filterStatus = 'All'; // 'All', 'To-Do', 'In Progress', 'Done'

  List<Task> get tasks {
    List<Task> filtered = _tasks;
    if (_filterStatus != 'All') {
      filtered = filtered.where((t) => t.status == _filterStatus).toList();
    }
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((t) => t.title.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
    }
    return filtered;
  }

  List<Task> get allRawTasks => _tasks; // Used for blockedBy dropdown

  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  String get filterStatus => _filterStatus;

  Future<void> fetchTasks() async {
    _isLoading = true;
    notifyListeners();
    _tasks = await DatabaseHelper.instance.getAllTasks();
    _isLoading = false;
    notifyListeners();
  }

  // Set Search Query with external debounce handling, or we handle debounce here.
  Timer? _debounceTimer;
  void setSearchQuery(String query) {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _searchQuery = query;
      notifyListeners();
    });
  }

  void setFilterStatus(String status) {
    _filterStatus = status;
    notifyListeners();
  }

  Future<void> addTask(Task task) async {
    // Artificial 2-second delay
    await Future.delayed(const Duration(seconds: 2));
    await DatabaseHelper.instance.insertTask(task);
    await fetchTasks();
  }

  Future<void> updateTask(Task task) async {
    // Artificial 2-second delay
    await Future.delayed(const Duration(seconds: 2));
    await DatabaseHelper.instance.updateTask(task);
    await fetchTasks();
  }

  Future<void> deleteTask(String id) async {
    await DatabaseHelper.instance.deleteTask(id);
    await fetchTasks();
  }
  
  // Handling drafts for new tasks
  Future<void> saveDraft(Map<String, dynamic> draftData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('task_draft', json.encode(draftData));
  }

  Future<Map<String, dynamic>?> loadDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final draftString = prefs.getString('task_draft');
    if (draftString != null) {
      return json.decode(draftString) as Map<String, dynamic>;
    }
    return null;
  }
  
  Future<void> clearDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('task_draft');
  }
}
