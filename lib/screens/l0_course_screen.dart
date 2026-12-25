import 'dart:convert';
import '../services/script_sync.dart';

import 'package:flutter/material.dart' hide Text;

import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/pane.dart';
import '../core/prefs.dart';
import '../core/theme.dart';
import '../data/usage_pages.dart';
import '../services/dialogue_audio.dart';
import '../widgets/l0_map.dart';
import '../widgets/tone_pinyin.dart';

/// 토크버스 커리큘럼 L0 — 자주 쓰는 문장. 하루 20문장, 2일째부터는 맨 위에서 전날까지의 문장을 누적 복습한다.
/// (uk 공지 2026-12-02, 베트남어앱 「L0 자주 쓰는 문장」이 본보기.) 자료 `assets/data/sentences/zh_l0_sentences.json`(tools/l0/build_l0.py).
/// 누적 복습 = 플래시카드: 한국어 뜻을 보고 말해 본 뒤 뒤집어, 아는 문장만 체크한다. 달성률은 낮아도 그대로 보여 주고 칭찬만 한다.
/// 음성: 서버 음성 목록에 그 문장 녹음(episode `l0_…`)이 있으면 녹음, 없으면 기기 TTS.
class L0Item {
  final String id, zh, pinyin, ko;
  const L0Item(this.id, this.zh, this.pinyin, this.ko);
}

/// 상황 묶음 하나(지도 장소에 걸림) — `assets/data/sentences/zh_l0_bundles.json`(서버 원고 우선). uk 12-13 L0_MAP_GUIDE.
class L0Bundle {
  final String id, title, place;
  final List<String> ids;
  const L0Bundle(this.id, this.title, this.place, this.ids);

  static List<L0Bundle> parse(String raw) => [
        for (final b in ((jsonDecode(raw) as Map<String, dynamic>)['sets'] as List).cast<Map<String, dynamic>>())
          L0Bundle(b['id'] as String, b['title'] as String, b['place'] as String, [for (final x in b['ids'] as List) '$x']),
      ];

  static Future<List<L0Bundle>>? _f;
  static void clear() => _f = null;
  static Future<List<L0Bundle>> load() => _f ??= ScriptSync.instance.load('sentences/zh_l0_bundles.json').then(parse).catchError((Object _) => const <L0Bundle>[]);
}

class L0Data {
  static const perDay = 20;
  static const asset = 'assets/data/sentences/zh_l0_sentences.json';
  static const _kDone = 'l0_done';
  static const _kRate = 'l0_rate';
  static const _kBundles = 'l0_bundles_done';
  static Future<List<L0Item>>? _f;
  static void clear() => _f = null;

  // 서버 원고 우선 — 문장을 고치거나 늘려 올리면 새 빌드 없이 바뀐다(2026-12-03).
  static Future<List<L0Item>> load() => _f ??= ScriptSync.instance.load(asset.substring('assets/data/'.length)).then(parse);

  static List<L0Item> parse(String raw) => [
        for (final s in (jsonDecode(raw) as Map<String, dynamic>)['sets'] as List)
          for (final x in (s as Map<String, dynamic>)['sentences'] as List)
            L0Item(x['id'] as String, x['zh'] as String, x['pinyin'] as String? ?? '', x['ko'] as String? ?? ''),
      ];

  static int dayCount(List<L0Item> all) => (all.length / perDay).ceil();

  /// [day] 는 1부터.
  static List<L0Item> ofDay(List<L0Item> all, int day) {
    final a = (day - 1) * perDay;
    return a >= all.length ? const [] : all.sublist(a, (a + perDay).clamp(0, all.length));
  }

  /// [day] 전날까지의 문장(누적 복습 묶음).
  static List<L0Item> before(List<L0Item> all, int day) => all.sublist(0, ((day - 1) * perDay).clamp(0, all.length));

  static Future<Set<int>> done() async =>
      ((await Prefs.getInstance()).getStringList(_kDone) ?? const []).map(int.tryParse).whereType<int>().toSet();

  static Future<void> markDone(int day) async {
    final p = await Prefs.getInstance();
    final s = (p.getStringList(_kDone) ?? <String>[]).toSet()..add('$day');
    await p.setStringList(_kDone, s.toList());
  }

  /// 끝낸 상황 묶음 id(지도 핀의 「끝낸 묶음/전체」).
  static Future<Set<String>> bundlesDone() async => ((await Prefs.getInstance()).getStringList(_kBundles) ?? const []).toSet();

