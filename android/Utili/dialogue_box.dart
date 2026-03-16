import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:permission_handler/permission_handler.dart';
import 'buttons.dart';
import 'notification_service.dart';

class DialogueBox extends StatefulWidget {
  final VoidCallback onSave;
  final VoidCallback onCancel;
  final TextEditingController controller;
  final Function(String) onPriorityChanged;
  final Function(DateTime) onTimeSelected;
  final int taskId;

  const DialogueBox({
    super.key,
    required this.onSave,
    required this.onCancel,
    required this.controller,
    required this.onPriorityChanged,
    required this.onTimeSelected,
    required this.taskId,
  });

  @override
  State<DialogueBox> createState() => _DialogueBoxState();
}

class _DialogueBoxState extends State<DialogueBox> {
  String selectedPriority = "Low";
  DateTime? selectedTime;
  final NotificationService _notificationService = NotificationService();

  Future<void> _pickTime() async {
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
    }
  }

  // 🔤 Default language
  String selectedLanguage = "en_US";

  // 🎙️Voice control
  late stt.SpeechToText _speech;
  bool _islistening = false;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _requestPermissionOnInit();
  }

  // ✅ الدالة الجديدة - طلب الإذن عند التهيئة
  Future<void> _requestPermissionOnInit() async {
    PermissionStatus status = await Permission.microphone.status;

    if (status.isDenied) {
      await Permission.microphone.request();
    }
  }

  // 🎯 دالة جديدة - جدولة الإشعار عند الحفظ
  Future<void> _scheduleNotification() async {
    if (selectedTime != null && widget.controller.text.isNotEmpty) {
      await _notificationService.scheduleTaskNotification(
        id: widget.taskId,
        title: "⏰ Task Reminder",
        body: "Don't forget: ${widget.controller.text}",
        scheduledTime: selectedTime!,
      );
    }
  }

  void _startListening() async {
    try {
      PermissionStatus status = await Permission.microphone.status;

      if (!status.isGranted) {
        status = await Permission.microphone.request();
      }

      if (status.isGranted) {
        bool available = await _speech.initialize();

        if (available && mounted) {
          setState(() => _islistening = true);
          _speech.listen(
            localeId: selectedLanguage,
            onResult: (result) {
              if (mounted) {
                setState(() {
                  widget.controller.text = result.recognizedWords;
                });
              }
            },
            listenFor: Duration(seconds: 30),
          );
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Voice recognition not available")),
            );
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Microphone access is required for voice input"),
              action: SnackBarAction(
                label: 'SETTINGS',
                onPressed: openAppSettings,
              ),
            ),
          );
        }
      }
    } catch (e) {
      print('Error starting listening: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error accessing microphone")));
      }
    }
  }

  // 🛑 Turn mic off
  void _stopListening() {
    _speech.stop();
    setState(() => _islistening = false);
  }

  // 🎯 دالة الحفظ المعدلة
  void _onSave() {
    if (widget.controller.text.isNotEmpty) {
      // جدولة الإشعار أولاً
      _scheduleNotification();
      // ثم استدعاء دالة الحفظ الأصلية
      widget.onSave();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      // ✅ التعديل: استخدام Theme بدل الألوان الثابتة
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      content: SizedBox(
        height: 500,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // 🔤 Language selection - معدل للثيمات
            DropdownButtonFormField<String>(
              // ✅ التعديل: استخدام Theme colors
              dropdownColor: Theme.of(context).primaryColor,
              initialValue: selectedLanguage,
              decoration: InputDecoration(
                labelText: "Language for Voice",
                labelStyle: TextStyle(
                  color:
                      Theme.of(context).textTheme.bodyMedium?.color ??
                      Colors.grey,
                ),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.grey),
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.blueAccent),
                ),
              ),
              style: TextStyle(
                color:
                    Theme.of(context).textTheme.bodyLarge?.color ??
                    Colors.white,
              ),
              items: const [
                DropdownMenuItem(
                  value: "en_US",
                  child: Text("🇺🇸 English (US)"),
                ),
                DropdownMenuItem(
                  value: "en_GB",
                  child: Text("🇬🇧 English (UK)"),
                ),
                DropdownMenuItem(
                  value: "ar_EG",
                  child: Text("🇪🇬 العربية (مصر)"),
                ),
                DropdownMenuItem(
                  value: "ar_SA",
                  child: Text("🇸🇦 العربية (السعودية)"),
                ),
                DropdownMenuItem(value: "fr_FR", child: Text("🇫🇷 Français")),
                DropdownMenuItem(value: "de_DE", child: Text("🇩🇪 Deutsch")),
                DropdownMenuItem(value: "es_ES", child: Text("🇪🇸 Español")),
                DropdownMenuItem(value: "it_IT", child: Text("🇮🇹 Italiano")),
                DropdownMenuItem(value: "pt_BR", child: Text("🇧🇷 Português")),
                DropdownMenuItem(value: "hi_IN", child: Text("🇮🇳 हिन्दी")),
                DropdownMenuItem(value: "zh_CN", child: Text("🇨🇳 中文 (简体)")),
                DropdownMenuItem(value: "ja_JP", child: Text("🇯🇵 日本語")),
                DropdownMenuItem(value: "ko_KR", child: Text("🇰🇷 한국어")),
                DropdownMenuItem(value: "ru_RU", child: Text("🇷🇺 Русский")),
                DropdownMenuItem(value: "tr_TR", child: Text("🇹🇷 Türkçe")),
                DropdownMenuItem(
                  value: "nl_NL",
                  child: Text("🇳🇱 Nederlands"),
                ),
              ],
              onChanged: (value) {
                setState(() {
                  selectedLanguage = value!;
                });
              },
            ),

            // 📝 Text field - معدل للثيمات
            Row(
              children: [
                Expanded(
                  flex: 9,
                  child: TextField(
                    controller: widget.controller,
                    decoration: InputDecoration(
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.grey),
                      ),
                      hintText: "Add new task (or use mic 🎤)",
                      hintStyle: TextStyle(
                        color: Theme.of(context).hintColor ?? Colors.grey,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.grey),
                      ),
                      fillColor: Theme.of(
                        context,
                      ).inputDecorationTheme.fillColor,
                      filled: true,
                    ),
                    style: TextStyle(
                      color:
                          Theme.of(context).textTheme.bodyLarge?.color ??
                          Colors.white,
                    ),
                  ),
                ),

                SizedBox(width: 6),

                Flexible(
                  flex: 1,
                  child: IconButton(
                    icon: Icon(
                      _islistening ? Icons.mic : Icons.mic_none,
                      color: _islistening ? Colors.redAccent : Colors.grey,
                    ),
                    onPressed: _islistening ? _stopListening : _startListening,
                  ),
                ),
              ],
            ),

            // ⚙️ Dropdown for priority - معدل للثيمات
            DropdownButtonFormField<String>(
              // ✅ التعديل: استخدام Theme colors
              dropdownColor: Theme.of(context).primaryColor,
              initialValue: selectedPriority,
              decoration: InputDecoration(
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.grey),
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.blueAccent),
                ),
                fillColor: Theme.of(context).inputDecorationTheme.fillColor,
                filled: true,
              ),
              style: TextStyle(
                color:
                    Theme.of(context).textTheme.bodyLarge?.color ??
                    Colors.white,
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
                setState(() {
                  selectedPriority = value!;
                });
                widget.onPriorityChanged(selectedPriority);
              },
            ),

            // Button to choose notification time - معدل للثيمات
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  selectedTime != null
                      ? "${selectedTime!.hour}:${selectedTime!.minute.toString().padLeft(2, '0')}"
                      : "Select Reminder Time",
                  style: TextStyle(
                    color:
                        Theme.of(context).textTheme.bodyLarge?.color ??
                        Colors.white,
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.access_time,
                    color: Theme.of(context).hintColor ?? Colors.grey,
                  ),
                  onPressed: _pickTime,
                ),
              ],
            ),

            // ✅ Save and Cancel buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Buttons(text: "Save", onpressed: _onSave),
                SizedBox(width: 20),
                Buttons(text: "Cancel", onpressed: widget.onCancel),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
