import 'dart:async';
import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  static final TtsService _i = TtsService._();
  factory TtsService() => _i;
  TtsService._();

  final FlutterTts _tts = FlutterTts();
  bool _initialised = false;
  bool isPlaying = false;

  // Active completer for the current speak call
  Completer<void>? _completer;

  void Function()? onStart;
  void Function()? onDone;

  // Pitch/rate per tone — maximally different so every engine sounds distinct
  static const _toneParams = <int, List<double>>{
    1: [1.8, 0.55],  // Tone 1 ā — very high, slow (sustain the peak)
    2: [1.2, 0.70],  // Tone 2 á — medium-high, medium
    3: [0.5, 0.48],  // Tone 3 ǎ — very low, very slow (dramatic dip)
    4: [1.7, 1.05],  // Tone 4 à — high + fast (brain hears the fall)
    0: [1.0, 0.85],  // Neutral  — normal
  };

  // ── One-time init ─────────────────────────────────────────────
  // Sets up the single FlutterTts instance with handlers that resolve
  // the active completer. This pattern is the only correct way to await
  // TTS completion — flutter_tts.speak() returns before audio plays.
  Future<void> _ensureInit() async {
    if (_initialised) return;
    _initialised = true;

    // Language: zh-CN works on international ROM.
    // On Chinese ROM without Google, setLanguage may fail silently —
    // we try both and the engine uses whatever it supports.
    await _tts.setLanguage('zh-CN');
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
    await _tts.setSpeechRate(0.5);

    // Handlers — set ONCE and never again.
    // Resetting handlers per-speak call (the old pattern) caused
    // silent failures on OPPO/Huawei CN ROM engines.
    _tts.setStartHandler(() {
      isPlaying = true;
      onStart?.call();
    });

    _tts.setCompletionHandler(() {
      isPlaying = false;
      onDone?.call();
      _completer?.complete();
      _completer = null;
    });

    _tts.setCancelHandler(() {
      isPlaying = false;
      onDone?.call();
      _completer?.complete();
      _completer = null;
    });

    _tts.setErrorHandler((msg) {
      isPlaying = false;
      onDone?.call();
      _completer?.complete();
      _completer = null;
    });
  }

  // ── Core speak with await ────────────────────────────────────
  // Sets pitch/rate, creates a completer, calls speak(), then awaits.
  // The completion handler above resolves the completer when audio ends.
  Future<void> _speak(String text,
      {double pitch = 1.0, double rate = 0.5}) async {
    await _ensureInit();
    await _tts.stop();

    await _tts.setPitch(pitch);
    await _tts.setSpeechRate(rate);

    _completer = Completer<void>();
    await _tts.speak(text);

    // Wait for completion — timeout after 10s to prevent hangs
    await _completer!.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () {
        _completer?.complete();
        _completer = null;
      },
    );
  }

  // ── Public API ────────────────────────────────────────────────

  /// Normal speech — phrases, words. No pitch variation.
  Future<void> speak(String text, {double rate = 0.5}) async {
    await _speak(text, pitch: 1.0, rate: rate);
  }

  /// Tone demo — plays text with pitch/rate tuned to the given tone.
  /// toneNumber: 1, 2, 3, 4 or 0 for neutral.
  Future<void> speakWithTone(String text, int toneNumber) async {
    final p = _toneParams[toneNumber] ?? _toneParams[0]!;
    await _speak(text, pitch: p[0], rate: p[1]);
  }

  /// Slow character-by-character — helps learners hear each tone.
  Future<void> speakSlow(String text) async {
    await _ensureInit();
    final chars = text.split('').where((c) {
      final code = c.codeUnitAt(0);
      return code >= 0x4E00 && code <= 0x9FFF;
    }).toList();

    for (final ch in chars) {
      if (!isPlaying && chars.indexOf(ch) > 0) break;
      await _speak(ch, pitch: 1.0, rate: 0.42);
      await Future.delayed(const Duration(milliseconds: 250));
    }
  }

  /// Stop all playback.
  Future<void> stop() async {
    _completer?.complete();
    _completer = null;
    isPlaying = false;
    try { await _tts.stop(); } catch (_) {}
  }
}