  static Future<void> markBundleDone(String id) async {
    final p = await Prefs.getInstance();
    await p.setStringList(_kBundles, {...?p.getStringList(_kBundles), id}.toList());
  }

  /// 날마다의 누적 복습 달성률(%) — 가장 최근 것만 남긴다.
  static Future<Map<int, int>> rates() async {
    final raw = (await Prefs.getInstance()).getString(_kRate);
    if (raw == null) return {};
    try {
      return (jsonDecode(raw) as Map).map((k, v) => MapEntry(int.parse('$k'), (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  static Future<void> saveRate(int day, int pct) async {
    final m = await rates()..[day] = pct;
    await (await Prefs.getInstance()).setString(_kRate, jsonEncode(m.map((k, v) => MapEntry('$k', v))));
  }

  static int percent(int known, int seen) => seen == 0 ? 0 : (known * 100 / seen).round();

  /// 달성률에 붙이는 한마디 — 낮아도 나무라지 않는다.
  static String praise(int pct) => pct >= 90
      ? '거의 다 입에 붙었어요. 대단해요!'
      : pct >= 60
          ? '절반을 훌쩍 넘겼어요. 잘하고 있어요!'
          : '오늘도 복습한 것만으로 충분히 잘했어요!';
}

class L0CourseScreen extends StatefulWidget {
  const L0CourseScreen({super.key});

  @override
  State<L0CourseScreen> createState() => _L0CourseScreenState();
}

class _L0CourseScreenState extends State<L0CourseScreen> {
  List<L0Item>? _all;
  Set<int> _done = {};
  Map<int, int> _rates = {};
  List<L0Place> _places = const [];
  List<L0Bundle> _bundles = const [];
  Set<String> _bDone = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await L0Data.load();
    final done = await L0Data.done();
    final rates = await L0Data.rates();
    final pl = await L0Place.load(), bu = await L0Bundle.load(), bd = await L0Data.bundlesDone();
    if (mounted) {
      setState(() {
        _places = pl;
        _bundles = bu;
        _bDone = bd;
        _all = all;
        _done = done;
        _rates = rates;
      });
    }
  }

  Future<void> _open(int day) async {
    await openPane(context, (_) => L0DayScreen(day: day));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final all = _all;
    return Scaffold(
      backgroundColor: AppColors.xuanZhi,
      appBar: AppBar(title: Text(tr('자주 쓰는 문장'))),
      body: all == null
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              top: false,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  Text(tr('중국어 화자가 가장 많이 쓰는 문장을 하루 20개씩 익혀요. 2일째부터는 전날까지의 문장을 먼저 복습해요.'),
                      style: AppFonts.uiText(size: 13.5, height: 1.55)),
                  const SizedBox(height: 6),
                  Text(trf('{0}/{1}일 마침 · 문장 {2}개', [_done.length, L0Data.dayCount(all), all.length]),
                      style: AppFonts.captionText(size: 12, weight: FontWeight.w600, color: AppColors.zhuHongDeep)),
                  if (_places.isNotEmpty && _bundles.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(tr('상황 지도 · 장소를 누르면 그곳에서 쓰는 문장'), style: AppFonts.captionText(size: 12.5, weight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    L0PlaceMap(
                      key: const ValueKey('l0-map'),
                      places: _places,
                      done: {for (final p in _places) p.id: _bundles.where((b) => b.place == p.id && _bDone.contains(b.id)).length},
                      total: {for (final p in _places) p.id: _bundles.where((b) => b.place == p.id).length},
                      onTap: (p) => _openPlace(all, p),
                    ),
                  ],
                  const SizedBox(height: 12),
                  for (var d = 1; d <= L0Data.dayCount(all); d++) _dayCard(all, d),
                ],
              ),
            ),
    );
  }

  /// 장소를 누르면 그 장소의 묶음 목록(하나뿐이면 바로 연다).
  Future<void> _openPlace(List<L0Item> all, L0Place p) async {
    final bs = _bundles.where((b) => b.place == p.id).toList();
    if (bs.isEmpty) return;
    L0Bundle? pick = bs.length == 1 ? bs.first : null;
    pick ??= await showModalBottomSheet<L0Bundle>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.xuanZhi,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${p.emoji} ${tr(p.name)}', style: AppFonts.titleText(size: 17)),
          const SizedBox(height: 6),
          for (final b in bs)
            ListTile(
              leading: Icon(_bDone.contains(b.id) ? Icons.check_circle : Icons.circle_outlined, color: _bDone.contains(b.id) ? AppColors.feiCui : AppColors.muted),
              title: Text(tr(b.title), style: AppFonts.uiText(size: 15, weight: FontWeight.w700, color: AppColors.mo)),
              subtitle: Text(trf('문장 {0}개', [b.ids.length])),
              trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
              onTap: () => Navigator.pop(c, b),
            ),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (pick == null || !mounted) return;
    final byId = {for (final x in all) x.id: x};
    final items = [for (final id in pick.ids) ?byId[id]];
    await openPane(context, (_) => L0DayScreen(day: 0, bundle: pick, items: items));
    _load();
  }

  Widget _dayCard(List<L0Item> all, int day) {
    final items = L0Data.ofDay(all, day);
    final done = _done.contains(day);
    final rate = _rates[day];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: done ? AppColors.xuanZhiDeep : AppColors.xuanZhi,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: AppColors.line)),
        child: InkWell(
          key: ValueKey('l0-day-$day'),
          borderRadius: BorderRadius.circular(10),
          onTap: () => _open(day),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(trf('{0}일째', [day]), style: AppFonts.uiText(size: 15, weight: FontWeight.w700, color: AppColors.mo)),
                  const SizedBox(height: 2),
                  Text(items.isEmpty ? '' : '${items.first.zh}  ${items.length > 1 ? items[1].zh : ''}',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: AppFonts.zhText(size: 13.5, color: AppColors.moLight)),
                  const SizedBox(height: 2),
                  Text(
                    [
                      trf('문장 {0}개', [items.length]),
                      if (day > 1) trf('누적 복습 {0}개', [L0Data.before(all, day).length]),
                      if (rate != null) trf('달성률 {0}%', [rate]),
                    ].join(' · '),
                    style: AppFonts.captionText(size: 11.5),
                  ),
                ]),
              ),
              Icon(done ? Icons.check_circle : Icons.chevron_right, color: done ? AppColors.feiCui : AppColors.muted, size: 22),
            ]),
          ),
        ),
      ),
    );
  }
}

