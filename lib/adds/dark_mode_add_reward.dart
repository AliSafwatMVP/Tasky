import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:hive_flutter/hive_flutter.dart';

class DarkModeRewardedAd extends StatefulWidget {
  final VoidCallback onThemeToggle;

  const DarkModeRewardedAd({super.key, required this.onThemeToggle});

  @override
  State<DarkModeRewardedAd> createState() => _DarkModeRewardedAdState();
}

class _DarkModeRewardedAdState extends State<DarkModeRewardedAd> {
  RewardedAd? _rewardedAd;
  bool _isRewardedAdReady = false;
  final _myBox = Hive.box('mybox');

  @override
  void initState() {
    super.initState();
    _loadRewardedAd();
  }

  // 🔹 تحميل إعلان Rewarded
  void _loadRewardedAd() {
    RewardedAd.load(
      adUnitId: 'ca-app-pub-3940256099942544/5224354917', // ✅ test ID
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          setState(() {
            _rewardedAd = ad;
            _isRewardedAdReady = true;
          });
        },
        onAdFailedToLoad: (error) {
          setState(() {
            _isRewardedAdReady = false;
          });
        },
      ),
    );
  }

  // 🔹 عرض الإعلان لكن مرة واحدة كل 3 أيام فقط
  void _showRewardedAdForDarkMode() {
    bool hasUnlockedDarkMode = _myBox.get(
      "darkModeUnlocked",
      defaultValue: false,
    );

    // ✅ لو المستخدم فعّل Dark Mode قبل كده، مش محتاج إعلان تاني
    if (hasUnlockedDarkMode) {
      widget.onThemeToggle();
      return;
    }

    // 🔍 التحقق من آخر مرة شاف فيها المستخدم الإعلان
    DateTime? lastWatched = _myBox.get("lastRewardedAdTime");

    if (lastWatched != null) {
      final now = DateTime.now();
      final difference = now.difference(lastWatched).inDays;

      if (difference < 3) {
        final remaining = 3 - difference;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "🎁 تقدر تشاهد الإعلان بعد $remaining يوم${remaining > 1 ? 'ين' : ''}.",
            ),
            backgroundColor: Colors.orange,
          ),
        );
        return; // ❌ لسه مخلصش الـ3 أيام
      }
    }

    // ✅ لو الإعلان جاهز نعرضه
    if (_isRewardedAdReady && _rewardedAd != null) {
      _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _loadRewardedAd(); // تحميل إعلان جديد بعد العرض
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          ad.dispose();
          _loadRewardedAd();
        },
      );

      _rewardedAd!.show(
        onUserEarnedReward: (AdWithoutView ad, RewardItem reward) {
          // 🎉 المستخدم شاف الإعلان بالكامل
          widget.onThemeToggle(); // تفعيل الوضع الليلي
          _myBox.put(
            "lastRewardedAdTime",
            DateTime.now(),
          ); // 💾 حفظ تاريخ آخر مشاهدة
          _myBox.put(
            "darkModeUnlocked",
            true,
          ); // 🔓 حفظ إنه فعّل الـDark Mode مرّة واحدة

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("🌙 تم تفعيل الـDark Mode بنجاح!"),
              backgroundColor: Colors.green,
            ),
          );
        },
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("⏳ الإعلان مش جاهز حالياً، حاول بعد شوية."),
          backgroundColor: Colors.orange,
        ),
      );
      _loadRewardedAd();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: _showRewardedAdForDarkMode,
      icon: const Icon(Icons.nightlight_round),
      label: const Text("تفعيل Dark Mode 🎁"),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
    );
  }
}
