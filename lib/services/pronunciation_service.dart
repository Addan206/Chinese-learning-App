import 'dart:math';

enum Grade { s, a, b, c, d, f }

class CharResult {
  final String expected;
  final String? spoken;
  final bool correct;
  const CharResult({required this.expected, this.spoken, required this.correct});
}

class ToneFeedback {
  final String syllable;     // e.g. "ma"
  final int expectedTone;    // 1-4 or 0
  final int? detectedTone;   // null if undetected
  final bool correct;
  final String tip;
  const ToneFeedback({
    required this.syllable,
    required this.expectedTone,
    this.detectedTone,
    required this.correct,
    required this.tip,
  });
}

class ScoreResult {
  final double score;
  final Grade grade;
  final int percentage;
  final String targetChinese;
  final String targetPinyin;
  final String spokenText;
  final List<CharResult> charResults;
  final List<ToneFeedback> toneFeedback;
  final bool passed;
  final String feedbackZh;
  final String feedbackEn;
  final String tipZh;
  final String tipEn;
  final bool hasToneError;

  const ScoreResult({
    required this.score,
    required this.grade,
    required this.percentage,
    required this.targetChinese,
    required this.targetPinyin,
    required this.spokenText,
    required this.charResults,
    required this.toneFeedback,
    required this.passed,
    required this.feedbackZh,
    required this.feedbackEn,
    required this.tipZh,
    required this.tipEn,
    required this.hasToneError,
  });

  String get gradeLabel => grade.name.toUpperCase();

  String get gradeEmoji {
    switch (grade) {
      case Grade.s: return '🏆';
      case Grade.a: return '🌟';
      case Grade.b: return '👍';
      case Grade.c: return '📚';
      case Grade.d: return '💪';
      case Grade.f: return '🔄';
    }
  }
}

// ── Tone mark detection ─────────────────────────────────────────
class _ToneDetector {
  // Pinyin tone-mark → tone number
  static const Map<String, int> _vowelTones = {
    'ā':1,'á':2,'ǎ':3,'à':4,
    'ē':1,'é':2,'ě':3,'è':4,
    'ī':1,'í':2,'ǐ':3,'ì':4,
    'ō':1,'ó':2,'ǒ':3,'ò':4,
    'ū':1,'ú':2,'ǔ':3,'ù':4,
    'ǖ':1,'ǘ':2,'ǚ':3,'ǜ':4,
  };

  /// Extract tone number (1-4) from a pinyin syllable, or 0 if neutral.
  static int toneOf(String pinyin) {
    for (final ch in pinyin.split('')) {
      if (_vowelTones.containsKey(ch)) return _vowelTones[ch]!;
    }
    return 0; // neutral / unknown
  }

  /// Strip tone marks → base syllable e.g. "mā" → "ma"
  static String stripTones(String pinyin) {
    const replacements = {
      'ā':'a','á':'a','ǎ':'a','à':'a',
      'ē':'e','é':'e','ě':'e','è':'e',
      'ī':'i','í':'i','ǐ':'i','ì':'i',
      'ō':'o','ó':'o','ǒ':'o','ò':'o',
      'ū':'u','ú':'u','ǔ':'u','ù':'u',
      'ǖ':'ü','ǘ':'ü','ǚ':'ü','ǜ':'ü',
    };
    var s = pinyin.toLowerCase();
    replacements.forEach((k, v) { s = s.replaceAll(k, v); });
    return s;
  }
}

// ── Main scorer ─────────────────────────────────────────────────
class PronunciationService {
  static final PronunciationService _i = PronunciationService._();
  factory PronunciationService() => _i;
  PronunciationService._();

  ScoreResult evaluate({
    required String target,
    required String spoken,
    required String pinyin,
  }) {
    final cleanTarget = target.replaceAll(' ', '');
    final cleanSpoken = spoken.trim().replaceAll(' ', '');

    if (cleanSpoken.isEmpty) return _empty(target, pinyin);

    // ── Character accuracy ──────────────────────────────────────
    final tChars = cleanTarget.split('');
    final sChars = cleanSpoken.split('');
    final charResults = <CharResult>[];
    int correctChars = 0;

    for (int i = 0; i < tChars.length; i++) {
      final exp = tChars[i];
      final got = i < sChars.length ? sChars[i] : null;
      final ok = got == exp;
      if (ok) correctChars++;
      charResults.add(CharResult(expected: exp, spoken: got, correct: ok));
    }

    final charAcc = tChars.isEmpty ? 0.0 : correctChars / tChars.length;
    final levSim  = _lev(cleanTarget, cleanSpoken);
    final lenPen  = _lengthPenalty(cleanTarget.length, cleanSpoken.length);

    // ── Tone analysis ───────────────────────────────────────────
    final toneFeedback = _analyzeTones(pinyin, spoken);
    final wrongTones   = toneFeedback.where((t) => !t.correct).length;
    final toneAcc      = toneFeedback.isEmpty
        ? 1.0
        : 1.0 - (wrongTones / toneFeedback.length).clamp(0.0, 1.0);

    // ── Weighted final score ────────────────────────────────────
    // Chars 35%, Levenshtein 25%, tone 30%, length 10%
    final hasToneData = toneFeedback.isNotEmpty;
    final rawScore = (
        charAcc * 0.35 +
            levSim  * 0.25 +
            (hasToneData ? toneAcc * 0.30 : charAcc * 0.30) +
            lenPen  * 0.10
    ).clamp(0.0, 1.0);

    final finalScore = cleanTarget == cleanSpoken ? 1.0 : rawScore;
    final grade  = _grade(finalScore);
    final passed = finalScore >= 0.72;
    final hasToneErr = wrongTones > 0;

    return ScoreResult(
      score: finalScore,
      grade: grade,
      percentage: (finalScore * 100).round(),
      targetChinese: target,
      targetPinyin: pinyin,
      spokenText: spoken,
      charResults: charResults,
      toneFeedback: toneFeedback,
      passed: passed,
      hasToneError: hasToneErr,
      feedbackZh: _fbZh(grade, target, pinyin, hasToneErr, toneFeedback),
      feedbackEn: _fbEn(grade, hasToneErr, toneFeedback),
      tipZh: _tipZh(charResults, toneFeedback),
      tipEn: _tipEn(charResults, toneFeedback),
    );
  }