/// 하루치 화면: (2일째부터) 누적 복습 → 달성률 → 오늘 문장 20개 → 마침.
class L0DayScreen extends StatefulWidget {
  final int day;
  /// 지도에서 연 상황 묶음(있으면 [items] 만 보이고, 마치면 묶음을 끝낸 것으로 적는다 — 날짜 기록은 건드리지 않음).
  final L0Bundle? bundle;
  final List<L0Item>? items;
  const L0DayScreen({super.key, required this.day, this.bundle, this.items});

  @override
  State<L0DayScreen> createState() => _L0DayScreenState();
}

enum _Step { review, result, today }

class _L0DayScreenState extends State<L0DayScreen> {
  List<L0Item> _today = const [];
  List<L0Item> _review = const [];
  bool _ready = false;
  _Step _step = _Step.today;
  int _at = 0; // 복습 카드 위치
  bool _flipped = false;
  int _seen = 0, _known = 0;

  @override
  void initState() {
    super.initState();
    if (widget.bundle != null) {
      UsagePages.view('l0/bundle/${widget.bundle!.id}'); // 열람 기록
      _today = widget.items ?? const [];
      _ready = true;
      return;
    }
    UsagePages.view(UsagePages.l0(widget.day)); // 열람 기록
    L0Data.load().then((all) {
      if (!mounted) return;
      setState(() {
        _today = L0Data.ofDay(all, widget.day);
        _review = L0Data.before(all, widget.day);
        _step = _review.isEmpty ? _Step.today : _Step.review;
        _ready = true;
      });
    });
  }

  void _say(String zh) => speakL0(zh); // 녹음이 올라와 있으면 녹음, 없으면 기기 음성

  void _answer(bool known) {
    setState(() {
      _seen++;
      if (known) _known++;
      _flipped = false;
      if (_at + 1 >= _review.length) {
        _finishReview();
      } else {
        _at++;
      }
    });
  }

  void _finishReview() {
    _step = _Step.result;
    if (_seen > 0) L0Data.saveRate(widget.day, L0Data.percent(_known, _seen));
  }

