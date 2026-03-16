import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

class Todotile extends StatelessWidget {
  final String taskName;
  final bool taskCompleted;
  final Function(bool?)? onChanged;
  final Function(BuildContext) deleteFunction;
  final String priority;
  const Todotile({
    super.key,
    required this.taskName,
    required this.taskCompleted,
    required this.onChanged,
    required this.deleteFunction,
    required this.priority,
  });

  @override
  Widget build(BuildContext context) {
    // color of the priority task
    Color getPriorityColor() {
      if (priority == "High") return Colors.red;
      if (priority == "Medium") return Colors.orange;
      return Colors.green;
    }

    return Padding(
      padding: const EdgeInsets.all(25.0),

      child: Slidable(
        endActionPane: ActionPane(
          motion: StretchMotion(),
          children: [
            SlidableAction(
              ///////
              onPressed: (context) => deleteFunction(context),
              icon: Icons.delete,
              backgroundColor: Colors.red,
              borderRadius: BorderRadius.circular(15),
            ),
          ],
        ),
        child: Container(
          //////
          decoration: BoxDecoration(
            color: getPriorityColor().withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: getPriorityColor(), width: 2),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                //check box
                Checkbox(
                  value: taskCompleted,
                  onChanged: onChanged,
                  activeColor: Colors.lightBlueAccent,
                ),

                Expanded(
                  child: Flexible(
                    child: Text(
                      taskName,
                      style: TextStyle(
                        color: Colors.white,
                        decoration: taskCompleted
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                        decorationThickness: 3,
                        decorationColor: Colors.red,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 10),
                Icon(Icons.flag, color: getPriorityColor(), size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
