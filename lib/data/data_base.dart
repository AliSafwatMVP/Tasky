import 'package:hive_flutter/hive_flutter.dart';

class ToDoDataBase {
  // ✅ Singleton
  ToDoDataBase._privateConstructor();
  static final ToDoDataBase instance = ToDoDataBase._privateConstructor();

  List<Map<String, dynamic>> toDoList = [];
  late Box _mybox;
  late Box _settingsBox;

  // ==================== تهيئة Hive ====================
  Future<void> init() async {
    await Hive.initFlutter();
    _mybox = await Hive.openBox('mybox');
    _settingsBox = await Hive.openBox('settings');
    loadData();
  }

  // ==================== تحميل البيانات ====================
  void loadData() {
    try {
      final data = _mybox.get("TODOLIST");
      if (data != null && data is List) {
        print('📥 جاري تحميل البيانات من Hive...');
        toDoList = data.map((e) => Map<String, dynamic>.from(e)).toList();
        print('✅ تم تحميل ${toDoList.length} مهمة');
      } else {
        print('⚠️ لا توجد بيانات، جاري إنشاء بيانات أولية...');
        createInitialData();
      }
    } catch (e) {
      print('❌ خطأ في تحميل البيانات: $e');
      createInitialData();
    }
  }

  // ==================== إنشاء بيانات أولية ====================
  void createInitialData() {
    toDoList = [
      {
        'id': 1,
        'task': 'Make Tutorial',
        'completed': false,
        'priority': 'High',
        'category': 'Work',
        'recurrence': 'None',
      },
      {
        'id': 2,
        'task': 'Do exercises',
        'completed': false,
        'priority': 'Low',
        'category': 'Health',
        'recurrence': 'Daily',
      },
    ];
    _saveToHive();
    _saveLastTaskId(2);
    saveReminderCount(0); // تعيين تذكيرات افتراضية
    print('✅ تم إنشاء البيانات الأولية');
  }

  // ==================== إدارة التذكيرات ====================
  void saveReminderCount(int count) {
    _settingsBox.put('reminderCount', count);
  }

  int getReminderCount() {
    return _settingsBox.get('reminderCount', defaultValue: 0);
  }

  // ==================== الحفظ في Hive ====================
  void _saveToHive() {
    try {
      _mybox.put("TODOLIST", toDoList);
      print('💾 تم حفظ ${toDoList.length} مهمة في Hive');
    } catch (e) {
      print('❌ خطأ في حفظ البيانات: $e');
    }
  }

  void updateDatabase() {
    _saveToHive();
  }

  // ==================== إدارة الـ IDs ====================
  int getLastTaskId() {
    return _settingsBox.get('lastTaskId', defaultValue: 0);
  }

  void _saveLastTaskId(int id) {
    _settingsBox.put('lastTaskId', id);
  }

  int generateNewTaskId() {
    final newId = getLastTaskId() + 1;
    _saveLastTaskId(newId);
    return newId;
  }

  // ==================== إضافة مهمة ====================
  void addTask(Map<String, dynamic> task) {
    final taskWithId = {
      'id': task['id'] ?? generateNewTaskId(),
      'task': task['task'] ?? 'Unnamed Task',
      'completed': task['completed'] ?? false,
      'priority': task['priority'] ?? 'Low',
      'category': task['category'] ?? 'Personal',
      'recurrence': task['recurrence'] ?? 'None',
    };
    toDoList.add(taskWithId);
    _saveToHive();
  }

  // ==================== تعديل مهمة حسب index ====================
  void updateTask(int index, Map<String, dynamic> updatedTask) {
    if (index >= 0 && index < toDoList.length) {
      final originalId = toDoList[index]['id'];
      toDoList[index] = {...toDoList[index], ...updatedTask, 'id': originalId};
      _saveToHive();
    }
  }

  // ==================== حذف مهمة حسب index ====================
  void deleteTask(int index) {
    if (index >= 0 && index < toDoList.length) {
      toDoList.removeAt(index);
      _saveToHive();
    }
  }

  // ==================== تعديل مهمة حسب ID ====================
  bool updateTaskById(int id, Map<String, dynamic> updatedTask) {
    final index = toDoList.indexWhere((task) => task['id'] == id);
    if (index != -1) {
      toDoList[index] = {...toDoList[index], ...updatedTask, 'id': id};
      _saveToHive();
      return true;
    }
    return false;
  }

  // ==================== حذف مهمة حسب ID ====================
  bool deleteTaskById(int id) {
    final initialLength = toDoList.length;
    toDoList.removeWhere((task) => task['id'] == id);
    if (toDoList.length < initialLength) {
      _saveToHive();
      return true;
    }
    return false;
  }

  // ==================== دوال إضافية ====================
  List<Map<String, dynamic>> getTasksByCategory(String category) {
    return toDoList.where((task) => task['category'] == category).toList();
  }

  List<Map<String, dynamic>> getRecurringTasks() {
    return toDoList.where((task) => task['recurrence'] != 'None').toList();
  }

  List<String> getUsedCategories() {
    final categories = toDoList
        .map((task) => task['category'] as String)
        .toSet()
        .toList();
    categories.sort();
    return categories;
  }

  Map<String, dynamic>? getTaskById(int id) {
    try {
      return toDoList.firstWhere((task) => task['id'] == id);
    } catch (e) {
      return null;
    }
  }
}
