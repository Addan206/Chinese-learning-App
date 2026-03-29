import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';
import '../services/tts_service.dart';
import '../models/chinese_data.dart';

class PhrasesScreen extends StatefulWidget {
  const PhrasesScreen({super.key});
  @override
  State<PhrasesScreen> createState() => _PhrasesScreenState();
}

class _PhrasesScreenState extends State<PhrasesScreen> {
  final _tts = TtsService();
  String _cat = 'All';
  String? _playingZh;
  String _search = '';
  final _searchCtrl = TextEditingController();

  List<ChinesePhrase> get _filtered {
    var list = _cat == 'All'
        ? ChineseData.phrases
        : ChineseData.phrases.where((p) => p.category == _cat).toList();
    if (_search.isNotEmpty) {
      list = list.where((p) =>
      p.chinese.contains(_search) ||
          p.english.toLowerCase().contains(_search.toLowerCase()) ||
          p.pinyin.toLowerCase().contains(_search.toLowerCase())).toList();
    }
    return list;
  }

  @override
  void initState() {
    super.initState();
    _tts.onDone = () { if (mounted) setState(() => _playingZh = null); };
  }

  @override
  void dispose() { _tts.stop(); _searchCtrl.dispose(); super.dispose(); }

  Future<void> _toggle(ChinesePhrase p) async {
    if (_playingZh == p.chinese) {
      await _tts.stop(); setState(() => _playingZh = null);
    } else {
      setState(() => _playingZh = p.chinese);
      await _tts.speak(p.chinese, rate: 0.4);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final hPad = w > 600 ? 40.0 : 20.0;

    return Scaffold(
      backgroundColor: C.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent, elevation: 0,
        centerTitle: true, automaticallyImplyLeading: false,
        title: Text('Phrase Library', style: GoogleFonts.dmSans(
            fontSize: 17, fontWeight: FontWeight.w700, color: C.t1)),
      ),
      body: Column(children: [
        // Search bar
        Padding(
          padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 0),
          child: Container(
            decoration: BoxDecoration(color: C.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: C.border)),
            child: TextField(
              controller: _searchCtrl,
              style: GoogleFonts.dmSans(fontSize: 14, color: C.t1),
              decoration: InputDecoration(
                hintText: 'Search phrases...',
                hintStyle: GoogleFonts.dmSans(fontSize: 14, color: C.t3),
                prefixIcon: const Icon(Icons.search_rounded, color: C.t3, size: 20),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                suffixIcon: _search.isNotEmpty
                    ? IconButton(
                    icon: const Icon(Icons.clear_rounded, color: C.t3, size: 18),
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() => _search = '');
                    })
                    : null,
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Category chips
        SizedBox(
          height: 46,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 6),
            itemCount: ChineseData.categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final cat = ChineseData.categories[i];
              final sel = cat == _cat;
              return GestureDetector(
                onTap: () => setState(() => _cat = cat),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  decoration: BoxDecoration(
                    color: sel ? C.gold : C.card,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: sel ? C.gold : C.border),
                  ),
                  child: Text(cat, style: GoogleFonts.dmSans(
                      fontSize: 12, fontWeight: FontWeight.w600,
                      color: sel ? C.bg : C.t2)),
                ),
              );
            },
          ),
        ),
        // List
        Expanded(
          child: _filtered.isEmpty
              ? Center(child: Text('No phrases found.',
              style: GoogleFonts.dmSans(fontSize: 14, color: C.t3)))
              : ListView.separated(
            padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 30),
            itemCount: _filtered.length,
            separatorBuilder: (_, __) => const SizedBox(height: 9),
            itemBuilder: (_, i) => _PhraseCard(
              phrase: _filtered[i],
              isPlaying: _playingZh == _filtered[i].chinese,
              onPlay: () => _toggle(_filtered[i]),
            ),
          ),
        ),
      ]),
    );
  }
}

class _PhraseCard extends StatelessWidget {
  final ChinesePhrase phrase;
  final bool isPlaying;
  final VoidCallback onPlay;
  const _PhraseCard({required this.phrase, required this.isPlaying, required this.onPlay});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: C.card, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isPlaying ? C.gold.withOpacity(0.4) : C.border),
        boxShadow: isPlaying ? [BoxShadow(color: C.gold.withOpacity(0.08),
            blurRadius: 14, offset: const Offset(0, 4))] : [],
      ),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(phrase.chinese, style: GoogleFonts.notoSerifSc(
                  fontSize: 26, color: C.t1, fontWeight: FontWeight.w700)),
              const SizedBox(width: 10),
              Flexible(child: Text(phrase.english, style: GoogleFonts.dmSans(
                  fontSize: 12, color: C.t2), overflow: TextOverflow.ellipsis)),
            ],
          ),
          const SizedBox(height: 4),
          Text(phrase.pinyin, style: GoogleFonts.dmSans(
              fontSize: 13, color: C.goldLt, fontStyle: FontStyle.italic,
              fontWeight: FontWeight.w500)),
        ])),
        const SizedBox(width: 12),
        GestureDetector(
          onTap: onPlay,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 44, height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isPlaying ? C.gold : C.goldDim,
              boxShadow: isPlaying ? [BoxShadow(color: C.gold.withOpacity(0.35),
                  blurRadius: 12, spreadRadius: 2)] : [],
            ),
            child: Icon(isPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded,
                color: isPlaying ? C.bg : C.gold, size: 22),
          ),
        ),
      ]),
    );
  }
}
