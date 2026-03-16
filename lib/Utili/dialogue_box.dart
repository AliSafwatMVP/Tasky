import 'package:flutter/material.dart';
import 'package:flutter_todo_ai/Utili/buttons.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:permission_handler/permission_handler.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:hive/hive.dart';
import 'notification_service.dart';

class DialogueBox extends StatefulWidget {
  final Function({
    required String selectedPriority,
    required String selectedCategory,
    required String selectedRecurrence,
    required DateTime? reminderTime,
    required int taskId,
  })
  onSave;

  final VoidCallback onCancel;
  final TextEditingController controller;
  final Function(String) onPriorityChanged;
  final Function(DateTime) onTimeSelected;
  final int taskId;
  final bool isEditing;
  final String? initialPriority;
  final String? initialCategory;
  final String? initialRecurrence;

  const DialogueBox({
    super.key,
    required this.onSave,
    required this.onCancel,
    required this.controller,
    required this.onPriorityChanged,
    required this.onTimeSelected,
    required this.taskId,
    this.isEditing = false,
    this.initialPriority,
    this.initialCategory,
    this.initialRecurrence,
  });

  @override
  State<DialogueBox> createState() => _DialogueBoxState();
}

class _DialogueBoxState extends State<DialogueBox> {
  String selectedPriority = "Low";
  String selectedCategory = "Personal";
  String selectedRecurrence = "None";
  DateTime? selectedTime;

  final NotificationService _notificationService = NotificationService();

  final List<String> categories = [
    "Personal",
    "Work",
    "Study",
    "Health",
    "Shopping",
    "Family",
    "Finance",
    "Other",
  ];

  final List<String> recurrenceOptions = [
    "None",
    "Daily",
    "Weekly",
    "Monthly",
    "Yearly",
  ];

  // 🔤 Language
  String selectedLanguage = "en_US";

  // 🎤 Speech
  late stt.SpeechToText _speech;
  bool _islistening = false;
  String _speechText = '';

  // 🎯 Mic Rewarded Ad
  RewardedAd? _micRewardedAd;
  bool _isMicRewardedAdReady = false;
  final _settingsBox = Hive.box('settings');

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _initializeSpeech();
    _loadMicRewardedAd();

