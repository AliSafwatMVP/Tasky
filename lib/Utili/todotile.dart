import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

class Todotile extends StatelessWidget {
  final String taskName;
  final bool taskCompleted;
  final Function(bool?)? onChanged;
  final Function(BuildContext) deleteFunction;
  final Function(BuildContext)? editFunction;
  final String priority;
  final String category;
  final String recurrence;

  const Todotile({
    super.key,
    required this.taskName,
    required this.taskCompleted,
    required this.onChanged,
    required this.deleteFunction,
    this.editFunction,
    required this.priority,
    required this.category,
    required this.recurrence,
  });

  @override
  Widget build(BuildContext context) {
    // تحديد إذا كان في light mode ولا dark mode
    final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;

    // color of the priority task
    Color getPriorityColor() {
      if (priority == "High") return Colors.red;
      if (priority == "Medium") return Colors.orange;
      return Colors.green;
    }

    // ✅ تحديد لون النص بناءً على الـ theme
    Color getTextColor() {
      return isDarkMode ? Colors.white : Colors.black;
    }

    // ✅ تحديد لون النص الثانوي بناءً على الـ theme
    Color getSecondaryTextColor() {
      return isDarkMode ? Colors.white70 : Colors.black54;
    }

    // ✅ تحديد لون الخلفية بناءً على الـ theme
    Color getBackgroundColor() {
      return getPriorityColor().withOpacity(isDarkMode ? 0.1 : 0.05);
    }

    // ✅ تحديد لون الحدود بناءً على الـ theme
    Color getBorderColor() {
      return getPriorityColor().withOpacity(isDarkMode ? 1.0 : 0.8);
    }

    return Padding(
      padding: const EdgeInsets.all(25.0),
      child: Slidable(
        // ✅ إضافة action pane من الجهة اليسرى للتعديل
        startActionPane: editFunction != null
            ? ActionPane(
                motion: const DrawerMotion(),
                children: [
                  SlidableAction(
                    onPressed: editFunction,
                    icon: Icons.edit,
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    label: 'Edit',
                  ),
                ],
              )
            : null,
        endActionPane: ActionPane(
          motion: const StretchMotion(),
          children: [
            SlidableAction(
              onPressed: deleteFunction,
              icon: Icons.delete,
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              borderRadius: BorderRadius.circular(15),
              label: 'Delete',
            ),
          ],
        ),
        child: Container(
          decoration: BoxDecoration(
            color: getBackgroundColor(),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: getBorderColor(), width: 2),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                // check box
                Checkbox(
                  value: taskCompleted,
                  onChanged: onChanged,
                  activeColor: Colors.lightBlueAccent,
                ),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        taskName,
                        style: TextStyle(
                          color: getTextColor(), // ✅ استخدام اللون المناسب
                          decoration: taskCompleted
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                          decorationThickness: 3,
                          decorationColor: Colors.red,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.flag, color: getPriorityColor(), size: 16),
                          SizedBox(width: 4),
                          Text(
                            '$priority • $category',
                            style: TextStyle(
                              color:
                                  getSecondaryTextColor(), // ✅ استخدام اللون الثانوي المناسب
                              fontSize: 12,
                            ),
                          ),
                          if (recurrence != 'None') ...[
                            SizedBox(width: 8),
                            Icon(
                              Icons.repeat,
                              color: isDarkMode
                                  ? Colors.blue
                                  : Colors.blue[700],
                              size: 14,
                            ),
                            SizedBox(width: 2),
                            Text(
                              recurrence,
                              style: TextStyle(
                                color: isDarkMode
                                    ? Colors.blue
                                    : Colors.blue[700],
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
