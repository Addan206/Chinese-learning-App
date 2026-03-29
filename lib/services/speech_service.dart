import 'dart:async';
import 'package:flutter/services.dart';

/// Speech service — mic input for international devices.
/// On CN ROM devices use Keyboard mode in the practice screen.
class SpeechService {
  static final SpeechService _i = SpeechService._();
  factory SpeechService() => _i;
  SpeechService._();

  static const _ch = MethodChannel('com.example.language_app/native');
  bool _listening = false;
  bool get isListening => _listening;

  Future<void> listen({
    required void Function(String text, bool isFinal) onResult,
    String locale = 'zh-CN',
  }) async {
    if (_listening) return;
    _listening = true;
    try {
      final result = await _ch.invokeMethod<String>(
          'startSTT', {'locale': locale});
      _listening = false;
      onResult(result ?? '', true);
    } catch (e) {
      _listening = false;
      onResult('', true);
    }
  }

  Future<void> stop() async {
    _listening = false;
    try { await _ch.invokeMethod('stopSTT'); } catch (_) {}
  }

  Future<void> cancel() async {
    _listening = false;
    try { await _ch.invokeMethod('cancelSTT'); } catch (_) {}
  }
}
