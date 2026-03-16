import 'package:hive_flutter/hive_flutter.dart';

class ToDoDataBase {
  List toDoList = [];

  // refernce the box
  final _mybox = Hive.box('mybox');

  //run this method if this the first time to open this app

  void creatIntialData() {
    toDoList = [
      ["Make Tutorial", false, "High"],
      ["Do exercises", false, "Low"],
    ];
  }

  //load data from database
  void loadData() {
    toDoList = _mybox.get("TODOLIST");
    for (var task in toDoList) {
      if (task.length < 3) {
        task.add("Low");
      }
    }
  }

  //update the database
  void updateDateBase() {
    _mybox.put("TODOLIST", toDoList);
  }
}
