import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/task_model.dart';
import '../providers/task_provider.dart';

class TaskFormScreen extends StatefulWidget {
  final Task? task;
  const TaskFormScreen({super.key, this.task});

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  
  late TextEditingController _titleController;
  late TextEditingController _descController;
  DateTime _dueDate = DateTime.now().add(const Duration(days: 1));
  String _status = 'To-Do';
  String? _blockedById;
  
  bool _isSaving = false;
  bool _isDraftLoaded = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task?.title ?? '');
    _descController = TextEditingController(text: widget.task?.description ?? '');
    
    if (widget.task != null) {
      _dueDate = widget.task!.dueDate;
      _status = widget.task!.status;
      _blockedById = widget.task!.blockedById;
      _isDraftLoaded = true; // don't load drafts for editing existing
    } else {
      _loadDraft();
    }
  }

  Future<void> _loadDraft() async {
    final provider = Provider.of<TaskProvider>(context, listen: false);
    final draft = await provider.loadDraft();
    if (draft != null && mounted && widget.task == null) {
      setState(() {
        _titleController.text = draft['title'] ?? '';
        _descController.text = draft['description'] ?? '';
        if (draft['dueDate'] != null) {
          _dueDate = DateTime.parse(draft['dueDate']);
        }
        _status = draft['status'] ?? 'To-Do';
        _blockedById = draft['blockedById'];
      });
    }
    setState(() {
      _isDraftLoaded = true;
    });
  }

  Future<void> _saveDraft() async {
    if (widget.task != null) return; // Only draft new tasks
    final provider = Provider.of<TaskProvider>(context, listen: false);
    await provider.saveDraft({
      'title': _titleController.text,
      'description': _descController.text,
      'dueDate': _dueDate.toIso8601String(),
      'status': _status,
      'blockedById': _blockedById,
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _dueDate) {
      setState(() {
        _dueDate = picked;
      });
      _saveDraft();
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isSaving = true);
    
    final provider = Provider.of<TaskProvider>(context, listen: false);
    
    final id = widget.task?.id ?? DateTime.now().millisecondsSinceEpoch.toString();
    final newTask = Task(
      id: id,
      title: _titleController.text,
      description: _descController.text,
      dueDate: _dueDate,
      status: _status,
      blockedById: _blockedById,
    );

    try {
      if (widget.task == null) {
        await provider.addTask(newTask);
        await provider.clearDraft();
      } else {
        await provider.updateTask(newTask);
      }
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save: $e')),
        );
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isDraftLoaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final provider = Provider.of<TaskProvider>(context);
    final availableTasks = provider.allRawTasks
        .where((t) => t.id != widget.task?.id)
        .toList();

    return PopScope(
      canPop: !_isSaving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.task == null ? 'New Task' : 'Edit Task'),
        ),
        body: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'Title',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) => value == null || value.isEmpty ? 'Required' : null,
                      onChanged: (_) => _saveDraft(),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _descController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) => value == null || value.isEmpty ? 'Required' : null,
                      onChanged: (_) => _saveDraft(),
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                      shape: RoundedRectangleBorder(
                        side: BorderSide(color: Colors.grey.shade400),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      title: const Text('Due Date'),
                      subtitle: Text(DateFormat('yyyy-MM-dd').format(_dueDate)),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: () {
                        if (!_isSaving) _selectDate();
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _status,
                      decoration: const InputDecoration(
                        labelText: 'Status',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'To-Do', child: Text('To-Do')),
                        DropdownMenuItem(value: 'In Progress', child: Text('In Progress')),
                        DropdownMenuItem(value: 'Done', child: Text('Done')),
                      ],
                      onChanged: _isSaving ? null : (val) {
                        if (val != null) {
                          setState(() => _status = val);
                          _saveDraft();
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String?>(
                      value: _blockedById,
                      decoration: const InputDecoration(
                        labelText: 'Blocked By (Optional)',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('None')),
                        ...availableTasks.map((t) => DropdownMenuItem(value: t.id, child: Text(t.title))),
                      ],
                      onChanged: _isSaving ? null : (val) {
                        setState(() => _blockedById = val);
                        _saveDraft();
                      },
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: _isSaving ? null : _submitForm,
                      child: _isSaving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Save Task', style: TextStyle(fontSize: 16)),
                    ),
                  ],
                ),
              ),
            ),
            if (_isSaving)
              Container(
                color: Colors.black12,
                child: const Center(
                  child: CircularProgressIndicator(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