  Future<void> _finishDay() async {
    if (widget.bundle != null) {
      await L0Data.markBundleDone(widget.bundle!.id);
    } else {
      await L0Data.markDone(widget.day);
    }
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.xuanZhi,
      appBar: AppBar(
        title: Text(widget.bundle != null ? tr(widget.bundle!.title) : trf('{0}일째', [widget.day])),
        actions: [
          if (_ready && _step == _Step.review)
            TextButton(
              key: const ValueKey('l0-show-rate'),
              onPressed: () => setState(_finishReview),
              child: Text(tr('달성률 보기')),
            ),
        ],
      ),
      body: !_ready
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              top: false,
              child: switch (_step) {
                _Step.review => _reviewBody(),
                _Step.result => _resultBody(),
                _Step.today => _todayBody(),
              },
            ),
    );
  }

  Widget _reviewBody() {
    final it = _review[_at];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(trf('누적 복습 {0}/{1}', [_at + 1, _review.length]),
            style: AppFonts.captionText(size: 12, weight: FontWeight.w600, color: AppColors.zhuHongDeep)),
        const SizedBox(height: 4),
        Text(tr('뜻을 보고 중국어로 말해 본 뒤 카드를 뒤집으세요. 아는 문장만 「알아요」를 누릅니다.'), style: AppFonts.captionText(size: 12)),
        const SizedBox(height: 12),
        Expanded(
          child: Material(
            color: AppColors.xuanZhiDeep,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppColors.line)),
            child: InkWell(
              key: const ValueKey('l0-card'),
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                setState(() => _flipped = !_flipped);
                if (_flipped) _say(it.zh);
              },
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(it.ko, textAlign: TextAlign.center, style: AppFonts.uiText(size: 19, weight: FontWeight.w600, color: AppColors.mo, height: 1.45)),
                    if (_flipped) ...[
                      const SizedBox(height: 18),
                      Text(it.zh, textAlign: TextAlign.center, style: AppFonts.zhText(size: 26, weight: FontWeight.w600, height: 1.35)),
                      const SizedBox(height: 6),
                      TonePinyinText(it.pinyin, size: 15, textAlign: TextAlign.center),
                    ] else ...[
                      const SizedBox(height: 18),
                      Text(tr('눌러서 뒤집기'), style: AppFonts.captionText(size: 12)),
                    ],
                  ]),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: OutlinedButton(
              key: const ValueKey('l0-not-yet'),
              onPressed: () => _answer(false),
              child: Text(tr('아직')),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              key: const ValueKey('l0-known'),
              onPressed: () => _answer(true),
              child: Text(tr('알아요')),
            ),
          ),
        ]),
      ]),
    );
  }

  Widget _resultBody() {
    final pct = L0Data.percent(_known, _seen);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(tr('누적 복습 달성률'), textAlign: TextAlign.center, style: AppFonts.captionText(size: 13, weight: FontWeight.w600)),
        const SizedBox(height: 8),
        Text('$pct%', textAlign: TextAlign.center, style: AppFonts.titleText(size: 44, color: AppColors.zhuHongDeep)),
        const SizedBox(height: 4),
        Text(trf('복습한 문장 {0}개 가운데 {1}개를 알아요', [_seen, _known]), textAlign: TextAlign.center, style: AppFonts.uiText(size: 13.5)),
        const SizedBox(height: 14),
        Text(tr(L0Data.praise(pct)), textAlign: TextAlign.center, style: AppFonts.uiText(size: 15, weight: FontWeight.w600, color: AppColors.mo)),
        const Spacer(),
        FilledButton(
          key: const ValueKey('l0-to-today'),
          onPressed: () => setState(() => _step = _Step.today),
          child: Text(tr('오늘 문장 보기')),
        ),
      ]),
    );
  }

  Widget _todayBody() {
    return Column(children: [
      Expanded(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          itemCount: _today.length + 1,
          separatorBuilder: (_, _) => const Divider(height: 1, color: AppColors.line),
          itemBuilder: (_, i) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(tr('오늘 문장 — 누르면 소리로 들려줘요. 따라 말해 보세요.'), style: AppFonts.captionText(size: 12)),
              );
            }
            final it = _today[i - 1];
            return InkWell(
              key: ValueKey('l0-${it.id}'),
              onTap: () => _say(it.zh),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(width: 26, child: Text('$i', style: AppFonts.captionText(size: 12, weight: FontWeight.w600))),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(it.zh, style: AppFonts.zhText(size: 19, weight: FontWeight.w600, height: 1.3)),
                      const SizedBox(height: 2),
                      TonePinyinText(it.pinyin, size: 13),
                      const SizedBox(height: 2),
                      Text(it.ko, style: AppFonts.uiText(size: 13.5)),
                    ]),
                  ),
                  const Padding(padding: EdgeInsets.only(left: 6, top: 2), child: Icon(Icons.volume_up_outlined, size: 18, color: AppColors.muted)),
                ]),
              ),
            );
          },
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            key: const ValueKey('l0-finish'),
            onPressed: _finishDay,
            child: Text(tr('마침')),
          ),
        ),
      ),
    ]);
  }
}
