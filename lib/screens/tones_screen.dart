import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';
import '../services/tts_service.dart';
import '../models/chinese_data.dart';

// ── Pinyin alphabet data ─────────────────────────────────────────
class _PinyinEntry {
  final String syllable;    // base syllable e.g. "ma"
  final List<String> tones; // [tone1, tone2, tone3, tone4] pinyin marks
  final List<String> chars; // matching Chinese characters (may be empty)
  final List<String> meanings;
  const _PinyinEntry(this.syllable, this.tones, this.chars, this.meanings);
}

class TonesScreen extends StatefulWidget {
  const TonesScreen({super.key});
  @override
  State<TonesScreen> createState() => _TonesScreenState();
}

class _TonesScreenState extends State<TonesScreen>
    with SingleTickerProviderStateMixin {
  final _tts = TtsService();
  late TabController _tabs;

  // Section A: the 4-tone explanation (original)
  int _selectedToneEx = 0;
  int? _playingId;

  // Section B: Phonetic alphabet explorer
  String _selectedGroup = 'Vowels';
  _PinyinEntry? _selectedEntry;

  static const _toneColors = [C.tone1, C.tone2, C.tone3, C.tone4, C.tone0];
  static const _toneNames  = ['Tone 1 ā','Tone 2 á','Tone 3 ǎ','Tone 4 à','Neutral'];

  // ── Tone explanation examples (the mā má mǎ mà set) ─────────
  static const _moreExamples = [
    [{'zh':'书','py':'shū','en':'Book'},{'zh':'飞','py':'fēi','en':'Fly'},{'zh':'高','py':'gāo','en':'Tall'}],
    [{'zh':'来','py':'lái','en':'Come'},{'zh':'人','py':'rén','en':'Person'},{'zh':'学','py':'xué','en':'Study'}],
    [{'zh':'你','py':'nǐ','en':'You'},{'zh':'水','py':'shuǐ','en':'Water'},{'zh':'走','py':'zǒu','en':'Walk'}],
    [{'zh':'是','py':'shì','en':'Is'},{'zh':'去','py':'qù','en':'Go'},{'zh':'大','py':'dà','en':'Big'}],
    [{'zh':'的','py':'de','en':'Possessive'},{'zh':'了','py':'le','en':'Completion'},{'zh':'吗','py':'ma','en':'Question'}],
  ];

  // ── Complete Pinyin Alphabet ──────────────────────────────────
  // Consonants (initials)
  static const _consonants = <_PinyinEntry>[
    _PinyinEntry('b',['bā','bá','bǎ','bà'],['八','拔','把','爸'],['8/eight','pull','handle','dad']),
    _PinyinEntry('p',['pā','pá','pǎ','pà'],['趴','爬','怕','怕'],['lie flat','climb','scared','scared']),
    _PinyinEntry('m',['mā','má','mǎ','mà'],['妈','麻','马','骂'],['mom','hemp','horse','scold']),
    _PinyinEntry('f',['fā','fá','fǎ','fà'],['发','罚','法','发'],['send','punish','law','hair']),
    _PinyinEntry('d',['dā','dá','dǎ','dà'],['搭','答','打','大'],['build','answer','hit','big']),
    _PinyinEntry('t',['tā','tá','tǎ','tà'],['他','塔','踏','踏'],['he','tower','step','step']),
    _PinyinEntry('n',['nā','ná','nǎ','nà'],['那','哪','哪','那'],['that','which','which','that']),
    _PinyinEntry('l',['lā','lá','lǎ','là'],['拉','啦','啦','辣'],['pull','particle','particle','spicy']),
    _PinyinEntry('g',['gā','gá','gǎ','gà'],['噶','轧','尬','尬'],['·','crush','awkward','awkward']),
    _PinyinEntry('k',['kā','ká','kǎ','kà'],['咖','卡','卡','卡'],['coffee','card','card','card']),
    _PinyinEntry('h',['hā','há','hǎ','hà'],['哈','蛤','哈','哈'],['ha','clam','ha','ha']),
    _PinyinEntry('j',['jī','jí','jǐ','jì'],['鸡','及','己','记'],['chicken','and','self','record']),
    _PinyinEntry('q',['qī','qí','qǐ','qì'],['七','其','起','气'],['7/seven','its','rise','air']),
    _PinyinEntry('x',['xī','xí','xǐ','xì'],['西','习','洗','系'],['west','study','wash','system']),
    _PinyinEntry('zh',['zhā','zhá','zhǎ','zhà'],['扎','闸','眨','炸'],['prick','gate','blink','explode']),
    _PinyinEntry('ch',['chā','chá','chǎ','chà'],['插','茶','叉','差'],['insert','tea','fork','bad']),
    _PinyinEntry('sh',['shā','shá','shǎ','shà'],['沙','啥','傻','厦'],['sand','what','fool','mansion']),
    _PinyinEntry('r',['rā','rá','rǎ','rà'],['让','然','惹','日'],['let','then','provoke','sun']),
    _PinyinEntry('z',['zā','zá','zǎ','zà'],['扎','杂','咋','怎'],['tie','mixed','how','how']),
    _PinyinEntry('c',['cā','cá','cǎ','cà'],['擦','才','草','次'],['wipe','talent','grass','time']),
    _PinyinEntry('s',['sā','sá','sǎ','sà'],['撒','啥','洒','洒'],['scatter','what','sprinkle','sprinkle']),
    _PinyinEntry('y',['yā','yá','yǎ','yà'],['压','牙','哑','亚'],['press','tooth','mute','Asia']),
    _PinyinEntry('w',['wā','wá','wǎ','wà'],['蛙','娃','瓦','袜'],['frog','baby','tile','sock']),
  ];

  // Vowels / finals
  static const _vowels = <_PinyinEntry>[
    _PinyinEntry('a', ['ā','á','ǎ','à'],['啊','啊','啊','啊'],['ah (exclamation, 4 tones)','','','']),
    _PinyinEntry('o', ['ō','ó','ǒ','ò'],['哦','哦','哦','哦'],['oh (exclamation, 4 tones)','','','']),
    _PinyinEntry('e', ['ē','é','ě','è'],['鹅','额','恶','饿'],['goose','forehead','evil','hungry']),
    _PinyinEntry('i', ['yī','yí','yǐ','yì'],['一','移','已','意'],['one','move','already','meaning']),
    _PinyinEntry('u', ['wū','wú','wǔ','wù'],['乌','无','五','雾'],['crow','none','five','fog']),
    _PinyinEntry('ü', ['yū','yú','yǔ','yù'],['迂','鱼','雨','玉'],['curve','fish','rain','jade']),
    _PinyinEntry('ai',['āi','ái','ǎi','ài'],['哎','癌','矮','爱'],['hey','cancer','short','love']),
    _PinyinEntry('ei',['ēi','éi','ěi','èi'],['诶','诶','诶','诶'],['hey (particle)','','','']),
    _PinyinEntry('ao',['āo','áo','ǎo','ào'],['凹','熬','袄','傲'],['concave','endure','coat','proud']),
    _PinyinEntry('ou',['ōu','óu','ǒu','òu'],['欧','藕','呕','殴'],['Europe','lotus root','vomit','beat']),
    _PinyinEntry('an',['ān','án','ǎn','àn'],['安','岸','俺','暗'],['peace','shore','I (dialect)','dark']),
    _PinyinEntry('en',['ēn','én','ěn','èn'],['恩','嗯','嗯','摁'],['grace','mm','mm','press']),
    _PinyinEntry('ang',['āng','áng','ǎng','àng'],['肮','昂','盎','肮'],['dirty','high','overflow','dirty']),
    _PinyinEntry('eng',['ēng','éng','ěng','èng'],['鞥','鞥','鞥','鞥'],['(sound)','','','']),
    _PinyinEntry('er', ['ēr','ér','ěr','èr'],['鸸','而','耳','二'],['emu','and','ear','two']),
    _PinyinEntry('ia', ['iā','iá','iǎ','ià'],['呀','牙','哑','亚'],['(particle)','tooth','mute','Asia']),
    _PinyinEntry('ie', ['iē','ié','iě','iè'],['爷','爷','也','叶'],['grandpa','grandpa','also','leaf']),
    _PinyinEntry('iao',['iāo','iáo','iǎo','iào'],['妖','摇','咬','要'],['demon','shake','bite','want']),
    _PinyinEntry('ian',['iān','ián','iǎn','iàn'],['烟','严','眼','线'],['smoke','strict','eye','line']),
    _PinyinEntry('iang',['iāng','iáng','iǎng','iàng'],['央','阳','养','样'],['center','sun','raise','appearance']),
    _PinyinEntry('iao',['iāo','iáo','iǎo','iào'],['妖','遥','咬','要'],['demon','distant','bite','want']),
    _PinyinEntry('in', ['yīn','yín','yǐn','yìn'],['音','银','引','印'],['sound','silver','guide','print']),
    _PinyinEntry('ing',['yīng','yíng','yǐng','yìng'],['英','赢','影','应'],['English','win','shadow','should']),
    _PinyinEntry('iong',['yōng','yóng','yǒng','yòng'],['庸','涌','永','用'],['mediocre','gush','forever','use']),
    _PinyinEntry('ua', ['wā','wá','wǎ','wà'],['蛙','娃','瓦','袜'],['frog','baby','tile','sock']),
    _PinyinEntry('uo', ['wō','wó','wǒ','wò'],['窝','我','卧','卧'],['nest','I/me','lie down','lie down']),
    _PinyinEntry('uai',['wāi','wái','wǎi','wài'],['歪','歪','歪','外'],['crooked','crooked','crooked','outside']),
    _PinyinEntry('ui', ['wēi','wéi','wěi','wèi'],['威','为','尾','为'],['power','for','tail','for']),
    _PinyinEntry('uan',['wān','wán','wǎn','wàn'],['弯','完','晚','万'],['bend','finish','evening','10000']),
    _PinyinEntry('un', ['wēn','wén','wěn','wùn'],['温','文','吻','问'],['warm','culture','kiss','ask']),
    _PinyinEntry('uang',['wāng','wáng','wǎng','wàng'],['汪','王','往','忘'],['pool','king','toward','forget']),
    _PinyinEntry('üe', ['yuē','yué','yuě','yuè'],['约','月','约','月'],['arrange','moon','arrange','moon']),
    _PinyinEntry('üan',['yuān','yuán','yuǎn','yuàn'],['冤','元','远','院'],['injustice','yuan','far','courtyard']),
    _PinyinEntry('ün', ['yūn','yún','yǔn','yùn'],['晕','云','允','运'],['dizzy','cloud','allow','luck']),
  ];

  // Whole syllables (读整体认读音节)
  static const _wholeSyllables = <_PinyinEntry>[
    _PinyinEntry('zhi',['zhī','zhí','zhǐ','zhì'],['之','直','指','志'],['of','straight','finger','will']),
    _PinyinEntry('chi',['chī','chí','chǐ','chì'],['吃','池','齿','翅'],['eat','pool','teeth','wing']),
    _PinyinEntry('shi',['shī','shí','shǐ','shì'],['师','十','史','是'],['teacher','ten','history','is']),
    _PinyinEntry('ri', ['rī','rí','rǐ','rì'],['日','日','日','日'],['sun/day (tone 4 most common)','','','']),
    _PinyinEntry('zi', ['zī','zí','zǐ','zì'],['资','字','子','字'],['resource','character','son','character']),
    _PinyinEntry('ci', ['cī','cí','cǐ','cì'],['疵','词','此','次'],['flaw','word','this','time']),
    _PinyinEntry('si', ['sī','sí','sǐ','sì'],['丝','思','死','四'],['silk','think','die','four']),
    _PinyinEntry('wu', ['wū','wú','wǔ','wù'],['乌','无','五','雾'],['crow','none','five','fog']),
    _PinyinEntry('yi', ['yī','yí','yǐ','yì'],['一','移','已','意'],['one','move','already','meaning']),
    _PinyinEntry('yu', ['yū','yú','yǔ','yù'],['迂','鱼','雨','玉'],['curve','fish','rain','jade']),
    _PinyinEntry('ye', ['yē','yé','yě','yè'],['椰','爷','也','叶'],['coconut','grandpa','also','leaf']),
    _PinyinEntry('yue',['yuē','yué','yuě','yuè'],['约','月','约','月'],['arrange','month','arrange','moon']),
    _PinyinEntry('yuan',['yuān','yuán','yuǎn','yuàn'],['冤','元','远','院'],['wrong','yuan','far','courtyard']),
    _PinyinEntry('yin',['yīn','yín','yǐn','yìn'],['音','银','引','印'],['sound','silver','lead','stamp']),
    _PinyinEntry('yun',['yūn','yún','yǔn','yùn'],['晕','云','允','运'],['dizzy','cloud','allow','luck']),
    _PinyinEntry('ying',['yīng','yíng','yǐng','yìng'],['英','赢','影','应'],['英语','win','shadow','respond']),
  ];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _selectedEntry = _vowels[0];
    _tts.onDone = () { if (mounted) setState(() => _playingId = null); };
  }

  @override
  void dispose() { _tabs.dispose(); _tts.stop(); super.dispose(); }

  Future<void> _play(String text, int id, {int toneNum = -1}) async {
    if (_playingId == id) {
      await _tts.stop();
      if (mounted) setState(() => _playingId = null);
      return;
    }
    if (mounted) setState(() => _playingId = id);
    if (toneNum >= 0) {
      await _tts.speakWithTone(text, toneNum);
    } else {
      await _tts.speak(text, rate: 0.45);
    }
    if (mounted) setState(() => _playingId = null);
  }

  Color _toneColor(int t) => _toneColors[t.clamp(0, 4)];

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final hPad = w > 600 ? 40.0 : 16.0;

    return Scaffold(
      backgroundColor: C.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent, elevation: 0,
        centerTitle: true, automaticallyImplyLeading: false,
        title: Text('Tones & Phonetics', style: GoogleFonts.dmSans(
            fontSize: 17, fontWeight: FontWeight.w700, color: C.t1)),
        bottom: TabBar(
          controller: _tabs,
          labelColor: C.gold, unselectedLabelColor: C.t2,
          indicatorColor: C.gold, indicatorWeight: 2,
          labelStyle: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w700),
          tabs: const [Tab(text: '4 Tones'), Tab(text: 'Phonetic Chart')],
        ),
      ),
      body: TabBarView(controller: _tabs, children: [
        _toneTab(hPad),
        _phoneticTab(hPad),
      ]),
    );
  }

  // ── TAB 1: 4-Tone explanation ─────────────────────────────────
  Widget _toneTab(double hPad) {
    final tone = ChineseData.tones[_selectedToneEx];
    final col  = _toneColors[_selectedToneEx];

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 40),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _toneIntro(),
        const SizedBox(height: 16),
        _tonePicker(),
        const SizedBox(height: 16),
        _toneDetail(tone, col),
        const SizedBox(height: 16),
        _moreExamplesSection(col),
        const SizedBox(height: 16),
        _allTonesRow(),
      ]),
    );
  }

  Widget _toneIntro() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: C.card,
        borderRadius: BorderRadius.circular(14), border: Border.all(color: C.border)),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(color: C.blueDim, borderRadius: BorderRadius.circular(9)),
          child: const Icon(Icons.info_outline_rounded, color: C.blue, size: 16)),
      const SizedBox(width: 10),
      Expanded(child: Text(
        'Mandarin has 4 tones + 1 neutral. Same syllable, different pitch = different meaning. '
            '"mā má mǎ mà" = mom / hemp / horse / scold.',
        style: GoogleFonts.dmSans(fontSize: 12, color: C.t2, height: 1.6),
      )),
    ]),
  );

  Widget _tonePicker() => Row(
    children: List.generate(ChineseData.tones.length, (i) {
      final t = ChineseData.tones[i];
      final sel = _selectedToneEx == i;
      final col = _toneColors[i];
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _selectedToneEx = i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            margin: EdgeInsets.only(right: i < 4 ? 6 : 0),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: sel ? col.withOpacity(0.15) : C.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: sel ? col : C.border, width: sel ? 1.5 : 1),
            ),
            child: Column(children: [
              Text(t.mark, style: GoogleFonts.dmSans(
                  fontSize: 18, fontWeight: FontWeight.w800, color: col)),
              Text(t.tone == 0 ? 'N' : '${t.tone}',
                  style: GoogleFonts.dmSans(fontSize: 10,
                      color: sel ? col : C.t3, fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      );
    }),
  );

  Widget _toneDetail(ToneExample tone, Color col) => Container(
    width: double.infinity, padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(18),
        border: Border.all(color: col.withOpacity(0.3))),
    child: Column(children: [
      Row(children: [
        Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: col.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: col.withOpacity(0.3))),
            child: Text(_toneNames[_selectedToneEx],
                style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w700, color: col))),
        const SizedBox(width: 8),
        Text(tone.shape, style: GoogleFonts.dmSans(fontSize: 16, color: col, fontWeight: FontWeight.w800)),
        const Spacer(),
        GestureDetector(
          onTap: () => _play(tone.chinese, _selectedToneEx, toneNum: tone.tone),
          child: AnimatedContainer(duration: const Duration(milliseconds: 180),
            width: 44, height: 44,
            decoration: BoxDecoration(shape: BoxShape.circle,
                color: _playingId == _selectedToneEx ? col : col.withOpacity(0.15),
                boxShadow: _playingId == _selectedToneEx
                    ? [BoxShadow(color: col.withOpacity(0.4), blurRadius: 10, spreadRadius: 2)] : []),
            child: Icon(_playingId == _selectedToneEx ? Icons.stop_rounded : Icons.play_arrow_rounded,
                color: _playingId == _selectedToneEx ? C.bg : col, size: 22)),
        ),
      ]),
      const SizedBox(height: 16),
      Text(tone.chinese, style: GoogleFonts.notoSerifSc(
          fontSize: 64, fontWeight: FontWeight.w700, color: C.t1, height: 1.1)),
      const SizedBox(height: 6),
      Text(tone.pinyin, style: GoogleFonts.dmSans(
          fontSize: 24, color: col, fontWeight: FontWeight.w700, fontStyle: FontStyle.italic)),
      const SizedBox(height: 3),
      Text(tone.english, style: GoogleFonts.dmSans(fontSize: 13, color: C.t2)),
      const SizedBox(height: 14),
      _pitchDiagram(tone.tone, col),
      const SizedBox(height: 12),
      Container(width: double.infinity, padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: col.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10)),
          child: Text(tone.description, style: GoogleFonts.dmSans(
              fontSize: 13, color: C.t1, height: 1.6), textAlign: TextAlign.center)),
    ]),
  );

  Widget _pitchDiagram(int tone, Color col) => SizedBox(
    height: 54,
    child: CustomPaint(size: const Size(double.infinity, 54),
        painter: _TonePainter(tone: tone, color: col)),
  );

  Widget _moreExamplesSection(Color col) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('More examples:', style: GoogleFonts.dmSans(
          fontSize: 13, fontWeight: FontWeight.w700, color: C.t1)),
      const SizedBox(height: 10),
      Row(children: _moreExamples[_selectedToneEx].asMap().entries.map((e) {
        final idx = e.key + 10 + _selectedToneEx * 10;
        final ex = e.value;
        final isPlay = _playingId == idx;
        return Expanded(child: GestureDetector(
          onTap: () => _play(ex['zh']!, idx, toneNum: _selectedToneEx < 4 ? _selectedToneEx + 1 : 0),
          child: Container(
            margin: EdgeInsets.only(right: e.key < 2 ? 8 : 0),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: C.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: isPlay ? col : C.border)),
            child: Column(children: [
              Text(ex['zh']!, style: GoogleFonts.notoSerifSc(
                  fontSize: 26, color: C.t1, fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text(ex['py']!, style: GoogleFonts.dmSans(
                  fontSize: 12, color: col, fontStyle: FontStyle.italic, fontWeight: FontWeight.w600)),
              Text(ex['en']!, style: GoogleFonts.dmSans(fontSize: 10, color: C.t2),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Icon(isPlay ? Icons.stop_rounded : Icons.volume_up_rounded, color: col, size: 14),
            ]),
          ),
        ));
      }).toList()),
    ],
  );

  Widget _allTonesRow() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Compare all — "ma"', style: GoogleFonts.dmSans(
          fontSize: 13, fontWeight: FontWeight.w700, color: C.t1)),
      const SizedBox(height: 10),
      ...ChineseData.tones.asMap().entries.map((e) {
        final i = e.key; final t = e.value;
        final col = _toneColors[i]; final idx = 50 + i;
        return GestureDetector(
          onTap: () => _play(t.chinese, idx, toneNum: t.tone),
          child: Container(margin: const EdgeInsets.only(bottom: 7),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: C.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _playingId == idx ? col : C.border)),
            child: Row(children: [
              Container(width: 32, height: 32,
                  decoration: BoxDecoration(color: col.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(7)),
                  child: Center(child: Text(t.mark,
                      style: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w800, color: col)))),
              const SizedBox(width: 10),
              Text(t.chinese, style: GoogleFonts.notoSerifSc(
                  fontSize: 24, color: C.t1, fontWeight: FontWeight.w700)),
              const SizedBox(width: 8),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t.pinyin, style: GoogleFonts.dmSans(
                    fontSize: 13, color: col, fontStyle: FontStyle.italic, fontWeight: FontWeight.w600)),
                Text(t.english, style: GoogleFonts.dmSans(fontSize: 10, color: C.t2)),
              ]),
              const Spacer(),
              Text(t.shape, style: GoogleFonts.dmSans(fontSize: 12, color: col, fontWeight: FontWeight.w700)),
              const SizedBox(width: 8),
              Icon(_playingId == idx ? Icons.stop_rounded : Icons.volume_up_rounded, color: col, size: 16),
            ]),
          ),
        );
      }),
    ],
  );

  // ── TAB 2: Phonetic Chart ─────────────────────────────────────
  Widget _phoneticTab(double hPad) {
    return Column(children: [
      // Group selector
      Padding(
        padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 0),
        child: Row(children: [
          _groupBtn('Vowels'),
          const SizedBox(width: 8),
          _groupBtn('Consonants'),
          const SizedBox(width: 8),
          _groupBtn('Whole'),
        ]),
      ),
      const SizedBox(height: 10),
      // Selected entry detail
      if (_selectedEntry != null)
        Padding(
          padding: EdgeInsets.symmetric(horizontal: hPad),
          child: _entryDetail(_selectedEntry!),
        ),
      const SizedBox(height: 10),
      // Grid of syllable chips
      Expanded(child: _syllableGrid(hPad)),
    ]);
  }

  Widget _groupBtn(String label) {
    final sel = _selectedGroup == label;
    return Expanded(child: GestureDetector(
      onTap: () => setState(() {
        _selectedGroup = label;
        final list = label == 'Vowels' ? _vowels
            : label == 'Consonants' ? _consonants : _wholeSyllables;
        _selectedEntry = list.isNotEmpty ? list[0] : null;
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: sel ? C.gold : C.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: sel ? C.gold : C.border),
        ),
        child: Text(label, textAlign: TextAlign.center,
            style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w700,
                color: sel ? C.bg : C.t2)),
      ),
    ));
  }

  List<_PinyinEntry> get _currentList =>
      _selectedGroup == 'Vowels' ? _vowels
          : _selectedGroup == 'Consonants' ? _consonants : _wholeSyllables;

  Widget _entryDetail(_PinyinEntry entry) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: C.card,
          borderRadius: BorderRadius.circular(16), border: Border.all(color: C.border)),
      child: Column(children: [
        // Syllable label
        Text(entry.syllable, style: GoogleFonts.dmSans(
            fontSize: 13, color: C.t3, fontWeight: FontWeight.w600, letterSpacing: 1.5)),
        const SizedBox(height: 10),
        // 4 tone boxes
        Row(children: List.generate(4, (i) {
          final col = _toneColors[i];
          final tonePy = entry.tones[i];
          final ch = i < entry.chars.length ? entry.chars[i] : '';
          final en = i < entry.meanings.length ? entry.meanings[i] : '';
          final idx = 200 + _currentList.indexOf(entry) * 4 + i;
          final isPlay = _playingId == idx;
          return Expanded(child: GestureDetector(
            onTap: () => _play(ch.isNotEmpty ? ch : tonePy, idx, toneNum: i + 1),
            child: Container(
              margin: EdgeInsets.only(right: i < 3 ? 6 : 0),
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              decoration: BoxDecoration(
                color: isPlay ? col.withOpacity(0.2) : col.withOpacity(0.07),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: isPlay ? col : col.withOpacity(0.3)),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('Tone ${i+1}', style: GoogleFonts.dmSans(
                    fontSize: 9, color: col, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
                const SizedBox(height: 4),
                Text(tonePy, style: GoogleFonts.dmSans(
                    fontSize: 16, color: col, fontWeight: FontWeight.w800,
                    fontStyle: FontStyle.italic)),
                if (ch.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(ch, style: GoogleFonts.notoSerifSc(
                      fontSize: 20, color: C.t1, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(en, style: GoogleFonts.dmSans(
                      fontSize: 9, color: C.t2), maxLines: 2,
                      textAlign: TextAlign.center, overflow: TextOverflow.ellipsis),
                ],
                const SizedBox(height: 6),
                Icon(isPlay ? Icons.stop_rounded : Icons.volume_up_rounded,
                    color: col, size: 13),
              ]),
            ),
          ));
        })),
        // Pitch diagram row
        const SizedBox(height: 10),
        Row(children: List.generate(4, (i) {
          final col = _toneColors[i];
          return Expanded(child: Padding(
            padding: EdgeInsets.only(right: i < 3 ? 6 : 0),
            child: SizedBox(height: 30,
                child: CustomPaint(size: const Size(double.infinity, 30),
                    painter: _TonePainter(tone: i + 1, color: col))),
          ));
        })),
      ]),
    );
  }

  Widget _syllableGrid(double hPad) {
    final list = _currentList;
    return GridView.builder(
      padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 30),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5, crossAxisSpacing: 8, mainAxisSpacing: 8,
        childAspectRatio: 1.4,
      ),
      itemCount: list.length,
      itemBuilder: (_, i) {
        final entry = list[i];
        final sel = _selectedEntry?.syllable == entry.syllable;
        return GestureDetector(
          onTap: () => setState(() => _selectedEntry = entry),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              color: sel ? C.goldDim : C.card,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: sel ? C.gold : C.border, width: sel ? 1.5 : 1),
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(entry.syllable, style: GoogleFonts.dmSans(
                  fontSize: 15, fontWeight: FontWeight.w800,
                  color: sel ? C.goldLt : C.t1)),
              const SizedBox(height: 2),
              // Show the 4 tone marks in mini
              Text(entry.tones.take(4).join(' '), style: GoogleFonts.dmSans(
                  fontSize: 6.5, color: sel ? C.gold : C.t3),
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center),
            ]),
          ),
        );
      },
    );
  }
}

