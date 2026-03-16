import 'package:flutter/material.dart';

/// قائمة الأولويات الممكنة
const List<String> priorities = ["High", "Medium", "Low"];

/// ويدجت Dropdown لاختيار الأولوية يدويًا
class TaskPrioritySelector extends StatelessWidget {
  final String selectedPriority;
  final ValueChanged<String> onChanged;

  const TaskPrioritySelector({
    super.key,
    required this.selectedPriority,
    required this.onChanged,
  });

  // لون كل أولوية
  Color getPriorityColor(String priority) {
    switch (priority) {
      case "High":
        return Colors.red;
      case "Medium":
        return Colors.orange;
      default:
        return Colors.green;
    }
  }

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: selectedPriority,
      dropdownColor: Colors.grey[850],
      decoration: InputDecoration(
        labelText: "Select Priority",
        labelStyle: TextStyle(color: Colors.grey),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: Colors.grey),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: Colors.white),
        ),
      ),
      style: TextStyle(color: Colors.white),
      items: priorities.map((priority) {
        return DropdownMenuItem(
          value: priority,
          child: Row(
            children: [
              Icon(Icons.circle, color: getPriorityColor(priority), size: 12),
              SizedBox(width: 8),
              Text(priority),
            ],
          ),
        );
      }).toList(),
      onChanged: (value) {
        if (value != null) onChanged(value);
      },
    );
  }
}
