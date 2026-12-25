import 'dart:convert';

import 'package:flutter/material.dart' hide Text;

import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/theme.dart';
import '../services/dialogue_audio.dart';
import '../services/dialogue_service.dart';
import '../services/learner_prefs.dart';
import '../services/script_sync.dart';

class GrammarPoint {
  final String id, title, ko;
  final List<String> words;
  const GrammarPoint(this.id, this.title, this.ko, this.words);
}

/// 그 편에서 뽑은 문법 사항 하나 + 그 말이 처음 나온 대사.
class GrammarHit {
  final GrammarPoint point;
  final DialogueTurn turn;
  final int count;
  const GrammarHit(this.point, this.turn, this.count);
}

/// 회화 앞의 「문법 한 장」 — 새 단어 다음에, 이 편 대사에 나오는 문법 사항을 짧게 보여 준다(2026-12-03).
/// 많이 나오는 것부터 [max]개. 같은 사항이 편마다 되풀이해 나오는 것이 뜻한 바다.
/// 표 = `assets/data/grammar/points_zh.json`(서버 원고 우선).
class EpisodeGrammarIntro extends StatefulWidget {
  final Dialogue dialogue;
  final VoidCallback onDone;
  const EpisodeGrammarIntro({super.key, required this.dialogue, required this.onDone});

  static const max = 5;
  static List<GrammarPoint>? _points;
  static void clear() => _points = null;
  static String note = '';

  static List<GrammarPoint> parse(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    note = j['note'] as String? ?? '';
    return [
      for (final p in (j['points'] as List).cast<Map<String, dynamic>>())
        GrammarPoint(p['id'] as String, p['title'] as String, p['ko'] as String, (p['words'] as List).cast<String>()),
    ];
  }

  static Future<List<GrammarPoint>> points() async => _points ??= parse(await ScriptSync.instance.load('grammar/points_zh.json'));

  /// 이 편의 문법 사항 — 나온 줄 수가 많은 것부터, 같으면 표의 차례대로.
  /// 낱말 단위(lemmas)가 있으면 그것으로 맞추고(「别」가 「特别」에 걸리지 않게), 없는 줄은 글자로 찾는다.
  static List<GrammarHit> hitsOf(Dialogue d, List<GrammarPoint> points) {
    final hits = <GrammarHit>[];
    for (final p in points) {
      DialogueTurn? first;
      var n = 0;
      for (final t in d.turns) {
        final toks = {for (final l in t.lemmas) l.base, for (final l in t.lemmas) l.surface};
        final found = toks.isNotEmpty ? p.words.any(toks.contains) : p.words.any(t.zh.contains);
        if (!found) continue;
        n++;
        first ??= t;
      }
      if (first != null) hits.add(GrammarHit(p, first, n));
    }
    final order = {for (var i = 0; i < points.length; i++) points[i].id: i};
    hits.sort((a, b) => a.count != b.count ? b.count.compareTo(a.count) : order[a.point.id]!.compareTo(order[b.point.id]!));
    return hits.take(max).toList();
  }

  @override
  State<EpisodeGrammarIntro> createState() => _EpisodeGrammarIntroState();
}

class _EpisodeGrammarIntroState extends State<EpisodeGrammarIntro> {
  List<GrammarHit>? _hits;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    List<GrammarHit> hits = const [];
    try {
      hits = EpisodeGrammarIntro.hitsOf(widget.dialogue, await EpisodeGrammarIntro.points());
    } catch (_) {}
    if (!mounted) return;
    if (hits.isEmpty) {
      widget.onDone();
      return;
    }
    setState(() => _hits = hits);
  }

  @override
  Widget build(BuildContext context) {
    final hits = _hits;
    if (hits == null) return const Center(child: CircularProgressIndicator(color: AppColors.brand));
    return Column(children: [
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
          children: [
            Text(tr('문법 한 장'), key: const ValueKey('grammar-intro-title'), style: AppFonts.titleText(size: 19)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.jinBright.withValues(alpha: 0.28), borderRadius: BorderRadius.circular(10)),
              child: Text((EpisodeGrammarIntro.note.isEmpty ? tr('외우지 마세요. 한 번 읽고 넘어가면 됩니다.') : tr(EpisodeGrammarIntro.note)),
                  style: AppFonts.uiText(size: 13.5, color: AppColors.mo, height: 1.5)),
            ),
            const SizedBox(height: 12),
            for (final h in hits) _card(h),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton(
            key: const ValueKey('grammar-intro-next'),
            onPressed: widget.onDone,
            style: FilledButton.styleFrom(backgroundColor: AppColors.mo, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: Text(tr('회화 보기'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          ),
        ),
      ),
    ]);
  }

  Widget _card(GrammarHit h) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(color: AppColors.xuanZhiDeep, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(h.point.title, style: AppFonts.zhText(size: 20, weight: FontWeight.w800, color: AppColors.zhuHongDeep, height: 1.25)),
          const SizedBox(height: 4),
          Text(h.point.ko, style: AppFonts.uiText(size: 13.5, color: AppColors.mo, height: 1.5)),
          const SizedBox(height: 8),
          InkWell(
            onTap: () => speakTurn(widget.dialogue, h.turn),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Padding(padding: EdgeInsets.only(top: 3, right: 6), child: Icon(Icons.volume_up_rounded, size: 16, color: AppColors.muted)),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(LearnerPrefs.fill(h.turn.zh), style: AppFonts.zhText(size: 16, weight: FontWeight.w600)),
                  if (h.turn.pinyin.isNotEmpty) Text(LearnerPrefs.fill(h.turn.pinyin), style: AppFonts.pinyinText()),
                  Text(LearnerPrefs.fill(h.turn.ko), style: AppFonts.uiText(size: 13)),
                ]),
              ),
            ]),
          ),
        ]),
      );
}
