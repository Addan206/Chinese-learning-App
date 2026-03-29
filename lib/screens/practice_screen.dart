import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';
import '../services/tts_service.dart';
import '../services/speech_service.dart';
import '../services/pronunciation_service.dart';
import '../models/chinese_data.dart';

class PracticeScreen extends StatefulWidget {
  const PracticeScreen({super.key});
  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen>
    with TickerProviderStateMixin {
  final _tts    = TtsService();
  final _speech = SpeechService();
  final _scorer = PronunciationService();

  // Input mode: 'mic' uses SpeechService, 'keyboard' uses TextField + keyboard mic
  // Keyboard mode works on EVERY device including OPPO CN with no Google
  static const _modeMic      = 'mic';
  static const _modeKeyboard = 'keyboard';
  String _inputMode = _modeMic;

  int _idx       = 0;
  bool _listening = false;
  bool _ttsPlay   = false;
  String _spoken  = '';
  ScoreResult? _result;
  int _attempts   = 0;

  // Keyboard input
  final _textCtrl = TextEditingController();
  final _focusNode = FocusNode();

  late AnimationController _micAnim;
  late AnimationController _resAnim;
  late Animation<double> _resFade;
  late Animation<Offset> _resSlide;

  ChinesePhrase get _cur => ChineseData.phrases[_idx];

  @override
  void initState() {
    super.initState();
    _micAnim = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 700));
    _resAnim = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 400));
    _resFade  = Tween<double>(begin: 0, end: 1)
        .animate(CurvedAnimation(parent: _resAnim, curve: Curves.easeOut));
    _resSlide = Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero)
        .animate(CurvedAnimation(parent: _resAnim, curve: Curves.easeOutCubic));
    _tts.onStart = () { if (mounted) setState(() => _ttsPlay = true); };
    _tts.onDone  = () { if (mounted) setState(() => _ttsPlay = false); };
  }

  @override
  void dispose() {
    _micAnim.dispose();
    _resAnim.dispose();
    _textCtrl.dispose();
    _focusNode.dispose();
    _tts.stop();
    _speech.cancel();
    super.dispose();
  }

  // ── Navigation ────────────────────────────────────────────────
  void _next() {
    setState(() {
      _idx = (_idx + 1) % ChineseData.phrases.length;
      _reset();
    });
  }

  void _prev() {
    setState(() {
      _idx = (_idx - 1 + ChineseData.phrases.length) % ChineseData.phrases.length;
      _reset();
    });
  }

  void _reset() {
    _result = null; _spoken = ''; _attempts = 0;
    _textCtrl.clear();
    _resAnim.reset();
    _listening = false;
    _micAnim.stop(); _micAnim.reset();
  }

  // ── Scoring ───────────────────────────────────────────────────
  void _scoreSpoken(String text) {
    if (text.trim().isEmpty) return;
    final r = _scorer.evaluate(
        target: _cur.chinese, spoken: text, pinyin: _cur.pinyin);
    if (!mounted) return;
    setState(() { _spoken = text; _result = r; _attempts++; });
    _resAnim.forward(from: 0);
    if (!r.passed) {
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) _tts.speak(_cur.chinese, rate: 0.35);
      });
    }
  }

  // ── Mic mode ──────────────────────────────────────────────────
  Future<void> _startMic() async {
    if (_listening) { _stopMic(); return; }
    setState(() { _listening = true; _spoken = ''; _result = null; _attempts++; });
    _micAnim.repeat(reverse: true);
    await _speech.listen(
      onResult: (text, isFinal) {
        if (!mounted) return;
        if (text.isNotEmpty) setState(() => _spoken = text);
        if (isFinal) _stopMic(score: true);
      },
    );
  }

  Future<void> _stopMic({bool score = false}) async {
    await _speech.stop();
    _micAnim.stop(); _micAnim.reset();
    if (!mounted) return;
    setState(() => _listening = false);
    if (score && _spoken.trim().isNotEmpty) {
      _scoreSpoken(_spoken);
    } else if (score) {
      // Mic returned nothing — silently switch to keyboard mode
      setState(() => _inputMode = _modeKeyboard);
      _showMicFailedSnack();
    }
  }

  void _showMicFailedSnack() {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(
        '麦克风未检测到语音，已切换到键盘模式 🎹\n'
        'Mic unavailable — switched to keyboard mode',
        style: GoogleFonts.dmSans(fontSize: 12),
      ),
      backgroundColor: C.cardHi,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      action: SnackBarAction(
        label: 'Try Mic Again',
        textColor: C.gold,
        onPressed: () => setState(() => _inputMode = _modeMic),
      ),
    ));
  }

  // ── Build ─────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final hPad = w > 600 ? 40.0 : 20.0;

    return Scaffold(
      backgroundColor: C.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent, elevation: 0, centerTitle: true,
        automaticallyImplyLeading: false,
        title: Text('Pronunciation Coach', style: GoogleFonts.dmSans(
            fontSize: 17, fontWeight: FontWeight.w700, color: C.t1)),
        actions: [
          // Mode toggle
          GestureDetector(
            onTap: () => setState(() {
              _inputMode = _inputMode == _modeMic ? _modeKeyboard : _modeMic;
              _listening = false; _micAnim.stop(); _micAnim.reset();
              _speech.cancel();
            }),
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _inputMode == _modeKeyboard ? C.blueDim : C.goldDim,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: _inputMode == _modeKeyboard
                        ? C.blue.withOpacity(0.5) : C.gold.withOpacity(0.5)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(
                  _inputMode == _modeKeyboard
                      ? Icons.keyboard_rounded : Icons.mic_rounded,
                  size: 13,
                  color: _inputMode == _modeKeyboard ? C.blue : C.gold,
                ),
                const SizedBox(width: 4),
                Text(
                  _inputMode == _modeKeyboard ? 'Keyboard' : 'Mic',
                  style: GoogleFonts.dmSans(
                    fontSize: 11, fontWeight: FontWeight.w700,
                    color: _inputMode == _modeKeyboard ? C.blue : C.gold,
                  ),
                ),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(child: Text(
              '${_idx + 1}/${ChineseData.phrases.length}',
              style: GoogleFonts.dmSans(fontSize: 12, color: C.t2),
            )),
          ),
        ],
      ),
      body: Column(children: [
        _progressBar(),
        Expanded(child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 30),
          child: Column(children: [
            _phraseCard(),
            const SizedBox(height: 20),
            // Input section switches based on mode
            _inputMode == _modeMic ? _micSection() : _keyboardSection(),
            if (_result != null) ...[
              const SizedBox(height: 20),
              FadeTransition(opacity: _resFade,
                  child: SlideTransition(position: _resSlide,
                      child: _resultCard(_result!))),
            ],
            if (_cur.similar.isNotEmpty) ...[
              const SizedBox(height: 20),
              _similarWords(),
            ],
            const SizedBox(height: 22),
            _navRow(),
          ]),
        )),
      ]),
    );
  }

  // ── Widgets ───────────────────────────────────────────────────
  Widget _progressBar() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: ClipRRect(borderRadius: BorderRadius.circular(4),
      child: LinearProgressIndicator(
        value: (_idx + 1) / ChineseData.phrases.length,
        backgroundColor: C.border,
        valueColor: const AlwaysStoppedAnimation(C.gold), minHeight: 3,
      ),
    ),
  );

  Widget _phraseCard() => Container(
    width: double.infinity, padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(color: C.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: C.border)),
    child: Column(children: [
      _catChip(_cur.category),
      const SizedBox(height: 18),
      Text(_cur.chinese, style: GoogleFonts.notoSerifSc(
          fontSize: 52, fontWeight: FontWeight.w700, color: C.t1, height: 1.1)),
      const SizedBox(height: 10),
      Text(_cur.pinyin, style: GoogleFonts.dmSans(
          fontSize: 20, color: C.goldLt, fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w500, letterSpacing: 0.5)),
      const SizedBox(height: 5),
      Text(_cur.english, style: GoogleFonts.dmSans(fontSize: 14, color: C.t2)),
      const SizedBox(height: 18),
      _hearRow(),
    ]),
  );

  Widget _catChip(String cat) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: C.border, borderRadius: BorderRadius.circular(8)),
    child: Text(cat.toUpperCase(), style: GoogleFonts.dmSans(
        fontSize: 9, color: C.t3, fontWeight: FontWeight.w700, letterSpacing: 1.5)),
  );

  Widget _hearRow() => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
    GestureDetector(
      onTap: () => _ttsPlay ? _tts.stop() : _tts.speak(_cur.chinese, rate: 0.42),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: _ttsPlay ? C.gold : C.goldDim,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: C.gold.withOpacity(0.4)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(_ttsPlay ? Icons.stop_rounded : Icons.volume_up_rounded,
              color: _ttsPlay ? C.bg : C.gold, size: 16),
          const SizedBox(width: 6),
          Text(_ttsPlay ? 'Stop' : 'Hear', style: GoogleFonts.dmSans(
              fontSize: 13, color: _ttsPlay ? C.bg : C.goldLt,
              fontWeight: FontWeight.w600)),
        ]),
      ),
    ),
    const SizedBox(width: 10),
    GestureDetector(
      onTap: () => _tts.speakSlow(_cur.chinese),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(color: C.blueDim,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: C.blue.withOpacity(0.4))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.slow_motion_video_rounded, color: C.blue, size: 16),
          const SizedBox(width: 6),
          Text('Slow', style: GoogleFonts.dmSans(
              fontSize: 13, color: C.blue, fontWeight: FontWeight.w600)),
        ]),
      ),
    ),
  ]);

  // ── MIC section ───────────────────────────────────────────────
  Widget _micSection() => Column(children: [
    // Mode hint
    Container(
      width: double.infinity, padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(color: C.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: C.border)),
      child: Row(children: [
        const Icon(Icons.info_outline_rounded, color: C.blue, size: 14),
        const SizedBox(width: 8),
        Expanded(child: Text(
          'Using microphone mode. If mic doesn\'t work on your device, '
          'tap "Keyboard" in the top-right corner.',
          style: GoogleFonts.dmSans(fontSize: 11, color: C.t2, height: 1.5),
        )),
      ]),
    ),
    Text(_listening ? 'Listening... speak now!' : 'Tap mic to speak',
        style: GoogleFonts.dmSans(fontSize: 14,
            color: _listening ? C.green : C.t2, fontWeight: FontWeight.w500)),
    const SizedBox(height: 14),
    if (_listening && _spoken.isNotEmpty) ...[
      Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(color: C.greenDim,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: C.green.withOpacity(0.3))),
        child: Text('"$_spoken"', style: GoogleFonts.notoSerifSc(
            fontSize: 18, color: C.t1), textAlign: TextAlign.center),
      ),
    ],
    AnimatedBuilder(
      animation: _micAnim,
      builder: (_, __) => GestureDetector(
        onTap: _startMic,
        child: Container(
          width: 80, height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _listening ? C.greenDim : C.cardHi,
            border: Border.all(color: _listening ? C.green : C.border, width: 2),
            boxShadow: _listening ? [BoxShadow(
              color: C.green.withOpacity(0.1 + _micAnim.value * 0.25),
              blurRadius: 18 + _micAnim.value * 18,
              spreadRadius: _micAnim.value * 5,
            )] : [],
          ),
          child: Icon(_listening ? Icons.stop_rounded : Icons.mic_rounded,
              color: _listening ? C.green : C.t2, size: 32),
        ),
      ),
    ),
  ]);

  // ── KEYBOARD section ──────────────────────────────────────────
  // Works on ALL devices including OPPO China ROM.
  // The Chinese keyboard's built-in mic button does local STT —
  // no Google, no server, no SDK needed.
  Widget _keyboardSection() => Column(children: [
    // Instruction banner
    Container(
      width: double.infinity, padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: C.blueDim, borderRadius: BorderRadius.circular(14),
        border: Border.all(color: C.blue.withOpacity(0.3)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.keyboard_voice_rounded, color: C.blue, size: 16),
          const SizedBox(width: 8),
          Text('Keyboard Voice Mode', style: GoogleFonts.dmSans(
              fontSize: 13, fontWeight: FontWeight.w700, color: C.blue)),
        ]),
        const SizedBox(height: 8),
        Text(
          '1. Tap the text box below to open your keyboard\n'
          '2. Press the 🎤 mic button on your keyboard\n'
          '3. Say the phrase in Chinese\n'
          '4. Text appears → tap "Score" to check pronunciation',
          style: GoogleFonts.dmSans(fontSize: 12, color: C.t2, height: 1.7),
        ),
        const SizedBox(height: 8),
        Text(
          '适用所有设备 ✓  无需Google ✓  OPPO/华为/小米均可使用 ✓',
          style: GoogleFonts.dmSans(fontSize: 10, color: C.blue.withOpacity(0.8)),
        ),
      ]),
    ),
    const SizedBox(height: 14),

    // Target phrase reminder
    Container(
      width: double.infinity, padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: C.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: C.border)),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Say this:', style: GoogleFonts.dmSans(
              fontSize: 11, color: C.t3, letterSpacing: 0.8)),
          const SizedBox(height: 4),
          Text(_cur.chinese, style: GoogleFonts.notoSerifSc(
              fontSize: 28, color: C.t1, fontWeight: FontWeight.w700)),
          Text(_cur.pinyin, style: GoogleFonts.dmSans(
              fontSize: 13, color: C.goldLt, fontStyle: FontStyle.italic)),
        ])),
        GestureDetector(
          onTap: () => _tts.speak(_cur.chinese, rate: 0.38),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: C.goldDim, borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.volume_up_rounded, color: C.gold, size: 20),
          ),
        ),
      ]),
    ),
    const SizedBox(height: 12),

    // Text input field
    // Using keyboardType: TextInputType.text with TextInputAction.done
    // On Chinese keyboards, the user sees a mic button they can use for voice input.
    // This is handled entirely by the keyboard app (Sogou, Baidu, OPPO keyboard, etc.)
    // and works without ANY internet or Google dependency.
    Container(
      decoration: BoxDecoration(
        color: C.card, borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _focusNode.hasFocus
            ? C.gold.withOpacity(0.6) : C.border),
      ),
      child: Row(children: [
        Expanded(
          child: TextField(
            controller: _textCtrl,
            focusNode: _focusNode,
            style: GoogleFonts.notoSerifSc(
                fontSize: 22, color: C.t1, fontWeight: FontWeight.w600),
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              hintText: '点击此处输入中文…',
              hintStyle: GoogleFonts.notoSerifSc(
                  fontSize: 18, color: C.t3),
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 14),
              border: InputBorder.none,
            ),
            onChanged: (v) => setState(() {}),
            onSubmitted: (v) {
              if (v.trim().isNotEmpty) _scoreSpoken(v.trim());
            },
          ),
        ),
        // Clear button
        if (_textCtrl.text.isNotEmpty)
          GestureDetector(
            onTap: () { _textCtrl.clear(); setState(() {}); },
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Icon(Icons.clear_rounded, color: C.t3, size: 18),
            ),
          ),
      ]),
    ),
    const SizedBox(height: 10),

    // Score button
    SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _textCtrl.text.trim().isEmpty
            ? null
            : () => _scoreSpoken(_textCtrl.text.trim()),
        icon: const Icon(Icons.analytics_rounded, size: 18),
        label: Text('Score Pronunciation', style: GoogleFonts.dmSans(
            fontSize: 15, fontWeight: FontWeight.w700)),
        style: ElevatedButton.styleFrom(
          backgroundColor: C.gold, foregroundColor: C.bg,
          disabledBackgroundColor: C.border,
          disabledForegroundColor: C.t3,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    ),
    const SizedBox(height: 8),
    Text(
      '💡 Tap the text box → use your keyboard\'s 🎤 mic button for voice input',
      style: GoogleFonts.dmSans(fontSize: 11, color: C.t3, height: 1.5),
      textAlign: TextAlign.center,
    ),
  ]);

  // ── Result card ───────────────────────────────────────────────
  Widget _resultCard(ScoreResult r) {
    final col = _gradeColor(r.grade);
    return Container(
      width: double.infinity, padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: C.card, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: col.withOpacity(0.35)),
        boxShadow: [BoxShadow(color: col.withOpacity(0.08),
            blurRadius: 20, offset: const Offset(0, 4))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Grade row
        Row(children: [
          Container(width: 56, height: 56,
              decoration: BoxDecoration(color: col.withOpacity(0.15),
                  shape: BoxShape.circle),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(r.gradeLabel, style: GoogleFonts.dmSans(
                    fontSize: 22, fontWeight: FontWeight.w900, color: col)),
                Text(r.gradeEmoji, style: const TextStyle(fontSize: 12)),
              ])),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${r.percentage}% accuracy', style: GoogleFonts.dmSans(
                fontSize: 17, fontWeight: FontWeight.w800, color: C.t1)),
            const SizedBox(height: 6),
            ClipRRect(borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(value: r.score,
                  backgroundColor: C.border,
                  valueColor: AlwaysStoppedAnimation(col), minHeight: 6)),
          ])),
        ]),

        const SizedBox(height: 14),

        // Character breakdown
        if (r.charResults.isNotEmpty) ...[
          Text('Character breakdown:', style: GoogleFonts.dmSans(
              fontSize: 11, color: C.t3, letterSpacing: 0.8)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8,
            children: r.charResults.map((c) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: c.correct ? C.greenDim : C.redDim,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: c.correct
                    ? C.green.withOpacity(0.4) : C.red.withOpacity(0.4)),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(c.expected, style: GoogleFonts.notoSerifSc(
                    fontSize: 18, color: C.t1, fontWeight: FontWeight.w700)),
                Icon(c.correct ? Icons.check_rounded : Icons.close_rounded,
                    color: c.correct ? C.green : C.red, size: 12),
              ]),
            )).toList()),
          const SizedBox(height: 14),
        ],

        // You said
        if (r.spokenText.isNotEmpty) ...[
          Text('You entered:', style: GoogleFonts.dmSans(
              fontSize: 11, color: C.t3, letterSpacing: 0.8)),
          const SizedBox(height: 4),
          Text('"${r.spokenText}"', style: GoogleFonts.notoSerifSc(
              fontSize: 18, color: C.t2, fontStyle: FontStyle.italic)),
          const SizedBox(height: 12),
        ],

        // Tone accuracy
        if (r.toneFeedback.isNotEmpty) ...[
          Text('Tone accuracy:', style: GoogleFonts.dmSans(
              fontSize: 11, color: C.t3, letterSpacing: 0.8)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8,
            children: r.toneFeedback.map((tf) {
              final tc = tf.correct ? C.green : C.red;
              final shapes = ['→', '↗', '↘↗', '↘', '·'];
              final shape = tf.expectedTone >= 1 && tf.expectedTone <= 4
                  ? shapes[tf.expectedTone - 1] : '·';
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                    color: tf.correct ? C.greenDim : C.redDim,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: tc.withOpacity(0.45))),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(tf.syllable, style: GoogleFonts.dmSans(
                      fontSize: 13, fontWeight: FontWeight.w700, color: C.t1)),
                  const SizedBox(height: 2),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('T${tf.expectedTone}$shape',
                        style: GoogleFonts.dmSans(
                            fontSize: 10, color: tc, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 3),
                    Icon(tf.correct ? Icons.check_rounded : Icons.close_rounded,
                        color: tc, size: 11),
                  ]),
                ]),
              );
            }).toList()),
          if (r.hasToneError) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity, padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: C.redDim,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: C.red.withOpacity(0.3))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.music_note_rounded, color: C.red, size: 14),
                  const SizedBox(width: 6),
                  Text('Tone guide:', style: GoogleFonts.dmSans(
                      fontSize: 12, fontWeight: FontWeight.w700, color: C.red)),
                ]),
                const SizedBox(height: 6),
                ...r.toneFeedback.where((t) => !t.correct).map((tf) {
                  final shapes = [
                    '→ high flat', '↗ rising',
                    '↘↗ dip then rise', '↘ falling'
                  ];
                  final expShape = tf.expectedTone >= 1 && tf.expectedTone <= 4
                      ? shapes[tf.expectedTone - 1] : '';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '• "${tf.syllable}": Tone ${tf.expectedTone} ($expShape)',
                      style: GoogleFonts.dmSans(
                          fontSize: 11, color: C.t2, height: 1.5)),
                  );
                }),
              ]),
            ),
          ],
          const SizedBox(height: 14),
        ],

        // Feedback
        Container(
          width: double.infinity, padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(color: col.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.feedbackZh, style: GoogleFonts.notoSerifSc(
                fontSize: 14, color: C.t1, height: 1.6)),
            const SizedBox(height: 5),
            Text(r.feedbackEn, style: GoogleFonts.dmSans(
                fontSize: 12, color: C.t2, height: 1.5)),
            const SizedBox(height: 8),
            const Divider(color: Colors.white12, height: 1),
            const SizedBox(height: 8),
            Text('💡 ${r.tipEn}', style: GoogleFonts.dmSans(
                fontSize: 11, color: C.t2, fontStyle: FontStyle.italic)),
          ]),
        ),

        // Try again / hear correct
        if (!r.passed) ...[
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: GestureDetector(
              onTap: () => _tts.speak(r.targetChinese, rate: 0.35),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(color: C.goldDim,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: C.gold.withOpacity(0.4))),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.volume_up_rounded, color: C.gold, size: 16),
                  const SizedBox(width: 6),
                  Text('Hear correct', style: GoogleFonts.dmSans(
                      fontSize: 12, color: C.goldLt, fontWeight: FontWeight.w700)),
                ]),
              ),
            )),
            const SizedBox(width: 10),
            Expanded(child: GestureDetector(
              onTap: () {
                setState(() { _result = null; _spoken = ''; _textCtrl.clear(); });
                if (_inputMode == _modeKeyboard) {
                  Future.delayed(const Duration(milliseconds: 200),
                      () => _focusNode.requestFocus());
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(color: C.greenDim,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: C.green.withOpacity(0.4))),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.refresh_rounded, color: C.green, size: 16),
                  const SizedBox(width: 6),
                  Text('Try again', style: GoogleFonts.dmSans(
                      fontSize: 12, color: C.green, fontWeight: FontWeight.w700)),
                ]),
              ),
            )),
          ]),
        ],
      ]),
    );
  }

  Widget _similarWords() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Similar words to practice:', style: GoogleFonts.dmSans(
          fontSize: 13, fontWeight: FontWeight.w700, color: C.t1)),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8,
        children: _cur.similar.map((s) {
          final py = ChineseData.pinyinMap[s] ?? s;
          return GestureDetector(
            onTap: () => _tts.speak(s, rate: 0.4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: C.cardHi,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: C.border)),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(s, style: GoogleFonts.notoSerifSc(
                    fontSize: 16, color: C.t1, fontWeight: FontWeight.w600)),
                Text(py, style: GoogleFonts.dmSans(
                    fontSize: 10, color: C.goldLt, fontStyle: FontStyle.italic)),
              ]),
            ),
          );
        }).toList()),
    ],
  );

  Widget _navRow() => Row(children: [
    Expanded(child: OutlinedButton.icon(
      onPressed: _prev,
      icon: const Icon(Icons.arrow_back_rounded, size: 15),
      label: Text('Previous', style: GoogleFonts.dmSans(fontWeight: FontWeight.w600)),
      style: OutlinedButton.styleFrom(
        foregroundColor: C.t2, side: const BorderSide(color: C.border),
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    )),
    const SizedBox(width: 12),
    Expanded(child: ElevatedButton.icon(
      onPressed: _next,
      icon: const Icon(Icons.arrow_forward_rounded, size: 15),
      label: Text('Next', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700)),
      style: ElevatedButton.styleFrom(
        backgroundColor: C.gold, foregroundColor: C.bg, elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    )),
  ]);

  Color _gradeColor(Grade g) {
    switch (g) {
      case Grade.s: return const Color(0xFFFFD700);
      case Grade.a: return C.green;
      case Grade.b: return C.blue;
      case Grade.c: return const Color(0xFFE8A838);
      case Grade.d: return C.red;
      case Grade.f: return C.red;
    }
  }
}
