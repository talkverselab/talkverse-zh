import 'package:flutter/material.dart' hide Text;

import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/prefs.dart';
import '../core/theme.dart';
import '../main.dart' show appDb;
import '../services/art_service.dart';
import '../services/dialogue_service.dart';
import '../services/lexicon_service.dart';
import '../services/tts_service.dart';

/// 새 단어 한 칸에 보일 것.
class IntroWord {
  final String word, pinyin, ko;
  final String? url;
  const IntroWord(this.word, this.pinyin, this.ko, this.url);
}

/// 회화 앞의 「새 단어」 — 이 편에 나오는 새 낱말을 한 칸씩 보여 주고 소리를 자동으로 들려준다(끄기·건너뛰기 가능, 2026-12-03).
/// 새 낱말 = 편의 내용어(lemmas) 가운데 자주 쓰는 문장(L0)으로 이미 배우는 낱말(빈도 [l0End]위까지)이 아닌 것. 뜻이 없는 낱말은 건너뛴다.
class EpisodeWordIntro extends StatefulWidget {
  final Dialogue dialogue;
  final VoidCallback onDone;
  const EpisodeWordIntro({super.key, required this.dialogue, required this.onDone});

  static const _soundKey = 'word_intro_sound';
  static const l0End = 100;

  /// 이 편의 새 낱말(나오는 차례, 겹침 없이).
  static Future<List<IntroWord>> wordsOf(Dialogue d) async {
    final bases = <String>[];
    final read = <String, String>{};
    final sense = <String, Lemma>{}; // 이 편에서 사전과 다른 뜻으로만 쓰인 낱말
    for (final t in d.turns) {
      for (final l in t.lemmas) {
        if (l.gloss.isEmpty) sense.remove(l.base);
        if (l.base.isEmpty || bases.contains(l.base)) continue;
        if (l.gloss.isNotEmpty) sense[l.base] = l;
        bases.add(l.base);
        read[l.base] = l.reading;
      }
    }
    if (bases.isEmpty) return const [];
    final hits = await LexiconService.instance.byLemmas(bases);
    final rank = <String, int>{};
    try {
      for (final r in await (appDb.select(appDb.words)..where((w) => w.word.isIn(bases))).get()) {
        rank[r.word] = r.rank;
      }
    } catch (_) {}
    final out = <IntroWord>[];
    for (final b in bases) {
      final h = hits[b];
      final own = sense[b];
      final ko = own?.gloss ?? h?.gloss ?? '';
      if (ko.isEmpty) continue;
      final rk = rank[b];
      if (rk != null && rk > 0 && rk <= l0End) continue;
      String? url;
      try {
        if (own == null) url = await ArtService.instance.urlFor(b); // 그림은 사전 뜻의 것
      } catch (_) {}
      final py = own != null && own.reading.isNotEmpty ? own.reading : (h?.pinyin ?? '').isNotEmpty ? h!.pinyin! : (read[b] ?? '');
      out.add(IntroWord(b, py, ko, url));
    }
    return out;
  }

  @override
  State<EpisodeWordIntro> createState() => _EpisodeWordIntroState();
}

class _EpisodeWordIntroState extends State<EpisodeWordIntro> {
  List<IntroWord>? _words;
  final _page = PageController();
  int _i = 0;
  bool _sound = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await Prefs.getInstance();
    List<IntroWord> words = const [];
    try {
      words = await EpisodeWordIntro.wordsOf(widget.dialogue);
    } catch (_) {}
    if (!mounted) return;
    if (words.isEmpty) {
      widget.onDone();
      return;
    }
    setState(() {
      _sound = p.getBool(EpisodeWordIntro._soundKey) ?? true;
      _words = words;
    });
    _say(0);
  }

  void _say(int i) {
    final w = _words;
    if (_sound && w != null && i < w.length) TtsService.instance.speak(w[i].word);
  }

  Future<void> _toggleSound() async {
    setState(() => _sound = !_sound);
    (await Prefs.getInstance()).setBool(EpisodeWordIntro._soundKey, _sound);
    if (_sound) {
      _say(_i);
    } else {
      TtsService.instance.stop();
    }
  }

  void _next() {
    if (_i >= _words!.length - 1) {
      _finish();
    } else {
      _page.nextPage(duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
    }
  }

  void _finish() {
    TtsService.instance.stop();
    widget.onDone();
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = _words;
    if (words == null) return const Center(child: CircularProgressIndicator(color: AppColors.brand));
    final last = _i >= words.length - 1;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 10, 0),
        child: Row(children: [
          Text(trf('새 단어 {0} / {1}', [_i + 1, words.length]),
              key: const ValueKey('word-intro-count'), style: AppFonts.uiText(size: 14, weight: FontWeight.w800, color: AppColors.mo)),
          const Spacer(),
          IconButton(
            key: const ValueKey('word-intro-sound'),
            tooltip: _sound ? tr('소리 끄기') : tr('소리 켜기'),
            onPressed: _toggleSound,
            icon: Icon(_sound ? Icons.volume_up_rounded : Icons.volume_off_rounded, color: _sound ? AppColors.brand : AppColors.muted),
          ),
          TextButton(
            key: const ValueKey('word-intro-skip'),
            onPressed: _finish,
            child: Text(tr('건너뛰기'), style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)),
          ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 2, 18, 0),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(value: (_i + 1) / words.length, minHeight: 5, backgroundColor: AppColors.line, color: AppColors.brand),
        ),
      ),
      Expanded(
        child: PageView.builder(
          controller: _page,
          itemCount: words.length,
          onPageChanged: (i) {
            setState(() => _i = i);
            _say(i);
          },
          itemBuilder: (context, i) => _WordCard(words[i], onTap: () => TtsService.instance.speak(words[i].word)),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton(
            key: const ValueKey('word-intro-next'),
            onPressed: _next,
            style: FilledButton.styleFrom(backgroundColor: AppColors.mo, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: Text(last ? tr('문법 한 장 보기') : tr('다음'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          ),
        ),
      ),
    ]);
  }
}

class _WordCard extends StatelessWidget {
  final IntroWord w;
  final VoidCallback onTap;
  const _WordCard(this.w, {required this.onTap});

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
              decoration: BoxDecoration(color: AppColors.xuanZhiDeep, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(16)),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (w.url != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(w.url!, height: 190, fit: BoxFit.contain, errorBuilder: (_, _, _) => const SizedBox.shrink()),
                  ),
                  const SizedBox(height: 16),
                ],
                Text(w.word, textAlign: TextAlign.center, style: AppFonts.zhText(size: 40, weight: FontWeight.w800, height: 1.2)),
                if (w.pinyin.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(w.pinyin, textAlign: TextAlign.center, style: AppFonts.pinyinText(size: 17, weight: FontWeight.w700, color: AppColors.zhuHongDeep)),
                ],
                const SizedBox(height: 12),
                Text(trw(w.word, w.ko), textAlign: TextAlign.center, style: AppFonts.uiText(size: 18, weight: FontWeight.w700, color: AppColors.moLight, height: 1.35)),
                const SizedBox(height: 14),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.touch_app_rounded, size: 14, color: AppColors.muted),
                  const SizedBox(width: 4),
                  Text(tr('누르면 다시 들려줘요'), style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
                ]),
              ]),
            ),
          ),
        ),
      );
}
