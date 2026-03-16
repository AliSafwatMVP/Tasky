import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:flutter_todo_ai/Utili/dialogue_box.dart';
import 'package:flutter_todo_ai/Utili/notification_service.dart';
import 'package:flutter_todo_ai/Utili/pomodoro_timer.dart';
import 'package:flutter_todo_ai/Utili/todotile.dart';
import 'package:flutter_todo_ai/data/data_base.dart';

class HomePage extends StatefulWidget {
  final bool isDarkMode;
  final VoidCallback onThemeToggle;

  const HomePage({
    super.key,
    required this.isDarkMode,
    required this.onThemeToggle,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ToDoDataBase db = ToDoDataBase.instance;
  final TextEditingController _controller = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final NotificationService _notificationService = NotificationService();

  String _selectedCategory = "All";
  String _searchQuery = '';
  String _sortBy = "priority";

  int _reminderCount = 0;

  BannerAd? _bannerAd;
  bool _isBannerAdReady = false;

  RewardedAd? _rewardedAd;
  bool _isRewardedAdReady = false;

  InterstitialAd? _interstitialAd;
  bool _isInterstitialAdReady = false;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  void _initializeApp() {
    db.loadData();
    _cleanUpOldData();
    sortTasks();
    _loadReminderCount();
    _initAds();
  }

  void _cleanUpOldData() {
    bool needsUpdate = false;

    for (var i = 0; i < db.toDoList.length; i++) {
      var task = db.toDoList[i];

      if (task['task'] == null || task['task'].toString().isEmpty) {
        db.toDoList[i] = {
          'id': task['id'] ?? db.generateNewTaskId(),
          'task': 'Unnamed Task',
          'completed': task['completed'] ?? false,
          'priority': task['priority'] ?? 'Low',
          'category': task['category'] ?? 'Personal',
          'recurrence': task['recurrence'] ?? 'None',
        };
        needsUpdate = true;
      }

      if (task['id'] == null) {
        db.toDoList[i]['id'] = db.generateNewTaskId();
        needsUpdate = true;
      }
    }

    if (needsUpdate) db.updateDatabase();
  }

  void _loadReminderCount() {
    _reminderCount = db.getReminderCount();
  }

  void _saveReminderCount() {
    db.saveReminderCount(_reminderCount);
  }

  void _incrementReminderCount() {
    setState(() => _reminderCount++);
    _saveReminderCount();
    if (_reminderCount % 5 == 0) _showInterstitialAd();
  }

  Future<void> _initAds() async {
    await _loadBannerAd();
    await _loadRewardedAd();
    await _loadInterstitialAd();
  }

  Future<void> _loadBannerAd() async {
    _bannerAd = BannerAd(
      adUnitId: 'ca-app-pub-8065479184063965/3011903309',
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) => setState(() => _isBannerAdReady = true),
        onAdFailedToLoad: (ad, error) {
          _bannerAd?.dispose();
          _isBannerAdReady = false;
          Future.delayed(const Duration(seconds: 10), _loadBannerAd);
        },
      ),
    );
    await _bannerAd?.load();
  }

