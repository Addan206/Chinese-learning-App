import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';
import '../services/tts_service.dart';
import '../services/pinyin_util.dart';
import '../models/chinese_data.dart';

class TtsScreen extends StatefulWidget {
  const TtsScreen({super.key});
  @override
  State<TtsScreen> createState() => _TtsScreenState();
}

class _TtsScreenState extends State<TtsScreen>
    with SingleTickerProviderStateMixin {
  final _tts = TtsService();
  final _ctrl = TextEditingController();
  bool _playing = false;
  double _speed = 0.42;
  String _livePinyin = '';
  List<String> _suggestions = [];

  late AnimationController _pulse;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.08)
        .animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut));
    _tts.onStart = () { if (mounted) setState(() => _playing = true); _pulse.repeat(reverse: true); };
    _tts.onDone  = () { if (mounted) setState(() => _playing = false); _pulse.stop(); _pulse.reset(); };
  }

  @override
  void dispose() {
    _pulse.dispose();
    _ctrl.dispose();
    _tts.stop();
    super.dispose();
  }

  void _onTextChanged(String val) {
    // Live pinyin
    final pinyin = val.trim().isEmpty ? '' : PinyinUtil.format(val.trim());
    // Suggestions from phrase library
    final sug = <String>[];
    if (val.trim().isNotEmpty) {
      for (final p in ChineseData.phrases) {
        if (p.chinese.contains(val.trim()) && p.chinese != val.trim()) {
          sug.add(p.chinese);
        }
        for (final s in p.similar) {
          if (s.contains(val.trim()) && !sug.contains(s)) sug.add(s);
        }
      }
    }
    setState(() {
      _livePinyin = pinyin;
      _suggestions = sug.take(5).toList();
    });
  }

  Future<void> _toggle() async {
    if (_playing) { await _tts.stop(); return; }
    final t = _ctrl.text.trim();
    if (t.isEmpty) { _snack('Please enter Chinese text'); return; }
    await _tts.speak(t, rate: _speed);
  }

  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(m, style: GoogleFonts.dmSans()),
      backgroundColor: C.cardHi, behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      duration: const Duration(seconds: 2)),
  );

  String get _speedLabel {
    if (_speed <= 0.3) return 'Very Slow';
    if (_speed <= 0.45) return 'Slow';
    if (_speed <= 0.65) return 'Normal';
    return 'Fast';
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final hPad = w > 600 ? 40.0 : 20.0;

    return Scaffold(
      backgroundColor: C.bg,
      appBar: _appBar('Text to Speech'),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _inputSection(),
              // Live pinyin display
              if (_livePinyin.isNotEmpty) ...[
                const SizedBox(height: 12),
                _pinyinDisplay(),
              ],
              // Suggestions
              if (_suggestions.isNotEmpty) ...[
                const SizedBox(height: 12),
                _suggestionsRow(),
              ],
              const SizedBox(height: 20),
              _speedCard(),
              const SizedBox(height: 28),
              _playBtn(),
              const SizedBox(height: 32),
              _sectionTitle('Quick Phrases'),
              const SizedBox(height: 12),
              ..._quickPhrases(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _inputSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(children: [
        Text('Enter Chinese Text', style: GoogleFonts.dmSans(
            fontSize: 14, fontWeight: FontWeight.w700, color: C.t1)),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(color: C.goldDim,
              borderRadius: BorderRadius.circular(6)),
          child: Text('中文', style: GoogleFonts.notoSerifSc(
              fontSize: 11, color: C.goldLt, fontWeight: FontWeight.w700)),
        ),
      ]),
      const SizedBox(height: 10),
      Container(
        decoration: BoxDecoration(color: C.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: C.border)),
        child: TextField(
          controller: _ctrl,
          maxLines: 4, minLines: 3,
          style: GoogleFonts.notoSerifSc(
              fontSize: 24, color: C.t1, height: 1.5),
          decoration: InputDecoration(
            hintText: '在这里输入中文...',
            hintStyle: GoogleFonts.notoSerifSc(fontSize: 18, color: C.t3),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.all(16),
            suffixIcon: _ctrl.text.isNotEmpty
                ? IconButton(
                icon: const Icon(Icons.clear_rounded, color: C.t3, size: 18),
                onPressed: () {
                  _ctrl.clear();
                  setState(() { _livePinyin = ''; _suggestions = []; });
                })
                : null,
          ),
          onChanged: _onTextChanged,
        ),
      ),
    ],
  );

  Widget _pinyinDisplay() => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color: C.goldDim,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: C.gold.withOpacity(0.25)),
    ),
    child: Row(children: [
      const Icon(Icons.translate_rounded, color: C.gold, size: 16),
      const SizedBox(width: 10),
      Expanded(child: Text(_livePinyin, style: GoogleFonts.dmSans(
          fontSize: 16, color: C.goldLt, fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w500))),
    ]),
  );

  Widget _suggestionsRow() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Similar words:', style: GoogleFonts.dmSans(
          fontSize: 12, color: C.t2, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8,
        children: _suggestions.map((s) {
          final py = ChineseData.pinyinMap[s] ?? PinyinUtil.format(s);
          return GestureDetector(
            onTap: () {
              _ctrl.text = s;
              _onTextChanged(s);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: C.cardHi,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: C.border),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(s, style: GoogleFonts.notoSerifSc(
                      fontSize: 14, color: C.t1, fontWeight: FontWeight.w600)),
                  Text(py, style: GoogleFonts.dmSans(
                      fontSize: 10, color: C.goldLt,
                      fontStyle: FontStyle.italic)),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    ],
  );

  Widget _speedCard() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: C.card,
        borderRadius: BorderRadius.circular(14), border: Border.all(color: C.border)),
    child: Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text('Speech Speed', style: GoogleFonts.dmSans(
            fontSize: 13, fontWeight: FontWeight.w600, color: C.t1)),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(color: C.goldDim,
              borderRadius: BorderRadius.circular(8)),
          child: Text(_speedLabel, style: GoogleFonts.dmSans(
              fontSize: 11, color: C.goldLt, fontWeight: FontWeight.w700)),
        ),
      ]),
      SliderTheme(
        data: SliderTheme.of(context).copyWith(
          activeTrackColor: C.gold, inactiveTrackColor: C.border,
          thumbColor: C.gold, overlayColor: C.goldDim,
          trackHeight: 3,
          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
        ),
        child: Slider(
          value: _speed, min: 0.2, max: 0.9, divisions: 7,
          onChanged: (v) => setState(() => _speed = v),
        ),
      ),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text('Very Slow', style: GoogleFonts.dmSans(fontSize: 10, color: C.t3)),
        Text('Fast', style: GoogleFonts.dmSans(fontSize: 10, color: C.t3)),
      ]),
    ]),
  );

  Widget _playBtn() => Center(
    child: AnimatedBuilder(
      animation: _pulseAnim,
      builder: (_, __) => Transform.scale(
        scale: _playing ? _pulseAnim.value : 1.0,
        child: GestureDetector(
          onTap: _toggle,
          child: Container(
            width: 84, height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle, color: C.gold,
              boxShadow: [BoxShadow(
                color: C.gold.withOpacity(_playing ? 0.5 : 0.25),
                blurRadius: _playing ? 30 : 14,
                spreadRadius: _playing ? 4 : 0,
              )],
            ),
            child: Icon(
              _playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
              color: C.bg, size: 38,
            ),
          ),
        ),
      ),
    ),
  );

  List<Widget> _quickPhrases() {
    final quick = ChineseData.phrases.take(5).toList();
    return quick.map((p) => _QuickTile(
      phrase: p,
      onTap: () { _ctrl.text = p.chinese; _onTextChanged(p.chinese); },
      onPlay: () => _tts.speak(p.chinese, rate: _speed),
    )).toList();
  }

  Widget _sectionTitle(String t) => Text(t, style: GoogleFonts.dmSans(
      fontSize: 14, fontWeight: FontWeight.w700, color: C.t1));
}