// ── Custom painter for tone pitch diagram ─────────────────────────
class _TonePainter extends CustomPainter {
  final int tone;
  final Color color;
  const _TonePainter({required this.tone, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round..style = PaintingStyle.stroke;
    final w = size.width; final h = size.height;
    final hi = h * 0.1; final mid = h * 0.5; final lo = h * 0.85;
    final path = Path();
    switch (tone) {
      case 1: path.moveTo(w*.1,hi); path.lineTo(w*.88,hi); break;
      case 2: path.moveTo(w*.1,lo); path.quadraticBezierTo(w*.5,mid,w*.88,hi); break;
      case 3:
        path.moveTo(w*.1,mid);
        path.cubicTo(w*.3,h,w*.6,h,w*.75,mid-4);
        path.quadraticBezierTo(w*.85,hi+8,w*.88,hi+4); break;
      case 4: path.moveTo(w*.1,hi); path.quadraticBezierTo(w*.5,mid,w*.88,lo); break;
      default: path.moveTo(w*.35,mid); path.lineTo(w*.65,mid);
    }
    canvas.drawPath(path, paint);
    // Arrow tip
    final ap = Paint()..color=color..strokeWidth=2..strokeCap=StrokeCap.round..style=PaintingStyle.stroke;
    Offset tip;
    switch(tone){
      case 1: case 2: tip=Offset(w*.88,hi); break;
      case 3: tip=Offset(w*.88,hi+4); break;
      case 4: tip=Offset(w*.88,lo); break;
      default: tip=Offset(w*.65,mid);
    }
    canvas.drawPath(Path()..moveTo(tip.dx-7,tip.dy-4)..lineTo(tip.dx,tip.dy)..lineTo(tip.dx-7,tip.dy+4), ap);
  }

  @override
  bool shouldRepaint(_TonePainter o) => o.tone != tone || o.color != color;
}

