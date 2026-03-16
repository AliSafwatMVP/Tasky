import 'package:flutter/material.dart';
import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class PomodoroTimer extends StatefulWidget {
  const PomodoroTimer({super.key});

  @override
  State<PomodoroTimer> createState() => _PomodoroTimerState();
}

class _PomodoroTimerState extends State<PomodoroTimer> {
  // ⏰ إعدادات البومودورو
  int _workDuration = 25;
  int _breakDuration = 5;
  final int _longBreakDuration = 15;
  final int _sessionsBeforeLongBreak = 4;

  // حالة التايمر
  int _currentSession = 1;
  bool _isWorkTime = true;
  bool _isRunning = false;
  int _remainingSeconds = 25 * 60;
  Timer? _timer;

  // صوت
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isSoundPlaying = false;
  Timer? _soundTimer;

  // Interstitial Ad state
  InterstitialAd? _interstitialAd;
  bool _isAdLoaded = false;
  bool _hasShownAdThisWorkSession = false;
  bool _shouldShowAdWhenLoaded = false;

  @override
  void initState() {
    super.initState();
    _resetTimer();
    _loadInterstitialAd();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _soundTimer?.cancel();
    _audioPlayer.dispose();
    _interstitialAd?.dispose();
    super.dispose();
  }

  // ---------- Interstitial Ad logic ----------
  void _loadInterstitialAd() {
    if (_isAdLoaded) return;

    InterstitialAd.load(
      adUnitId: 'ca-app-pub-8065479184063965/7358342422', // Test ID
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (InterstitialAd ad) {
          _interstitialAd = ad;
          _isAdLoaded = true;
          _interstitialAd!.fullScreenContentCallback =
              FullScreenContentCallback(
                onAdDismissedFullScreenContent: (ad) {
                  ad.dispose();
                  _interstitialAd = null;
                  _isAdLoaded = false;
                  _loadInterstitialAd();
                },
                onAdFailedToShowFullScreenContent: (ad, error) {
                  ad.dispose();
                  _interstitialAd = null;
                  _isAdLoaded = false;
                  _loadInterstitialAd();
                },
              );

          if (_shouldShowAdWhenLoaded && !_hasShownAdThisWorkSession) {
            _shouldShowAdWhenLoaded = false;
            _showInterstitialAd();
          }
        },
        onAdFailedToLoad: (LoadAdError error) {
          _isAdLoaded = false;
          _interstitialAd = null;
          Future.delayed(const Duration(seconds: 5), () {
            if (!_isAdLoaded) _loadInterstitialAd();
          });
        },
      ),
    );
  }

  void _showInterstitialAd() {
    if (_isAdLoaded && _interstitialAd != null && !_hasShownAdThisWorkSession) {
      _interstitialAd!.show();
      _hasShownAdThisWorkSession = true;
    } else {
      _shouldShowAdWhenLoaded = true;
      _loadInterstitialAd();
    }
  }

  // ---------- Timer logic ----------
  void _startTimer() {
    setState(() => _isRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_remainingSeconds > 0) {
          _remainingSeconds--;
          if (_remainingSeconds == 10) _playWarningSound();
        } else {
          _timer?.cancel();
          _handleTimerCompletion();
        }
      });
    });
  }

  void _pauseTimer() {
    setState(() => _isRunning = false);
    _timer?.cancel();
  }

  void _resetTimer() {
    _timer?.cancel();
    _stopSound();
    setState(() {
      _isRunning = false;
      _remainingSeconds = _isWorkTime
          ? _workDuration * 60
          : _breakDuration * 60;
    });
  }

  void _handleTimerCompletion() {
    _startRepeatingSound();
    _showCompletionNotification();

    if (_isWorkTime) {
      if (_currentSession % _sessionsBeforeLongBreak == 0) {
        _startBreak(isLongBreak: true);
      } else {
        _startBreak(isLongBreak: false);
      }
    } else {
      _startWorkSession();
    }
  }

  void _startBreak({bool isLongBreak = false}) {
    setState(() {
      _isWorkTime = false;
      _remainingSeconds = isLongBreak
          ? _longBreakDuration * 60
          : _breakDuration * 60;
      _isRunning = false;
    });
  }

  void _startWorkSession() {
    setState(() {
      _isWorkTime = true;
      _currentSession++;
      _remainingSeconds = _workDuration * 60;
      _isRunning = false;
      _hasShownAdThisWorkSession = false;
    });

    // show interstitial at start of work session
    _showInterstitialAd();
  }

  // ---------- Sound helpers ----------
  void _startRepeatingSound() async {
    _stopSound();
    setState(() => _isSoundPlaying = true);
    await _playCurrentSound();
    _soundTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      if (_isSoundPlaying) await _playCurrentSound();
    });
  }

  Future<void> _playCurrentSound() async {
    try {
      if (_isWorkTime) {
        await _audioPlayer.play(AssetSource('sounds/work_complete.mp3'));
      } else {
        await _audioPlayer.play(AssetSource('sounds/break_complete.mp3'));
      }
    } catch (e) {
      print('❌ Error playing sound: $e');
    }
  }

  void _stopSound() {
    _soundTimer?.cancel();
    _audioPlayer.stop();
    setState(() => _isSoundPlaying = false);
  }

  void _playWarningSound() async {
    try {
      await _audioPlayer.play(AssetSource('sounds/warning.mp3'));
    } catch (e) {
      print('❌ Error warning sound: $e');
    }
  }

  void _showCompletionNotification() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              _isWorkTime ? Icons.work : Icons.free_breakfast,
              color: Colors.white,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _isWorkTime
                    ? '🎉 Work session completed!'
                    : '⚡ Break time over!',
              ),
            ),
          ],
        ),
        backgroundColor: _isWorkTime ? Colors.green : Colors.blue,
        duration: const Duration(seconds: 6),
      ),
    );
  }

  // ---------- UI ----------
  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  double _getProgress() {
    final totalSeconds = _isWorkTime ? _workDuration * 60 : _breakDuration * 60;
    return 1 - (_remainingSeconds / totalSeconds);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Pomodoro Timer'),
        backgroundColor: Theme.of(context).primaryColor,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Text(
                'Session $_currentSession/$_sessionsBeforeLongBreak',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              if (_isSoundPlaying)
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.volume_up,
                        color: Colors.orange,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Sound Repeating - Tap to Stop',
                        style: TextStyle(color: Colors.orange),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.stop, color: Colors.orange),
                        onPressed: _stopSound,
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _isWorkTime
                      ? Colors.red.withOpacity(0.12)
                      : Colors.green.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _isWorkTime ? Colors.red : Colors.green,
                  ),
                ),
                child: Text(
                  _isWorkTime ? 'WORK TIME' : 'BREAK TIME',
                  style: TextStyle(
                    color: _isWorkTime ? Colors.red : Colors.green,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 200,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 180,
                      height: 180,
                      child: CircularProgressIndicator(
                        value: _getProgress(),
                        strokeWidth: 8,
                        backgroundColor: Colors.grey[300],
                      ),
                    ),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _formatTime(_remainingSeconds),
                          style: const TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(_isWorkTime ? 'Focus!' : 'Break!'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: _resetTimer,
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isWorkTime ? Colors.red : Colors.green,
                    ),
                    child: IconButton(
                      icon: Icon(
                        _isRunning ? Icons.pause : Icons.play_arrow,
                        color: Colors.white,
                      ),
                      onPressed: _isRunning ? _pauseTimer : _startTimer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                    icon: const Icon(Icons.skip_next),
                    onPressed: _handleTimerCompletion,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Card(
                elevation: 2,
                child: ExpansionTile(
                  title: const Text(
                    'Settings',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  children: [
                    ListTile(
                      title: Text('Work: $_workDuration min'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove),
                            onPressed: () {
                              if (_workDuration > 5) {
                                setState(() => _workDuration--);
                                _resetTimer();
                              }
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.add),
                            onPressed: () {
                              if (_workDuration < 60) {
                                setState(() => _workDuration++);
                                _resetTimer();
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    ListTile(
                      title: Text('Break: $_breakDuration min'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove),
                            onPressed: () {
                              if (_breakDuration > 1) {
                                setState(() => _breakDuration--);
                                _resetTimer();
                              }
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.add),
                            onPressed: () {
                              if (_breakDuration < 30) {
                                setState(() => _breakDuration++);
                                _resetTimer();
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