class _QuickTile extends StatelessWidget {
  final ChinesePhrase phrase;
  final VoidCallback onTap;
  final VoidCallback onPlay;
  const _QuickTile({required this.phrase, required this.onTap, required this.onPlay});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: C.card,
          borderRadius: BorderRadius.circular(12), border: Border.all(color: C.border)),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(phrase.chinese, style: GoogleFonts.notoSerifSc(
              fontSize: 18, color: C.t1, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(phrase.pinyin, style: GoogleFonts.dmSans(
              fontSize: 12, color: C.goldLt, fontStyle: FontStyle.italic)),
          Text(phrase.english, style: GoogleFonts.dmSans(fontSize: 11, color: C.t2)),
        ])),
        GestureDetector(
          onTap: onPlay,
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: C.goldDim,
                borderRadius: BorderRadius.circular(9)),
            child: const Icon(Icons.volume_up_rounded, color: C.gold, size: 18),
          ),
        ),
      ]),
    ),
  );
}

AppBar _appBar(String title) => AppBar(
  backgroundColor: Colors.transparent, elevation: 0, centerTitle: true,
  automaticallyImplyLeading: false,
  title: Text(title, style: GoogleFonts.dmSans(
      fontSize: 17, fontWeight: FontWeight.w700, color: C.t1)),
);
