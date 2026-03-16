import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_todo_ai/Utili/app_theme.dart';
import 'package:flutter_todo_ai/Utili/notification_service.dart';
import 'package:flutter_todo_ai/home_page.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:flutter_todo_ai/data/data_base.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ تهيئة Hive
  await _initializeHive();

  // ✅ تهيئة Ads
  await _initializeMobileAds();

  // ✅ طلب إذن الإشعارات
  await _requestNotificationPermission();
  await NotificationService().initialize();

  runApp(const MyApp());
}

// ================= Hive Initialization =================
Future<void> _initializeHive() async {
  try {
    await Hive.initFlutter();

    // فتح الـ boxes بأمان باستخدام الـ singleton
    await ToDoDataBase.instance.init();

    if (kDebugMode) print('✅ Hive initialized successfully');
  } catch (e) {
    if (kDebugMode) print('❌ Error initializing Hive: $e');
  }
}

// ================= Mobile Ads Initialization =================
Future<void> _initializeMobileAds() async {
  try {
    await MobileAds.instance.initialize();
    if (kDebugMode) {
      print('✅ Ads initialized successfully');
    }
  } catch (e) {
    if (kDebugMode) print('❌ Failed to initialize ads: $e');
  }
}

// ================= Notification Permission =================
Future<void> _requestNotificationPermission() async {
  try {
    if (defaultTargetPlatform == TargetPlatform.android) {
      final status = await Permission.notification.status;
      if (status.isDenied) {
        final result = await Permission.notification.request();
        if (result.isGranted && kDebugMode) print('✅ Notification granted');
      }
    }
    // يمكن إضافة iOS هنا إذا مطلوب
  } catch (e) {
    if (kDebugMode) print('❌ Error requesting notification permission: $e');
  }
}

// ================= MyApp =================
class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool _isDarkMode = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadThemePreference();
  }

  void _loadThemePreference() async {
    try {
      final settingsBox = Hive.box('settings');
      final savedTheme = settingsBox.get('isDarkMode', defaultValue: true);

      if (mounted) {
        setState(() {
          _isDarkMode = savedTheme;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (kDebugMode) print('❌ Error loading theme preference: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _toggleTheme() {
    setState(() => _isDarkMode = !_isDarkMode);
    try {
      Hive.box('settings').put('isDarkMode', _isDarkMode);
    } catch (e) {
      if (kDebugMode) print('❌ Error saving theme preference: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return MaterialApp(
        home: Scaffold(
          backgroundColor: _isDarkMode ? Colors.grey[900] : Colors.white,
          body: Center(
            child: CircularProgressIndicator(
              color: _isDarkMode ? Colors.white : Colors.blue,
            ),
          ),
        ),
        debugShowCheckedModeBanner: false,
      );
    }

    return MaterialApp(
      title: 'Todo App',
      theme: _isDarkMode ? AppTheme.darkTheme : AppTheme.lightTheme,
      home: HomePage(isDarkMode: _isDarkMode, onThemeToggle: _toggleTheme),
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        return GestureDetector(
          onTap: () {
            FocusScopeNode currentFocus = FocusScope.of(context);
            if (!currentFocus.hasPrimaryFocus &&
                currentFocus.focusedChild != null) {
              FocusManager.instance.primaryFocus?.unfocus();
            }
          },
          child: child!,
        );
      },
    );
  }
}