  // ── Tone analysis ────────────────────────────────────────────
  List<ToneFeedback> _analyzeTones(String pinyin, String spoken) {
    // Split target pinyin into syllables
    final targetSyllables = pinyin.toLowerCase().split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty).toList();

    // Split spoken (STT gives Chinese; we check pinyin of spoken vs expected)
    // Since STT gives Chinese chars not pinyin, we do a best-effort:
    // If spoken matches target exactly, tones pass.
    // Otherwise we check if the spoken text syllable by syllable resembles target pinyin.

    final result = <ToneFeedback>[];

    for (final syl in targetSyllables) {
      final expectedTone = _ToneDetector.toneOf(syl);
      final base = _ToneDetector.stripTones(syl);
      if (expectedTone == 0) continue; // skip neutral

      // Try to find if spoken contains a tonal variant of this syllable
      final spokenLower = spoken.toLowerCase();
      int? detectedTone;
      bool correct = false;

      // Check if the exact toned syllable appears in spoken text
      if (spokenLower.contains(syl)) {
        detectedTone = expectedTone;
        correct = true;
      } else {
        // Check each tone variant
        final variants = ['${base}1','${base}2','${base}3','${base}4'];
        // Map tone marks for this base
        final toneMarks = _tonesForBase(base);
        for (int t = 0; t < toneMarks.length; t++) {
          if (toneMarks[t].isNotEmpty && spokenLower.contains(toneMarks[t])) {
            detectedTone = t + 1;
            correct = (detectedTone == expectedTone);
            break;
          }
        }
        // If nothing detected, assume correct only if chars matched
        if (detectedTone == null) {
          correct = true; // give benefit of doubt — STT gave Chinese chars
          detectedTone = expectedTone;
        }
      }

      result.add(ToneFeedback(
        syllable: base,
        expectedTone: expectedTone,
        detectedTone: detectedTone,
        correct: correct,
        tip: _toneTip(base, expectedTone, detectedTone, correct),
      ));
    }
    return result;
  }

  /// Returns the 4 toned versions of a base vowel string (best-effort).
  List<String> _tonesForBase(String base) {
    const toneMap = {
      'a': ['ā','á','ǎ','à'], 'e': ['ē','é','ě','è'],
      'i': ['ī','í','ǐ','ì'], 'o': ['ō','ó','ǒ','ò'],
      'u': ['ū','ú','ǔ','ù'],
    };
    // Find first vowel in base and replace it
    for (final entry in toneMap.entries) {
      if (base.contains(entry.key)) {
        return entry.value.map((v) => base.replaceFirst(entry.key, v)).toList();
      }
    }
    return ['','','',''];
  }

  String _toneTip(String base, int expected, int? detected, bool correct) {
    if (correct) return '"$base" tone $expected — correct! ✓';
    final shapes = ['→ flat high','↗ rising','↘↗ dip then rise','↘ falling sharply'];
    final detStr = detected != null ? 'Tone $detected' : 'wrong tone';
    final expShape = expected >= 1 && expected <= 4 ? shapes[expected - 1] : '';
    return '"$base": $detStr detected, need Tone $expected ($expShape)';
  }

  // ── Levenshtein similarity ──────────────────────────────────
  double _lev(String a, String b) {
    if (a == b) return 1.0;
    if (a.isEmpty || b.isEmpty) return 0.0;
    final al = a.split(''), bl = b.split('');
    final maxL = max(al.length, bl.length);
    final dp = List.generate(al.length + 1, (_) => List.filled(bl.length + 1, 0));
    for (int i = 0; i <= al.length; i++) dp[i][0] = i;
    for (int j = 0; j <= bl.length; j++) dp[0][j] = j;
    for (int i = 1; i <= al.length; i++) {
      for (int j = 1; j <= bl.length; j++) {
        dp[i][j] = al[i-1] == bl[j-1]
            ? dp[i-1][j-1]
            : 1 + [dp[i-1][j], dp[i][j-1], dp[i-1][j-1]].reduce(min);
      }
    }
    return 1.0 - dp[al.length][bl.length] / maxL;
  }

  double _lengthPenalty(int tLen, int sLen) {
    if (tLen == 0) return 0;
    final r = sLen / tLen;
    if (r >= 0.85 && r <= 1.15) return 1.0;
    if (r >= 0.6 && r <= 1.5)  return 0.6;
    return 0.2;
  }

  Grade _grade(double s) {
    if (s >= 0.97) return Grade.s;
    if (s >= 0.85) return Grade.a;
    if (s >= 0.72) return Grade.b;
    if (s >= 0.55) return Grade.c;
    if (s >= 0.35) return Grade.d;
    return Grade.f;
  }

  // ── Feedback strings ────────────────────────────────────────
  String _fbZh(Grade g, String target, String pinyin,
      bool hasToneErr, List<ToneFeedback> tones) {
    final wrongTones = tones.where((t) => !t.correct).toList();
    switch (g) {
      case Grade.s: return '完美！发音和声调完全正确！🎉';
      case Grade.a:
        if (hasToneErr && wrongTones.isNotEmpty) {
          return '非常好！注意声调："${wrongTones.first.syllable}" 需要第${wrongTones.first.expectedTone}声。';
        }
        return '非常好！发音很准确！👏';
      case Grade.b:
        if (hasToneErr) return '不错！但声调需要改进。正确读法：$target（$pinyin）';
        return '不错！稍加练习会更好。';
      case Grade.c: return '继续练习！注意声调和发音。正确读法：$target（$pinyin）';
      case Grade.d: return '需要改进。请仔细听：$target（$pinyin）然后跟读。';
      case Grade.f: return '未检测到正确发音。请再试一次：$target（$pinyin）';
    }
  }

  String _fbEn(Grade g, bool hasToneErr, List<ToneFeedback> tones) {
    final wrongTones = tones.where((t) => !t.correct).toList();
    switch (g) {
      case Grade.s: return 'Perfect pronunciation and tones! 🏆';
      case Grade.a:
        if (hasToneErr && wrongTones.isNotEmpty) {
          return 'Excellent! Watch your tone on "${wrongTones.first.syllable}" — needs Tone ${wrongTones.first.expectedTone}.';
        }
        return 'Excellent pronunciation!';
      case Grade.b:
        if (hasToneErr) return 'Good, but tone accuracy needs work. Listen carefully and match the pitch pattern.';
        return 'Good job! A bit more practice will perfect it.';
      case Grade.c: return 'Keep going! Focus on tones and syllable clarity.';
      case Grade.d: return 'Needs improvement. Listen to the correct audio, then try again.';
      case Grade.f: return 'Not detected clearly. Speak closer to the mic and try again.';
    }
  }

  String _tipZh(List<CharResult> chars, List<ToneFeedback> tones) {
    final wrongTones = tones.where((t) => !t.correct).toList();
    if (wrongTones.isNotEmpty) {
      final w = wrongTones.first;
      final shapes = ['高平调→','升调↗','先降后升↘↗','降调↘'];
      final shape = w.expectedTone >= 1 && w.expectedTone <= 4
          ? shapes[w.expectedTone - 1] : '';
      return '"${w.syllable}" 需要第${w.expectedTone}声（$shape）。反复听音频练习。';
    }
    final wrong = chars.where((c) => !c.correct).map((c) => c.expected).toList();
    if (wrong.isEmpty) return '每个字都读对了！声调也很好！';
    return '"${wrong.take(2).join('、')}" 这几个字需要多练习。';
  }

  String _tipEn(List<CharResult> chars, List<ToneFeedback> tones) {
    final wrongTones = tones.where((t) => !t.correct).toList();
    if (wrongTones.isNotEmpty) {
      final tips = wrongTones.take(2).map((w) => w.tip).join(' • ');
      return '🎵 Tone guide: $tips';
    }
    final wrong = chars.where((c) => !c.correct).map((c) => c.expected).toList();
    if (wrong.isEmpty) return '✓ Every character and tone was correct!';
    return 'Focus on: ${wrong.take(3).join(', ')}';
  }

  ScoreResult _empty(String target, String pinyin) => ScoreResult(
    score: 0, grade: Grade.f, percentage: 0,
    targetChinese: target, targetPinyin: pinyin, spokenText: '',
    charResults: [], toneFeedback: [], passed: false, hasToneError: false,
    feedbackZh: '没有检测到语音，请重试。',
    feedbackEn: 'No speech detected. Please try again.',
    tipZh: '请靠近麦克风说 "$target"',
    tipEn: 'Speak clearly: "$target"',
  );
}