  Future<void> _loadRewardedAd() async {
    await RewardedAd.load(
      adUnitId: 'ca-app-pub-8065479184063965/5446494956',
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _isRewardedAdReady = true;
          _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              _loadRewardedAd();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              ad.dispose();
              _loadRewardedAd();
            },
          );
        },
        onAdFailedToLoad: (error) {
          _isRewardedAdReady = false;
          Future.delayed(const Duration(seconds: 30), _loadRewardedAd);
        },
      ),
    );
  }

  Future<void> _loadInterstitialAd() async {
    await InterstitialAd.load(
      adUnitId: 'ca-app-pub-8065479184063965/6729030307',
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isInterstitialAdReady = true;
          _interstitialAd!.fullScreenContentCallback =
              FullScreenContentCallback(
                onAdDismissedFullScreenContent: (ad) {
                  ad.dispose();
                  _loadInterstitialAd();
                },
                onAdFailedToShowFullScreenContent: (ad, error) {
                  ad.dispose();
                  _loadInterstitialAd();
                },
              );
        },
        onAdFailedToLoad: (error) {
          _isInterstitialAdReady = false;
          Future.delayed(const Duration(seconds: 30), _loadInterstitialAd);
        },
      ),
    );
  }

  void _showInterstitialAd() {
    if (_isInterstitialAdReady && _interstitialAd != null) {
      _interstitialAd!.show();
      _interstitialAd = null;
      _isInterstitialAdReady = false;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(""),
          backgroundColor: Colors.purple,
          duration: Duration(seconds: 3),
        ),
      );
    } else {
      _loadInterstitialAd();
    }
  }

  void _showRewardedAdForDarkMode() {
    if (!_isRewardedAdReady || _rewardedAd == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("⏳ الإعلان غير جاهز حالياً، حاول لاحقاً."),
          backgroundColor: Colors.orange,
        ),
      );
      _loadRewardedAd();
      return;
    }

    _rewardedAd!.show(
      onUserEarnedReward: (ad, reward) {
        widget.onThemeToggle();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("🌙 تم تفعيل الوضع الليلي!"),
            backgroundColor: Colors.green,
          ),
        );
      },
    );
  }

  void _confirmDarkModeAd() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("تفعيل الوضع الليلي 🌙"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "شاهد إعلانًا قصيرًا لتفعيل الوضع الليلي.",
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 10),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("خروج"),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              _showRewardedAdForDarkMode();
            },
            icon: const Icon(Icons.play_arrow),
            label: const Text("مشاهدة الإعلان"),
          ),
        ],
      ),
    );
  }

  void sortTasks() {
    switch (_sortBy) {
      case "priority":
        db.toDoList.sort((a, b) {
          const priorityOrder = {"High": 3, "Medium": 2, "Low": 1};
          return priorityOrder[b['priority']]!.compareTo(
            priorityOrder[a['priority']]!,
          );
        });
        break;
      case "alphabetical":
        db.toDoList.sort((a, b) => a['task'].compareTo(b['task']));
        break;
    }
    db.updateDatabase();
  }

  void addNewTask() {
    String selectedPriority = "Low";
    String selectedCategory = "Personal";
    String selectedRecurrence = "None";
    DateTime? reminderTime;
    int taskId = db.generateNewTaskId();

    showDialog(
      context: context,
      builder: (context) {
        return DialogueBox(
          onSave:
              ({
                required selectedPriority,
                required selectedCategory,
                required selectedRecurrence,
                required reminderTime,
                required taskId,
              }) {
                if (reminderTime != null) _incrementReminderCount();
                saveNewTask(
                  selectedPriority: selectedPriority,
                  selectedCategory: selectedCategory,
                  selectedRecurrence: selectedRecurrence,
                  reminderTime: reminderTime,
                  taskId: taskId,
                );
              },
          onCancel: () => Navigator.pop(context),
          controller: _controller,
          onPriorityChanged: (value) => selectedPriority = value,
          onTimeSelected: (time) => reminderTime = time,
          taskId: taskId,
          isEditing: false,
        );
      },
    );
  }

  void saveNewTask({
    required String selectedPriority,
    required String selectedCategory,
    required String selectedRecurrence,
    required DateTime? reminderTime,
    required int taskId,
  }) {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("⚠️ Please enter a task name"),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      db.addTask({
        'id': taskId,
        'task': text,
        'completed': false,
        'priority': selectedPriority,
        'category': selectedCategory,
        'recurrence': selectedRecurrence,
      });
      sortTasks();
      _controller.clear();
    });

    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ تم إضافة المهمة: "$text"'),
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _editTask(int index) {
    if (index < 0 || index >= db.toDoList.length) return;

    final task = db.toDoList[index];
    _controller.text = task['task'] ?? '';
    String selectedPriority = task['priority'] ?? 'Low';
    String selectedCategory = task['category'] ?? 'Personal';
    String selectedRecurrence = task['recurrence'] ?? 'None';
    DateTime? reminderTime = task['reminderTime'];

    showDialog(
      context: context,
      builder: (context) => DialogueBox(
        onSave:
            ({
              required selectedPriority,
              required selectedCategory,
              required selectedRecurrence,
              required reminderTime,
              required taskId,
            }) {
              if (reminderTime != null) _incrementReminderCount();
              _updateTask(
                index: index,
                newText: _controller.text,
                priority: selectedPriority,
                category: selectedCategory,
                recurrence: selectedRecurrence,
                reminderTime: reminderTime,
              );
            },
        onCancel: () => Navigator.pop(context),
        controller: _controller,
        onPriorityChanged: (value) => selectedPriority = value,
        onTimeSelected: (time) => reminderTime = time,
        taskId: task['id'] ?? db.generateNewTaskId(),
        isEditing: true,
        initialPriority: selectedPriority,
        initialCategory: selectedCategory,
        initialRecurrence: selectedRecurrence,
      ),
    );
  }

  void _updateTask({
    required int index,
    required String newText,
    required String priority,
    required String category,
    required String recurrence,
    required DateTime? reminderTime,
  }) {
    final text = newText.trim();
    if (text.isEmpty) return;

    setState(() {
      db.updateTask(index, {
        'task': text,
        'priority': priority,
        'category': category,
        'recurrence': recurrence,
      });
      sortTasks();
      _controller.clear();
    });

    Navigator.pop(context);
  }

  void checkBoxChanged(bool? value, int index) {
    setState(() {
      db.toDoList[index]['completed'] = value ?? false;
      db.updateDatabase();
    });
  }

  void deleteTask(int index) {
    setState(() {
      db.deleteTask(index);
    });
  }

  List<Map<String, dynamic>> getFilteredTasks() {
    List<Map<String, dynamic>> filtered = db.toDoList;

    filtered = filtered.where((task) {
      final taskText = task['task']?.toString() ?? '';
      return taskText.isNotEmpty && taskText != 'Unnamed Task';
    }).toList();

    if (_selectedCategory != "All") {
      filtered = filtered
          .where((task) => task['category'] == _selectedCategory)
          .toList();
    }

    if (_searchQuery.isNotEmpty) {
      filtered = filtered
          .where(
            (task) =>
                task['task'].toLowerCase().contains(_searchQuery.toLowerCase()),
          )
          .toList();
    }

    return filtered;
  }

  List<String> getCategories() {
    final categories = db.toDoList
        .map((task) => task['category']?.toString() ?? 'Personal')
        .toSet()
        .toList();
    categories.insert(0, "All");
    return categories;
  }

  Widget buildEmptyState() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.checklist, size: 100, color: Colors.grey[300]),
        const SizedBox(height: 20),
        Center(
          child: const Text(
            "No tasks yet!",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          "Add your first task by tapping the + button",
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _searchController.dispose();
    _bannerAd?.dispose();
    _rewardedAd?.dispose();
    _interstitialAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredTasks = getFilteredTasks();
    final categories = getCategories();

    return Scaffold(
      appBar: AppBar(
        title: const Text("My Tasks"),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              setState(() {
                _sortBy = value;
                sortTasks();
              });
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: "priority", child: Text("Sort by Priority")),
              PopupMenuItem(value: "alphabetical", child: Text("Sort by Name")),
            ],
            icon: const Icon(Icons.sort, color: Colors.white),
          ),
          IconButton(
            icon: Icon(
              widget.isDarkMode ? Icons.light_mode : Icons.dark_mode,
              color: Colors.white,
            ),
            onPressed: () {
              if (widget.isDarkMode) {
                widget.onThemeToggle();
              } else {
                _confirmDarkModeAd();
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.timer, color: Colors.white),
            onPressed: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const PomodoroTimer()));
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                hintText: "Search tasks...",
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: addNewTask,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          if (db.toDoList.isNotEmpty)
            SizedBox(
              height: 60,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                itemBuilder: (context, index) {
                  final category = categories[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 12,
                    ),
                    child: FilterChip(
                      label: Text(category),
                      selected: _selectedCategory == category,
                      onSelected: (selected) {
                        setState(
                          () => _selectedCategory = selected ? category : "All",
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          Expanded(
            child: filteredTasks.isEmpty
                ? buildEmptyState()
                : ListView.builder(
                    itemCount: filteredTasks.length,
                    itemBuilder: (context, index) {
                      final task = filteredTasks[index];
                      final realIndex = db.toDoList.indexOf(task);
                      return Todotile(
                        taskName: task['task'] ?? 'Unnamed Task',
                        taskCompleted: task['completed'] ?? false,
                        onChanged: (value) {
                          if (realIndex != -1)
                            checkBoxChanged(value, realIndex);
                        },
                        deleteFunction: (context) {
                          if (realIndex != -1) deleteTask(realIndex);
                        },
                        editFunction: (context) {
                          if (realIndex != -1) _editTask(realIndex);
                        },
                        priority: task['priority'] ?? 'Low',
                        category: task['category'] ?? 'Personal',
                        recurrence: task['recurrence'] ?? 'None',
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        width: double.infinity,
        height: 60,
        color: Colors.transparent,
        child: _isBannerAdReady && _bannerAd != null
            ? AdWidget(ad: _bannerAd!)
            : const Center(
                child: Text(
                  "جاري تحميل الإعلان...",
                  style: TextStyle(color: Colors.grey),
                ),
              ),
      ),
    );
  }
}
