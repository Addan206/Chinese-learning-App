import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';
import 'home_screen.dart';
import 'tts_screen.dart';
import 'practice_screen.dart';
import 'tones_screen.dart';
import 'phrases_screen.dart';

class MainNav extends StatefulWidget {
  const MainNav({super.key});
  @override
  State<MainNav> createState() => _MainNavState();
}

class _MainNavState extends State<MainNav> {
  int _idx = 0;

  final _screens = const [
    HomeScreen(),
    TtsScreen(),
    PracticeScreen(),
    TonesScreen(),
    PhrasesScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _idx, children: _screens),
      bottomNavigationBar: _buildNav(),
    );
  }

  Widget _buildNav() {
    final items = [
      ('Home',     Icons.home_rounded,           Icons.home_outlined),
      ('TTS',      Icons.record_voice_over_rounded, Icons.record_voice_over_outlined),
      ('Practice', Icons.mic_rounded,             Icons.mic_none_rounded),
      ('Tones',    Icons.music_note_rounded,      Icons.music_note_outlined),
      ('Phrases',  Icons.menu_book_rounded,       Icons.menu_book_outlined),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: C.card,
        border: Border(top: BorderSide(color: C.border)),
      ),
      child: SafeArea(
        child: SizedBox(
          height: 60,
          child: Row(
            children: List.generate(items.length, (i) {
              final selected = _idx == i;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _idx = i),
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        selected ? items[i].$2 : items[i].$3,
                        color: selected ? C.gold : C.t2,
                        size: 22,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        items[i].$1,
                        style: GoogleFonts.dmSans(
                          fontSize: 10,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? C.gold : C.t2,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
