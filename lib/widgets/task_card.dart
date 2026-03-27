import 'package:flutter/material.dart';
import '../models/task_model.dart';
import 'package:intl/intl.dart';

class TaskCard extends StatelessWidget {
  final Task task;
  final bool isBlocked;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final String searchQuery;

  const TaskCard({
    super.key,
    required this.task,
    required this.isBlocked,
    required this.onTap,
    required this.onDelete,
    required this.searchQuery,
  });

  Widget _buildTitle() {
    if (searchQuery.isEmpty) {
      return Text(
        task.title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          decoration: task.status == 'Done' ? TextDecoration.lineThrough : null,
          color: isBlocked ? Colors.grey.shade500 : Colors.black87,
        ),
      );
    }

    final String lowerTitle = task.title.toLowerCase();
    final String lowerQuery = searchQuery.toLowerCase();
    final int matchIndex = lowerTitle.indexOf(lowerQuery);

    if (matchIndex == -1) {
      return Text(task.title, style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: isBlocked ? Colors.grey.shade500 : Colors.black87,
      ));
    }

    final String beforeQuery = task.title.substring(0, matchIndex);
    final String matchString = task.title.substring(matchIndex, matchIndex + searchQuery.length);
    final String afterQuery = task.title.substring(matchIndex + searchQuery.length);

    return RichText(
      text: TextSpan(
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: isBlocked ? Colors.grey.shade500 : Colors.black87,
          decoration: task.status == 'Done' ? TextDecoration.lineThrough : null,
        ),
        children: [
          TextSpan(text: beforeQuery),
          TextSpan(
            text: matchString,
            style: const TextStyle(backgroundColor: Colors.yellow, color: Colors.black),
          ),
          TextSpan(text: afterQuery),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('MMM dd, yyyy');
    
    return Card(
      elevation: isBlocked ? 0 : 2,
      color: isBlocked ? Colors.grey.shade200 : Colors.white,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isBlocked ? BorderSide(color: Colors.grey.shade300) : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: _buildTitle()),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getStatusColor(task.status).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      task.status,
                      style: TextStyle(
                        color: _getStatusColor(task.status),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                task.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isBlocked ? Colors.grey.shade500 : Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.calendar_today, size: 14, color: isBlocked ? Colors.grey.shade400 : Colors.grey.shade600),
                      const SizedBox(width: 4),
                      Text(
                        dateFormat.format(task.dueDate),
                        style: TextStyle(
                          fontSize: 12,
                          color: isBlocked ? Colors.grey.shade500 : Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                  if (isBlocked) 
                    const Row(
                      children: [
                        Icon(Icons.lock_outline, size: 14, color: Colors.redAccent),
                        SizedBox(width: 4),
                        Text('Blocked', style: TextStyle(fontSize: 12, color: Colors.redAccent, fontWeight: FontWeight.bold)),
                      ],
                    )
                  else
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                      onPressed: onDelete,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'To-Do':
        return Colors.orange;
      case 'In Progress':
        return Colors.blue;
      case 'Done':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }
}