    if (widget.isEditing) {
      selectedPriority = widget.initialPriority ?? "Low";
      selectedCategory = widget.initialCategory ?? "Personal";
      selectedRecurrence = widget.initialRecurrence ?? "None";
    }
  }

  // ✅ صلاحية المايكروفون (24 ساعة)
  bool get _isMicActive {
    final expiry = _settingsBox.get('micExpiry', defaultValue: null);
    if (expiry == null) return false;
    final expiryDate = DateTime.parse(expiry);
    return DateTime.now().isBefore(expiryDate);
  }

  // ✅ تفعيل المايكروفون لمدة 24 ساعة
  void _activateMicFor24Hours() {
    final expiryTime = DateTime.now().add(const Duration(days: 1));
    _settingsBox.put('micExpiry', expiryTime.toIso8601String());

    setState(() {});

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('🎤 تم تفعيل المايكروفون لمدة 24 ساعة!'),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // ✅ تحميل إعلان المايكروفون
  Future<void> _loadMicRewardedAd() async {
    try {
      await RewardedAd.load(
        adUnitId: 'ca-app-pub-8065479184063965/1507249940', // test ID
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (RewardedAd ad) {
            print('✅ Mic Rewarded Ad loaded');
            _micRewardedAd = ad;
            _isMicRewardedAdReady = true;

            _micRewardedAd!.fullScreenContentCallback =
                FullScreenContentCallback(
                  onAdDismissedFullScreenContent: (RewardedAd ad) {
                    print('Mic Ad dismissed.');
                    ad.dispose();
                    _loadMicRewardedAd();
                  },
                  onAdFailedToShowFullScreenContent:
                      (RewardedAd ad, AdError error) {
                        print('Mic Ad failed to show: $error');
                        ad.dispose();
                        _loadMicRewardedAd();
                      },
                );
          },
          onAdFailedToLoad: (LoadAdError error) {
            print('❌ Mic Rewarded Ad failed to load: $error');
            _isMicRewardedAdReady = false;
            Future.delayed(const Duration(seconds: 30), _loadMicRewardedAd);
          },
        ),
      );
    } catch (e) {
      print('❌ Exception loading mic rewarded ad: $e');
      _isMicRewardedAdReady = false;
    }
  }

  // ✅ عرض إعلان المايكروفون
  void _showMicRewardedAd() {
    if (!_isMicRewardedAdReady || _micRewardedAd == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("⏳ إعلان المايكروفون غير جاهز حالياً، حاول لاحقاً."),
          backgroundColor: Colors.orange,
        ),
      );
      _loadMicRewardedAd();
      return;
    }

    _micRewardedAd!.show(
      onUserEarnedReward: (AdWithoutView ad, RewardItem reward) {
        print('User earned mic access for 24 hours');
        _activateMicFor24Hours();
        // بعد ماالإعلان يخلص، ابدأ الاستماع مباشرة
        _startListeningAfterAd();
      },
    );
  }

  // ✅ بدء الاستماع بعد الإعلان
  void _startListeningAfterAd() {
    Future.delayed(const Duration(milliseconds: 500), () {
      _startListening();
    });
  }

  // ✅ التحقق من صلاحية المايكروفون قبل البدء
  void _checkMicPermissionBeforeListening() {
    if (_isMicActive) {
      // المايكروفون نشط - ابدأ الاستماع مباشرة
      _startListening();
    } else {
      // المايكروفون غير نشط - عرض خيارات التفعيل
      _showMicActivationDialog();
    }
  }

  // ✅ ديالوج تفعيل المايكروفون
  void _showMicActivationDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('🎤 تفعيل المايكروفون'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.mic, size: 60, color: Colors.blue),
            SizedBox(height: 10),
            Text(
              'شاهد إعلانًا لتفعيل المايكروفون لمدة 24 ساعة',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            SizedBox(height: 10),
            Text(
              'يمكنك استخدام المايكروفون لإضافة المهام صوتياً',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('خروج'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              _showMicRewardedAd();
            },
            icon: Icon(Icons.play_arrow),
            label: Text('مشاهدة الإعلان'),
          ),
        ],
      ),
    );
  }

  // ✅ باقي الدوال كما هي مع تعديل بسيط في _startListening
  Future<void> _initializeSpeech() async {
    try {
      bool available = await _speech.initialize(
        onStatus: (status) {
          print('🎤 Speech status: $status');
          if (mounted) {
            setState(() {
              _islistening = status == 'listening';
            });
          }
        },
        onError: (error) {
          print('❌ Speech error: $error');
          if (mounted) {
            setState(() {
              _islistening = false;
            });
          }
          _showErrorMessage('Speech recognition error: $error');
        },
      );
      print('🎤 Speech available: $available');
    } catch (e) {
      print('❌ Error initializing speech: $e');
    }
  }

  Future<bool> _requestNotificationPermissionForReminder() async {
    try {
      final status = await Permission.notification.status;

      if (status.isGranted) {
        print('✅ Notification permission already granted');
        return true;
      } else if (status.isDenied) {
        print('🔔 Requesting notification permission for reminder...');
        final result = await Permission.notification.request();

        if (result.isGranted) {
          print('✅ Notification permission granted');
          return true;
        } else {
          print('❌ Notification permission denied');
          _showNotificationPermissionDeniedMessage();
          return false;
        }
      } else if (status.isPermanentlyDenied) {
        print('🚫 Notification permission permanently denied');
        _showNotificationPermanentlyDeniedMessage();
        return false;
      }

      return false;
    } catch (e) {
      print('❌ Error requesting notification permission: $e');
      _showNotificationErrorMessage();
      return false;
    }
  }

  void _showNotificationPermissionDeniedMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          "Notification permission is required for reminders",
        ),
        duration: Duration(seconds: 3),
        action: SnackBarAction(label: 'SETTINGS', onPressed: openAppSettings),
      ),
    );
  }

  void _showNotificationPermanentlyDeniedMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          "Notification access is permanently denied. Please enable it in app settings",
        ),
        duration: Duration(seconds: 5),
        action: SnackBarAction(
          label: 'OPEN SETTINGS',
          onPressed: openAppSettings,
        ),
      ),
    );
  }

  void _showNotificationErrorMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Error accessing notifications"),
        duration: Duration(seconds: 3),
      ),
    );
  }

  Future<void> _pickTime() async {
    final hasPermission = await _requestNotificationPermissionForReminder();

    if (!hasPermission) {
      return;
    }

    TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (picked != null) {
      setState(() {
        selectedTime = DateTime(
          DateTime.now().year,
          DateTime.now().month,
          DateTime.now().day,
          picked.hour,
          picked.minute,
        );
      });
      widget.onTimeSelected(selectedTime!);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "✅ Reminder set for ${picked.hour}:${picked.minute.toString().padLeft(2, '0')}",
          ),
          duration: Duration(seconds: 2),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _scheduleNotification() async {
    if (selectedTime != null && widget.controller.text.isNotEmpty) {
      await _notificationService.scheduleTaskNotification(
        id: widget.taskId,
        title: "⏰ $selectedCategory Task",
        body: "Don't forget: ${widget.controller.text}",
        scheduledTime: selectedTime!,
      );
    }
  }

  Future<bool> _requestMicrophonePermission() async {
    try {
      print('🎤 Checking microphone permission...');

      var status = await Permission.microphone.status;
      print('📊 Microphone permission status: $status');

      if (status.isGranted) {
        print('✅ Microphone permission already granted');
        return true;
      }

      if (status.isDenied) {
        print('🔔 Requesting microphone permission...');
        status = await Permission.microphone.request();
        print('📊 After request, status: $status');

        if (status.isGranted) {
          print('✅ Microphone permission granted');
          return true;
        } else {
          print('❌ Microphone permission denied');
          _showPermissionDeniedMessage();
          return false;
        }
      }

      if (status.isPermanentlyDenied) {
        print('🚫 Microphone permission permanently denied');
        _showPermanentlyDeniedMessage();
        return false;
      }

      print('❓ Unknown permission status: $status');
      return false;
    } catch (e) {
      print('❌ Error in microphone permission: $e');
      _showErrorMessage('Permission error: $e');
      return false;
    }
  }

  void _showPermissionDeniedMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text("Microphone access is required for voice input"),
        duration: Duration(seconds: 3),
        action: SnackBarAction(label: 'SETTINGS', onPressed: openAppSettings),
      ),
    );
  }

  void _showPermanentlyDeniedMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          "Microphone access is permanently denied. Please enable it in app settings",
        ),
        duration: Duration(seconds: 5),
        action: SnackBarAction(
          label: 'OPEN SETTINGS',
          onPressed: openAppSettings,
        ),
      ),
    );
  }

  void _showErrorMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: Duration(seconds: 3)),
    );
  }

  // ✅ دالة بدء الاستماع المعدلة
  void _startListening() async {
    try {
      // ✅ طلب الإذن أولاً
      final hasPermission = await _requestMicrophonePermission();

      if (!hasPermission) {
        return;
      }

      if (_speech.isListening) {
        await _stopListening();
        return;
      }

      bool available = await _speech.initialize();

      if (available) {
        setState(() {
          _islistening = true;
          _speechText = '';
        });

        await _speech.listen(
          onResult: (result) {
            if (mounted) {
              setState(() {
                _speechText = result.recognizedWords;
                widget.controller.text = _speechText;
              });
            }
          },
          listenFor: Duration(seconds: 30),
          pauseFor: Duration(seconds: 5),
          partialResults: true,
          localeId: selectedLanguage,
          onSoundLevelChange: (level) {
            // ممكن نستخدم level لعمل مؤشر صوت
          },
        );

        print('🎤 Started listening...');

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("🎤 Listening... Speak now"),
            duration: Duration(seconds: 2),
            backgroundColor: Colors.blue,
          ),
        );
      } else {
        _showErrorMessage("Speech recognition not available");
      }
    } catch (e) {
      print('❌ Error starting listening: $e');
      _showErrorMessage("Error starting speech recognition");
      setState(() {
        _islistening = false;
      });
    }
  }

  Future<void> _stopListening() async {
    try {
      await _speech.stop();
      setState(() {
        _islistening = false;
      });
      print('🛑 Stopped listening');

      if (_speechText.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("✅ Voice input completed"),
            duration: Duration(seconds: 2),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('❌ Error stopping listening: $e');
    }
  }

  void _onSave() {
    if (widget.controller.text.isNotEmpty) {
      _scheduleNotification();
      widget.onSave(
        selectedPriority: selectedPriority,
        selectedCategory: selectedCategory,
        selectedRecurrence: selectedRecurrence,
        reminderTime: selectedTime,
        taskId: widget.taskId,
      );
    }
  }

  Icon _getCategoryIcon(String category) {
    switch (category) {
      case "Personal":
        return const Icon(Icons.person, size: 20);
      case "Work":
        return const Icon(Icons.work, size: 20);
      case "Study":
        return const Icon(Icons.school, size: 20);
      case "Health":
        return const Icon(Icons.favorite, size: 20);
      case "Shopping":
        return const Icon(Icons.shopping_cart, size: 20);
      case "Family":
        return const Icon(Icons.family_restroom, size: 20);
      case "Finance":
        return const Icon(Icons.attach_money, size: 20);
      default:
        return const Icon(Icons.category, size: 20);
    }
  }

  Icon _getRecurrenceIcon(String recurrence) {
    switch (recurrence) {
      case "Daily":
        return const Icon(Icons.loop, size: 18, color: Colors.blue);
      case "Weekly":
        return const Icon(Icons.calendar_today, size: 18, color: Colors.blue);
      case "Monthly":
        return const Icon(Icons.event, size: 18, color: Colors.blue);
      case "Yearly":
        return const Icon(Icons.cake, size: 18, color: Colors.blue);
      default:
        return const Icon(
          Icons.radio_button_unchecked,
          size: 18,
          color: Colors.grey,
        );
    }
  }

  String get _dialogTitle => widget.isEditing ? "Edit Task" : "Add New Task";
  String get _saveButtonText => widget.isEditing ? "Update" : "Save";

  // ✅ الحصول على وقت المتبقي للمايكروفون
  String get _remainingMicTime {
    if (!_isMicActive) return 'غير مفعل';

    final expiry = _settingsBox.get('micExpiry');
    if (expiry == null) return 'غير مفعل';

    final expiryDate = DateTime.parse(expiry);
    final remaining = expiryDate.difference(DateTime.now());

    if (remaining.inHours > 0) {
      return '${remaining.inHours} ساعة';
    } else if (remaining.inMinutes > 0) {
      return '${remaining.inMinutes} دقيقة';
    } else {
      return 'منتهية';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      title: Text(
        _dialogTitle,
        style: TextStyle(
          color: Theme.of(context).textTheme.bodyLarge?.color,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            children: [
              // 🌍 Language
              DropdownButtonFormField<String>(
                initialValue: selectedLanguage,
                decoration: const InputDecoration(
                  labelText: "Language for Voice",
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: "en_US",
                    child: Text("🇺🇸 English (US)"),
                  ),
                  DropdownMenuItem(
                    value: "ar_EG",
                    child: Text("🇪🇬 العربية (مصر)"),
                  ),
                  DropdownMenuItem(
                    value: "fr_FR",
                    child: Text("🇫🇷 Français"),
                  ),
                  DropdownMenuItem(value: "de_DE", child: Text("🇩🇪 Deutsch")),
                ],
                onChanged: (value) => setState(() => selectedLanguage = value!),
              ),

              const SizedBox(height: 12),

              // 📝 Text Field
              TextField(
                controller: widget.controller,
                decoration: InputDecoration(
                  hintText: widget.isEditing
                      ? "Edit task name"
                      : "Add new task (or use mic 🎤)",
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _islistening ? Icons.mic_off : Icons.mic,
                      color: _islistening
                          ? Colors.red
                          : _isMicActive
                          ? Colors.blue
                          : Colors.grey,
                      size: 24,
                    ),
                    onPressed: () {
                      if (_islistening) {
                        _stopListening();
                      } else {
                        _checkMicPermissionBeforeListening();
                      }
                    },
                  ),
                ),
              ),

              // ✅ عرض حالة المايكروفون
              if (!_isMicActive && !_islistening)
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Text(
                    '🎤 شاهد إعلان لتفعيل المايكروفون',
                    style: TextStyle(
                      color: Colors.orange,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              if (_isMicActive && !_islistening)
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Text(
                    '⏰ المايكروفون مفعل - متبقي: $_remainingMicTime',
                    style: TextStyle(
                      color: Colors.green,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

              // ✅ مؤشر الاستماع
              if (_islistening) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.record_voice_over, color: Colors.red, size: 16),
                    const SizedBox(width: 8),
                    Text(
                      "Listening... Speak now",
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 12),

              // 📂 Category
              DropdownButtonFormField<String>(
                initialValue: selectedCategory,
                decoration: const InputDecoration(
                  labelText: "Category",
                  border: OutlineInputBorder(),
                ),
                items: categories
                    .map(
                      (cat) => DropdownMenuItem(
                        value: cat,
                        child: Row(
                          children: [
                            _getCategoryIcon(cat),
                            const SizedBox(width: 8),
                            Text(cat),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => selectedCategory = value!),
              ),

              const SizedBox(height: 12),

              // ⚙️ Priority
              DropdownButtonFormField<String>(
                initialValue: selectedPriority,
                decoration: const InputDecoration(
                  labelText: "Priority",
                  border: OutlineInputBorder(),
                ),
                items: ["High", "Medium", "Low"]
                    .map(
                      (priority) => DropdownMenuItem(
                        value: priority,
                        child: Text(priority),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  setState(() => selectedPriority = value!);
                  widget.onPriorityChanged(selectedPriority);
                },
              ),

              const SizedBox(height: 12),

              // 🔁 Recurrence
              DropdownButtonFormField<String>(
                initialValue: selectedRecurrence,
                decoration: const InputDecoration(
                  labelText: "Repeat",
                  border: OutlineInputBorder(),
                ),
                items: recurrenceOptions
                    .map(
                      (recurrence) => DropdownMenuItem(
                        value: recurrence,
                        child: Row(
                          children: [
                            _getRecurrenceIcon(recurrence),
                            const SizedBox(width: 8),
                            Text(recurrence),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) =>
                    setState(() => selectedRecurrence = value!),
              ),

              const SizedBox(height: 12),

              // ⏰ Time
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      selectedTime != null
                          ? "⏰ ${selectedTime!.hour}:${selectedTime!.minute.toString().padLeft(2, '0')}"
                          : "Select Reminder Time",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: selectedTime != null ? Colors.blue : Colors.grey,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.access_time, color: Colors.blue),
                      onPressed: _pickTime,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // 💾 Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Buttons(text: _saveButtonText, onpressed: _onSave),
                  const SizedBox(width: 20),
                  Buttons(text: "Cancel", onpressed: widget.onCancel),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _speech.stop();
    _micRewardedAd?.dispose();
    super.dispose();
  }
}
