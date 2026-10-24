import 'dart:async';

import 'package:calendar/app/shared/styles/colors.dart';
import 'package:calendar/app/shared/utils/size_config.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

class QuranRadioWidget extends StatefulWidget {
  const QuranRadioWidget({super.key});

  @override
  State<QuranRadioWidget> createState() => _QuranRadioWidgetState();
}

class _QuranRadioWidgetState extends State<QuranRadioWidget> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  StreamSubscription<PlayerState>? _subscription;

  static const String _radioUrl = 'https://stream.radiojar.com/8s5u5tpdtwzuv';

  bool _isPlaying = false;
  bool _isLoading = false;
  bool _sourceLoaded = false;

  // ===== المؤقت =====
  Timer? _sleepTicker;
  DateTime? _sleepEndTime;
  Duration? _remaining;

  @override
  void initState() {
    super.initState();
    _subscription = _audioPlayer.playerStateStream.listen((state) {
      if (!mounted) return;
      final loading = state.processingState == ProcessingState.loading ||
          state.processingState == ProcessingState.buffering;
      setState(() {
        _isPlaying = state.playing;
        _isLoading = loading;
      });
    });
  }

  Future<void> _togglePlayPause() async {
    try {
      if (_audioPlayer.playing) {
        await _audioPlayer.pause();
        return;
      }

      if (!_sourceLoaded) {
        await _audioPlayer.setAudioSource(
          AudioSource.uri(
            Uri.parse(_radioUrl),
            tag: const MediaItem(
              id: 'radio_quran',
              album: 'اذاعة القران الكريم',
              title: 'اذاعة القران الكريم المصرية',
            ),
          ),
        );
        _sourceLoaded = true;
      }
      await _audioPlayer.play();
    } catch (e) {
      _sourceLoaded = false;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر تشغيل الإذاعة، تأكد من اتصالك بالإنترنت'),
        ),
      );
    }
  }

  // ===================== المؤقت =====================

  void _startSleepTimer(Duration duration) {
    _cancelSleepTimer();
    if (duration == Duration.zero) return;

    _sleepEndTime = DateTime.now().add(duration);
    _remaining = duration;

    _sleepTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      final left = _sleepEndTime!.difference(DateTime.now());
      if (left <= Duration.zero) {
        _onSleepTimerFinished();
      } else if (mounted) {
        setState(() => _remaining = left);
      }
    });

    if (mounted) setState(() {});
  }

  void _cancelSleepTimer() {
    _sleepTicker?.cancel();
    _sleepTicker = null;
    _sleepEndTime = null;
    _remaining = null;
    if (mounted) setState(() {});
  }

  Future<void> _onSleepTimerFinished() async {
    _sleepTicker?.cancel();
    _sleepTicker = null;
    await _audioPlayer.stop();
    await SystemNavigator.pop(); // يغلق التطبيق على أندرويد
  }

  Future<void> _showTimerPicker() async {
    Duration selected = const Duration(minutes: 30);

    await showModalBottomSheet(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 16),
              const Text(
                'إيقاف الإذاعة وإغلاق التطبيق بعد',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Tajawal',
                ),
              ),
              SizedBox(
                height: 180,
                child: CupertinoTimerPicker(
                  mode: CupertinoTimerPickerMode.hm,
                  initialTimerDuration: selected,
                  onTimerDurationChanged: (d) => selected = d,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('إلغاء'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: defaultColor,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _startSleepTimer(selected);
                        },
                        child: const Text('تأكيد'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _format(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes.remainder(60))}:${two(d.inSeconds.remainder(60))}';
  }

  @override
  void dispose() {
    _sleepTicker?.cancel();
    _subscription?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasTimer = _remaining != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'اذاعة القران الكريم',
          style: TextStyle(
            fontSize: SizeConfig.defaultSize! * 3.0,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'مؤقت الإيقاف',
            icon: Icon(hasTimer ? Icons.timer : Icons.timer_outlined),
            onPressed: _showTimerPicker,
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _togglePlayPause,
              icon: _isLoading
                  ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
                  : Icon(_isPlaying ? Icons.pause : Icons.play_arrow),
              label: Text(
                'اذاعة القران الكريم المصرية',
                style: TextStyle(
                  fontSize: SizeConfig.defaultSize! * 2.0,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Tajawal',
                ),
              ),
              style: ElevatedButton.styleFrom(
                padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                backgroundColor: defaultColor,
                foregroundColor: Colors.white,
              ),
            ),
            if (hasTimer) ...[
              const SizedBox(height: 24),
              Text(
                'سيتم الإيقاف بعد ${_format(_remaining!)}',
                style: const TextStyle(fontSize: 16, fontFamily: 'Tajawal'),
              ),
              TextButton.icon(
                onPressed: _cancelSleepTimer,
                icon: const Icon(Icons.close),
                label: const Text('إلغاء المؤقت'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
