import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: C.bg,
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.7),
            radius: 1.1,
            colors: [Color(0xFF1C1400), C.bg],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: w > 600 ? 40 : 22,
              vertical: 20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _header(),
                const SizedBox(height: 28),
                _banner(),
                const SizedBox(height: 24),
                Text('Features', style: _sectionStyle()),
                const SizedBox(height: 14),
                _grid(context, w),
                const SizedBox(height: 24),
                _tip(),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  TextStyle _sectionStyle() => GoogleFonts.dmSans(
      fontSize: 14, fontWeight: FontWeight.w700, color: C.t1);

  Widget _header() => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('普通话练习',
                style: GoogleFonts.notoSerifSc(
                    fontSize: 22, fontWeight: FontWeight.w700,
                    color: C.gold, letterSpacing: 2)),
            const SizedBox(height: 2),
            Text('Mandarin Practice',
                style: GoogleFonts.dmSans(
                    fontSize: 12, color: C.t3, letterSpacing: 1.5)),
          ],
        ),
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: C.greenDim,
          border: Border.all(color: C.green.withOpacity(0.3)),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 7, height: 7,
              decoration: const BoxDecoration(color: C.green, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text('Beginner',
              style: GoogleFonts.dmSans(fontSize: 11, color: C.green,
                  fontWeight: FontWeight.w600)),
        ]),
      ),
    ],
  );

  Widget _banner() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF231A00), Color(0xFF140E00)],
        begin: Alignment.topLeft, end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: C.gold.withOpacity(0.25)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Start Learning', style: GoogleFonts.dmSans(
                  fontSize: 20, fontWeight: FontWeight.w800, color: C.t1)),
              const SizedBox(height: 6),
              Text('Chinese TTS · Pronunciation scoring\nTone guide · Phrase library',
                  style: GoogleFonts.dmSans(
                      fontSize: 12, color: C.t2, height: 1.6)),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Container(width: 56, height: 56,
          decoration: BoxDecoration(
            color: C.goldDim, shape: BoxShape.circle,
            border: Border.all(color: C.gold.withOpacity(0.3)),
          ),
          child: const Icon(Icons.school_rounded, color: C.gold, size: 26),
        ),
      ],
    ),
  );

  Widget _grid(BuildContext context, double w) {
    final cols = w > 600 ? 3 : 2;
    final items = [
      _CardInfo('Text to Speech', '中→🔊', Icons.record_voice_over_rounded,
          C.gold, C.goldDim, 1),
      _CardInfo('Practice', 'Score your\npronunciation', Icons.mic_rounded,
          C.green, C.greenDim, 2),
      _CardInfo('4 Tones', 'ā á ǎ à\nLearn each tone', Icons.music_note_rounded,
          C.blue, C.blueDim, 3),
      _CardInfo('Phrases', '15 beginner\nphrases', Icons.menu_book_rounded,
          C.purple, C.purpleDim, 4),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cols,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.15,
      ),
      itemCount: items.length,
      itemBuilder: (_, i) => _GridCard(info: items[i]),
    );
  }

  Widget _tip() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: C.card,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: C.border),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
              color: C.goldDim, borderRadius: BorderRadius.circular(10)),
          child: const Icon(Icons.lightbulb_outline_rounded,
              color: C.gold, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tone Tip', style: GoogleFonts.dmSans(
                  fontSize: 13, fontWeight: FontWeight.w700, color: C.t1)),
              const SizedBox(height: 4),
              Text(
                '"mā má mǎ mà" — same sound, 4 different meanings!\n'
                    'Tone 1: 妈(mother) · Tone 2: 麻(hemp) · Tone 3: 马(horse) · Tone 4: 骂(scold)',
                style: GoogleFonts.dmSans(fontSize: 12, color: C.t2, height: 1.6),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _CardInfo {
  final String title;
  final String sub;
  final IconData icon;
  final Color color;
  final Color dim;
  final int navIdx;
  const _CardInfo(this.title, this.sub, this.icon, this.color, this.dim, this.navIdx);
}

class _GridCard extends StatelessWidget {
  final _CardInfo info;
  const _GridCard({super.key, required this.info});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        // Switch tab via parent — using a simple approach
        final nav = context.findAncestorStateOfType<State>();
        if (nav != null) {
          // Tabs are switched via bottom nav; user can tap nav bar
        }
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: C.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: C.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                  color: info.dim, borderRadius: BorderRadius.circular(12)),
              child: Icon(info.icon, color: info.color, size: 20),
            ),
            const Spacer(),
            Text(info.title, style: GoogleFonts.dmSans(
                fontSize: 13, fontWeight: FontWeight.w700, color: C.t1)),
            const SizedBox(height: 3),
            Text(info.sub, style: GoogleFonts.dmSans(
                fontSize: 10, color: C.t2, height: 1.4),
              maxLines: 2, overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
