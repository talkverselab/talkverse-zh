import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../core/embed_env.dart';
import '../core/l10n.dart';
import '../core/prefs.dart';
import '../data/entitlement.dart';
import 'dialogue_service.dart';
import 'learner_prefs.dart';

/// 토크버스 커리큘럼 — 전 언어 공통 기준(`~/talkverse/CURRICULUM_SPEC.md`, 2026-11-22).
///
/// 회화 레벨(R0~R4)에서 학습자가 다이얼로그 3·5·10편을 골라 코스로 묶고 → 편마다 듣기·확인 문제 → 코스 시험 80% 이상이면 통과.
/// 틀린 문제·연습한 줄은 간격 반복(1일 → 3일 → 7일) 복습 대기열에. 하루 목표(새 편 1·2·3 + 복습)와 연속 일수.
/// 저장 = 기기(`curriculum_v1`, 키 이름은 전 언어 같게 — Prefs 가 언어 접두를 붙인다). 서버 동기화는 나중에 uk 가 붙인다.

/// 간격 반복 간격(일). 맞히면 다음 간격, 틀리면 처음(1일)으로. 마지막(7일)을 맞히면 대기열에서 졸업.
const kReviewSteps = [1, 3, 7];

/// 통과 기준(%) — 사용자 원문 「80% 이상이 넘으면 코스가 넘어가고」.
const kPassPercent = 80;
const kPickDefault = [3, 5, 10];
const kDailyDefault = {1: 1, 2: 2, 3: 3};

/// 판 JSON 의 pick·pass·daily(§12 덧붙임 — 「커리큘럼 내용은 모두 DB 에서」). 없거나 이상하면 기본값.
List<int> _pick(Object? v) {
  final l = [for (final x in (v is List ? v : const [])) if (x is num && x > 0) x.toInt()];
  return l.isEmpty ? kPickDefault : l;
}

int _pass(Object? v) => v is num && v > 0 && v <= 100 ? v.toInt() : kPassPercent;

Map<int, int> _daily(Object? v) {
  if (v is! Map) return kDailyDefault;
  int g(String k, int d) => v[k] is num && (v[k] as num) > 0 ? (v[k] as num).toInt() : d;
  return {1: g('light', 1), 2: g('normal', 2), 3: g('focus', 3)};
}

/// 점수 = 정답 수 / 문제 수, 소수점 버림.
int scorePercent(int correct, int total) => total <= 0 ? 0 : (correct * 100) ~/ total;
bool isPass(int correct, int total) => scorePercent(correct, total) >= kPassPercent;

String ymd(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime parseYmd(String s) {
  final p = s.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}
String addDays(String day, int n) {
  final d = parseYmd(day);
  return ymd(DateTime(d.year, d.month, d.day + n));
}

/// 복습 한 줄. lineId = `<편id>#<턴번호>`.
class ReviewItem {
  final String lineId;
  String due; // yyyy-MM-dd
  int step; // kReviewSteps 의 몇 번째 간격까지 왔나
  ReviewItem(this.lineId, this.due, this.step);
  factory ReviewItem.fromJson(Map j) => ReviewItem('${j['lineId']}', '${j['due']}', (j['step'] as num?)?.toInt() ?? 0);
  Map<String, dynamic> toJson() => {'lineId': lineId, 'due': due, 'step': step};
  String get dialogueId => lineId.split('#').first;
  int get turn => int.tryParse(lineId.split('#').last) ?? 0;
}

class Course {
  final String id;
  final List<String> dialogueIds;
  final List<String> practiced;
  final List<int> examScores;
  String? passedAt;
  Course(this.id, this.dialogueIds, {List<String>? practiced, List<int>? examScores, this.passedAt})
      : practiced = practiced ?? [],
        examScores = examScores ?? [];
  factory Course.fromJson(Map j) => Course(
        '${j['id']}',
        [for (final x in (j['dialogueIds'] as List? ?? const [])) '$x'],
        practiced: [for (final x in (j['practiced'] as List? ?? const [])) '$x'],
        examScores: [for (final x in (j['examScores'] as List? ?? const [])) (x as num).toInt()],
        passedAt: j['passedAt'] as String?,
      );
  Map<String, dynamic> toJson() => {'id': id, 'dialogueIds': dialogueIds, 'practiced': practiced, 'examScores': examScores, 'passedAt': passedAt};
  bool get allPracticed => dialogueIds.every(practiced.contains);
  bool get passed => passedAt != null;
}

/// `curriculum_v1` 한 벌. 기준 형식 + `today`(오늘 한 양 — 홈 카드 진행 막대용, 기준 문서에 없는 칸이라 uk 에 알림).
class CurriculumState {
  String? level;
  int dailyGoal; // 하루 목표 칸: 1 가볍게 · 2 보통 · 3 집중 — 실제 새 편 수는 [dailyMap](판의 daily)
  Map<int, int> dailyMap = kDailyDefault; // 저장 안 함 — 서비스가 지금 단계의 판 값으로 채움
  int passPercent = kPassPercent; // 저장 안 함 — 지금 단계의 판 pass
  Course? course;
  final List<String> passedDialogues;
  final List<ReviewItem> review;
  int streakCount;
  String? streakLastDay;
  String? todayDay;
  int todayNew, todayReview;

  CurriculumState({
    this.level,
    this.dailyGoal = 2,
    this.course,
    List<String>? passedDialogues,
    List<ReviewItem>? review,
    this.streakCount = 0,
    this.streakLastDay,
    this.todayDay,
    this.todayNew = 0,
    this.todayReview = 0,
  })  : passedDialogues = passedDialogues ?? [],
        review = review ?? [];

  factory CurriculumState.fromJson(Map j) {
    final st = (j['streak'] as Map?) ?? const {};
    final td = (j['today'] as Map?) ?? const {};
    return CurriculumState(
      level: j['level'] as String?,
      dailyGoal: (j['dailyGoal'] as num?)?.toInt() ?? 2,
      course: j['course'] is Map ? Course.fromJson(j['course'] as Map) : null,
      passedDialogues: [for (final x in (j['passedDialogues'] as List? ?? const [])) '$x'],
      review: [for (final x in (j['review'] as List? ?? const [])) if (x is Map) ReviewItem.fromJson(x)],
      streakCount: (st['count'] as num?)?.toInt() ?? 0,
      streakLastDay: st['lastDay'] as String?,
      todayDay: td['day'] as String?,
      todayNew: (td['new'] as num?)?.toInt() ?? 0,
      todayReview: (td['review'] as num?)?.toInt() ?? 0,
    );
  }
  Map<String, dynamic> toJson() => {
        'level': level,
        'dailyGoal': dailyGoal,
        'course': course?.toJson(),
        'passedDialogues': passedDialogues,
        'review': [for (final r in review) r.toJson()],
        'streak': {'count': streakCount, 'lastDay': streakLastDay},
        'today': {'day': todayDay, 'new': todayNew, 'review': todayReview},
      };

  void _rollDay(String today) {
    if (todayDay == today) return;
    todayDay = today;
    todayNew = 0;
    todayReview = 0;
  }

  /// 오늘 복습할 줄(기한이 오늘이거나 지난 것).
  List<ReviewItem> dueReview(String today) => review.where((r) => r.due.compareTo(today) <= 0).toList();

  /// 오늘 남은 새 편 수.
  int newLeft(String today) => max(0, (dailyMap[dailyGoal] ?? dailyGoal) - (todayDay == today ? todayNew : 0));

  /// 오늘 분량을 다 했나(복습 0 + 새 편 목표 채움).
  bool dayDone(String today) => dueReview(today).isEmpty && newLeft(today) == 0;

  /// 줄을 대기열에 넣는다(이미 있으면 그대로). 내일부터.
  void enqueue(String lineId, String today) {
    if (review.any((r) => r.lineId == lineId)) return;
    review.add(ReviewItem(lineId, addDays(today, kReviewSteps[0]), 0));
  }

  /// 복습·연습 문제 한 개의 결과. 맞히면 다음 간격(마지막을 맞히면 졸업), 틀리면 1일 뒤 처음 간격으로.
  void grade(String lineId, bool correct, String today, {bool countReview = true}) {
    _rollDay(today);
    final i = review.indexWhere((r) => r.lineId == lineId);
    if (countReview && i >= 0 && review[i].due.compareTo(today) <= 0) todayReview++;
    if (!correct) {
      if (i >= 0) {
        review[i]
          ..step = 0
          ..due = addDays(today, kReviewSteps[0]);
      } else {
        review.add(ReviewItem(lineId, addDays(today, kReviewSteps[0]), 0));
      }
      _touchStreak(today);
      return;
    }
    if (i < 0) return _touchStreak(today);
    final next = review[i].step + 1;
    if (next >= kReviewSteps.length) {
      review.removeAt(i);
    } else {
      review[i]
        ..step = next
        ..due = addDays(today, kReviewSteps[next]);
    }
    _touchStreak(today);
  }

  /// 편 연습을 마침 — 코스의 연습 표시 + 오늘 새 편 +1 + 그 편 줄을 대기열에.
  void markPracticed(String dialogueId, Iterable<int> turns, String today) {
    _rollDay(today);
    final c = course;
    if (c != null && c.dialogueIds.contains(dialogueId) && !c.practiced.contains(dialogueId)) {
      c.practiced.add(dialogueId);
      todayNew++;
    }
    for (final t in turns) {
      enqueue('$dialogueId#$t', today);
    }
    _touchStreak(today);
  }

  /// 코스 시험 결과. 통과면 코스 완료·통과 편 기록, 아니면 틀린 편의 연습 표시를 지워 다시 연습하게.
  bool recordExam(int correct, int total, Set<String> wrongDialogues, String today) {
    final c = course;
    if (c == null) return false;
    final s = scorePercent(correct, total);
    c.examScores.add(s);
    if (s >= passPercent) {
      c.passedAt = today;
      for (final id in c.dialogueIds) {
        if (!passedDialogues.contains(id)) passedDialogues.add(id);
      }
      return true;
    }
    c.practiced.removeWhere(wrongDialogues.contains);
    return false;
  }

  /// 오늘 분량을 처음 다 했을 때 연속 일수를 올린다(어제도 했으면 +1, 아니면 1).
  void _touchStreak(String today) {
    if (!dayDone(today) || streakLastDay == today) return;
    streakCount = streakLastDay == addDays(today, -1) ? streakCount + 1 : 1;
    streakLastDay = today;
  }

  /// 화면에 보일 연속 일수(어제·오늘 끊기지 않았을 때만).
  int streakShown(String today) => streakLastDay == today || streakLastDay == addDays(today, -1) ? streakCount : 0;
}

/// 확인 문제 한 개.
class CurQuestion {
  final String dialogueId;
  final int turn;
  final String kind; // meaning · blank
  final String prompt; // 보여 줄 줄(빈칸이면 ＿＿ 가 들어간 글)
  final String hint; // 아래 작은 글(뜻 고르기 = 없음, 빈칸 = 우리말 뜻)
  final List<String> choices;
  final int answer;
  const CurQuestion(this.dialogueId, this.turn, this.kind, this.prompt, this.hint, this.choices, this.answer);
  String get lineId => '$dialogueId#$turn';
}

/// 편의 줄로 문제를 만든다 — 뜻 고르기(4지선다)와 빈칸 낱말 고르기를 번갈아. 줄 수만큼, 최대 [limit].
/// [pool] = 오답 보기를 뽑을 다른 편들(같은 레벨). 같은 [seed] 면 같은 문제.
List<CurQuestion> buildQuestions(Dialogue d, {required int limit, List<Dialogue> pool = const [], int seed = 0, Set<int>? onlyTurns}) {
  final rnd = Random(seed ^ d.id.hashCode);
  final turns = d.turns.where((t) => t.zh.trim().isNotEmpty && t.ko.trim().isNotEmpty && (onlyTurns == null || onlyTurns.contains(t.num))).toList()..shuffle(rnd);
  final kos = <String>{for (final t in d.turns) t.ko.trim(), for (final p in pool) for (final t in p.turns) t.ko.trim()}..removeWhere((s) => s.isEmpty);
  final words = <String>{for (final t in d.turns) for (final l in t.lemmas) l.surface, for (final p in pool) for (final t in p.turns) for (final l in t.lemmas) l.surface}
    ..removeWhere((s) => s.trim().isEmpty);
  final out = <CurQuestion>[];
  for (final t in turns) {
    if (out.length >= limit) break;
    final ja = LearnerPrefs.fill(t.zh).replaceAll(RegExp(r'[（(][^)）]*[)）]'), '').trim();
    final lem = t.lemmas.where((l) => l.surface.length >= 2 && ja.contains(l.surface)).toList();
    if (out.length.isOdd && lem.isNotEmpty && words.length >= 4) {
      final l = lem[rnd.nextInt(lem.length)];
      final wrong = (words.toList()..remove(l.surface)..shuffle(rnd)).take(3).toList();
      final ch = [l.surface, ...wrong]..shuffle(rnd);
      out.add(CurQuestion(d.id, t.num, 'blank', ja.replaceFirst(l.surface, '＿＿'), t.ko, ch, ch.indexOf(l.surface)));
      continue;
    }
    final right = t.ko.trim();
    final wrong = (kos.toList()..remove(right)..shuffle(rnd)).take(3).toList();
    if (wrong.length < 3) continue;
    final ch = [right, ...wrong]..shuffle(rnd);
    out.add(CurQuestion(d.id, t.num, 'meaning', ja, '', ch, ch.indexOf(right)));
  }
  return out;
}

/// 코스 시험 문제 수: 편당 최소 3, 전체 최대 30.
int examPerDialogue(int dialogues) => dialogues <= 0 ? 0 : max(3, min(10, 30 ~/ dialogues));

/// 추천으로 채우기: 아직 통과·선택 안 한 편에서 주제가 겹치지 않게 돌아가며.
List<String> recommend(List<Dialogue> levelList, Set<String> passed, Set<String> picked, int count) {
  final left = levelList.where((d) => !passed.contains(d.id) && !picked.contains(d.id)).toList();
  final byIsland = <String, List<Dialogue>>{};
  for (final d in left) {
    byIsland.putIfAbsent(d.island, () => []).add(d);
  }
  final usedIslands = <String>{
    for (final id in picked)
      for (final d in levelList)
        if (d.id == id) d.island
  };
  final out = <String>[];
  var round = 0;
  while (out.length + picked.length < count && byIsland.values.any((l) => l.length > round)) {
    for (final isl in [...byIsland.keys.where((k) => !usedIslands.contains(k)), ...byIsland.keys.where(usedIslands.contains)]) {
      if (out.length + picked.length >= count) break;
      final l = byIsland[isl]!;
      if (l.length > round) out.add(l[round].id);
    }
    round++;
  }
  return out;
}

/// 단계·준비 급수 하나(§12). key = 단계 번호('1'~'5') 또는 준비 급수 id('HSK1' 등).
class CurUnit {
  final String key, title, desc;
  final List<String> ids;
  final bool prep;
  final String wordSet; // 준비 급수의 단어 묶음(hsk1~4) — 앱 HSK 단어장 급수 칸
  final double wordMix; // 문제 중 단어 문제 비율(서버 값, 없으면 0.5)
  final List<int> pick; // 고를 편 수(서버 값, 없으면 3·5·10)
  final int pass; // 통과 점수(서버 값, 없으면 80)
  final Map<int, int> daily; // 하루 새 편 수: 1 가볍게 · 2 보통 · 3 집중(서버 light·normal·focus, 없으면 1·2·3)
  final bool free; // 이용권 없이 열림(서버 free, 없으면 1단계만 true·준비 급수 false — PAYWALL_SPEC §2)
  const CurUnit(this.key, this.title, this.desc, this.ids,
      {this.prep = false, this.wordSet = '', this.wordMix = 0.5, this.pick = kPickDefault, this.pass = kPassPercent, this.daily = kDailyDefault, this.free = false});
}

/// 커리큘럼 판(§12) — 서버 `GET https://talkverse.uk/api/curriculum/zh` 또는 앱 묶음 `assets/curriculum_zh.json`.
class CurriculumPlan {
  final int rev;
  final List<CurUnit> stages;
  final String prepTitle;
  final List<CurUnit> prepLevels;
  final int freeSteps; // 문법 스텝 무료 한도(서버, 없으면 2)
  final int freeSenseLevels; // 언어감각 급 무료 한도(서버, 없으면 1)
  const CurriculumPlan(this.rev, this.stages, this.prepTitle, this.prepLevels, {this.freeSteps = 2, this.freeSenseLevels = 5});

  static CurriculumPlan? parse(String raw) {
    try {
      final j = json.decode(raw) as Map;
      List<String> ids(Map m) => [for (final x in (m['dialogueIds'] as List? ?? const [])) '$x'];
      final st = [
        for (final m in (j['stages'] as List? ?? const []).whereType<Map>())
          CurUnit('${m['n']}', '${m['title'] ?? '${m['n']}단계'}', '${m['desc'] ?? ''}', ids(m), pick: _pick(m['pick']), pass: _pass(m['pass']), daily: _daily(m['daily']),
              free: m['free'] is bool ? m['free'] as bool : '${m['n']}' == '1'),
      ];
      final prep = (j['prep'] as List? ?? const []).whereType<Map>().toList();
      final pl = [
        for (final p in prep)
          for (final m in (p['levels'] as List? ?? const []).whereType<Map>()) CurUnit('${m['id']}', '${m['title'] ?? m['id']}', '', ids(m),
              prep: true, wordSet: '${m['wordSet'] ?? ''}', wordMix: ((m['wordMix'] as num?)?.toDouble() ?? 0.5).clamp(0.0, 0.9),
              pick: _pick(m['pick']), pass: _pass(m['pass']), daily: _daily(m['daily']), free: m['free'] == true),
      ];
      if (st.isEmpty) return null;
      return CurriculumPlan((j['rev'] as num?)?.toInt() ?? 0, st, prep.isEmpty ? '' : '${prep.first['title'] ?? ''}', pl,
          freeSteps: (j['freeSteps'] as num?)?.toInt() ?? 2, freeSenseLevels: (j['freeSenseLevels'] as num?)?.toInt() ?? 5);
    } catch (_) {
      return null;
    }
  }
}

/// 급수 단어 하나(HSK 단어장).
typedef CurWord = ({String zh, String rd, String ko});

/// 단어 뜻 4지선다(kind 'word', 편 id 없음 — 복습 대기열·편 연습 표시에 안 들어감).
List<CurQuestion> wordQuestions(List<CurWord> words, int n, {int seed = 0}) {
  if (n <= 0 || words.length < 4) return const [];
  final rnd = Random(seed);
  final pick = [...words]..shuffle(rnd);
  // 보기는 낱말로 옮긴 뜻(같은 한국어 뜻이라도 낱말마다 번역이 다르다). 옮긴 뒤 같아진 뜻은 하나로.
  final kos = {for (final w in words) trw(w.zh, w.ko)};
  return [
    for (final w in pick.take(n))
      () {
        final right = trw(w.zh, w.ko);
        final wrong = (kos.toList()..remove(right)..shuffle(rnd)).take(3).toList();
        final ch = [right, ...wrong]..shuffle(rnd);
        return CurQuestion('', 0, 'word', w.zh, w.rd, ch, ch.indexOf(right));
      }(),
  ];
}

/// 회화 문제 [qs] 에 단어 문제를 [mix] 비율로 섞는다(회화 n 개면 단어 ≈ n·mix/(1−mix)). [cap] = 전체 상한.
List<CurQuestion> mixWords(List<CurQuestion> qs, List<CurWord> words, double mix, {int cap = 30, int seed = 0}) {
  if (mix <= 0 || words.length < 4 || qs.isEmpty) return qs;
  var nw = (qs.length * mix / (1 - mix)).round();
  var nd = qs.length;
  if (nd + nw > cap) {
    nw = (cap * mix).round();
    nd = cap - nw;
  }
  final out = [...qs.take(nd), ...wordQuestions(words, nw, seed: seed)]..shuffle(Random(seed + 1));
  return out;
}

/// 옛 저장값(회화 레벨 R0~R5) → 단계 번호(§12 기본 대응: R0·R1 → 1, R2 → 2 …).
String stageOfRegion(String r) => r == 'R0' ? '1' : (RegExp(r'^R([1-5])$').firstMatch(r)?.group(1) ?? r);

class CurriculumService {
  CurriculumService._();
  static final CurriculumService instance = CurriculumService._();
  static const key = 'curriculum_v1';

  CurriculumState state = CurriculumState();
  bool _loaded = false;
  final ValueNotifier<int> changed = ValueNotifier(0);

  /// 테스트에서 날짜를 고정할 때.
  @visibleForTesting
  DateTime Function() now = DateTime.now;
  String get today => ymd(now());

  static const planAsset = 'assets/curriculum_zh.json';
  static const planUrl = 'https://talkverse.uk/api/curriculum/zh';
  static const _planKey = 'curriculum_plan';

  /// 단계 목록·편 목록(§12). 없으면(읽기 실패) 옛 동작 — 회화 레벨 R 기준.
  CurriculumPlan? plan;

  /// 시험용 — 서버 받기를 바꿔 끼운다(null 을 돌려주면 서버 없음).
  @visibleForTesting
  Future<String?> Function(String url)? debugFetch;

  @visibleForTesting
  void debugReset() {
    _loaded = false;
    plan = null;
    state = CurriculumState();
  }

  Future<void> _loadPlan() async {
    final prefs = await Prefs.getInstance();
    CurriculumPlan? best;
    try {
      best = CurriculumPlan.parse(await rootBundle.loadString(assetPath(planAsset)));
    } catch (_) {}
    final saved = prefs.getString(_planKey);
    final sp = saved == null ? null : CurriculumPlan.parse(saved);
    if (sp != null && (best == null || sp.rev > best.rev)) best = sp;
    plan = best;
  }

  /// 서버 판이 더 새것이면 받아 저장하고 바꿔 쓴다. 바뀌었으면 true.
  Future<bool> refreshPlan() async {
    String? raw;
    try {
      raw = await (debugFetch ?? _get)(planUrl);
    } catch (_) {}
    final p = raw == null ? null : CurriculumPlan.parse(raw);
    if (p == null || (plan != null && p.rev <= plan!.rev)) return false;
    plan = p;
    await (await Prefs.getInstance()).setString(_planKey, raw!);
    _migrateLevel();
    changed.value++;
    return true;
  }

  static Future<String?> _get(String url) async {
    final c = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final r = await (await c.getUrl(Uri.parse(url))).close().timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) return null;
      return await r.transform(utf8.decoder).join();
    } finally {
      c.close();
    }
  }

  void _migrateLevel() {
    final lv = state.level;
    if (plan != null && lv != null && lv.startsWith('R')) state.level = stageOfRegion(lv);
    applyUnit();
  }

  /// 지금 단계의 판 값(pass·daily)을 상태에 건다 — 레벨을 바꾸거나 판이 바뀔 때마다.
  void applyUnit() {
    final u = state.level == null ? null : unit(state.level!);
    state.passPercent = u?.pass ?? kPassPercent;
    state.dailyMap = u?.daily ?? kDailyDefault;
  }

  /// 지금 단계의 고를 편 수·통과 점수(화면 문구용).
  List<int> get pickOptions => (state.level == null ? null : unit(state.level!))?.pick ?? kPickDefault;
  int get passPercent => state.passPercent;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    await DialogueService.instance.ensureLoaded();
    await _loadPlan();
    final raw = (await Prefs.getInstance()).getString(key);
    if (raw != null) {
      try {
        state = CurriculumState.fromJson(json.decode(raw) as Map);
      } catch (_) {}
    }
    _migrateLevel();
    _loaded = true;
    unawaited(refreshPlan());
  }

  Future<void> save() async {
    applyUnit();
    await (await Prefs.getInstance()).setString(key, json.encode(state.toJson()));
    changed.value++;
  }

  CurUnit? unit(String key) {
    final p = plan;
    if (p == null) return null;
    for (final u in [...p.stages, ...p.prepLevels]) {
      if (u.key == key) return u;
    }
    return null;
  }

  /// 단계(또는 준비 급수)의 편 — 판에 있는 편 id 중 앱에 있는 것만. 판이 없거나 모르는 키면 회화 레벨로.
  List<Dialogue> levelList([String? level]) {
    final key = level ?? state.level;
    final u = key == null ? null : unit(key);
    // 잠긴 편은 뺀다 — 이용권이 없으면 열 수 있는 편만으로 코스 고르기·추천·연습·시험을 하고 단계를 마친다(uk 12-03). 이용권을 사면 전편.
    if (u == null) return [for (final d in DialogueService.instance.list(region: key)) if (!Entitlement.episodeLocked(d)) d];
    final svc = DialogueService.instance;
    return [for (final id in u.ids) if (svc.byId(id) case final d? when !Entitlement.episodeLocked(d)) d];
  }

  /// 단계에 편이 있는가 — 잠긴 편도 센다(잠긴 단계를 목록에서 숨기지 않게).
  bool _hasEpisodes(String key) {
    final u = unit(key);
    if (u == null) return DialogueService.instance.list(region: key).isNotEmpty;
    return u.ids.any((id) => DialogueService.instance.byId(id) != null);
  }

  /// 코스에 든 편 가운데 지금 열 수 있는 편(잠긴 편이 섞인 옛 코스도 막히지 않게).
  List<Dialogue> openOf(Course c) => [for (final id in c.dialogueIds) if (DialogueService.instance.byId(id) case final d? when !Entitlement.episodeLocked(d)) d];

  /// 시험이 열렸는가 — 코스의 열 수 있는 편을 모두 연습했으면.
  bool examReady(Course c) {
    final open = openOf(c);
    return open.isNotEmpty && open.every((d) => c.practiced.contains(d.id));
  }

  /// 편이 있는 단계 키(판이 없으면 회화 레벨).
  List<String> get stageKeys => plan == null
      ? [for (final lv in DialogueService.levels) if (DialogueService.instance.count(lv) > 0) lv]
      : [for (final u in plan!.stages) if (_hasEpisodes(u.key)) u.key];

  /// 편이 있는 준비 급수 키(HSK 준비 — 없으면 빈 목록).
  List<String> get prepKeys => plan == null ? const [] : [for (final u in plan!.prepLevels) if (_hasEpisodes(u.key)) u.key];

  String get prepTitle => plan?.prepTitle ?? '';

  /// 이용권 없이 열리는 단계·급수인가(판의 free; 판이 없으면 회화 레벨 R0·R1 만).
  bool unitFree(String key) => unit(key)?.free ?? (key == 'R0' || key == 'R1' || key == '1');

  final Map<String, List<CurWord>> _words = {};

  /// 단어 묶음(hsk1~hsk5) — 앱 HSK 단어장(assets/data/vocab/hsk_words.json)의 급수 칸.
  Future<List<CurWord>> words(String set) async {
    if (set.isEmpty) return const [];
    if (_words.containsKey(set)) return _words[set]!;
    var out = <CurWord>[];
    try {
      final j = json.decode(await rootBundle.loadString(assetPath('assets/data/vocab/hsk_words.json'))) as Map;
      for (final t in (j['themes'] as List).whereType<Map>()) {
        if (t['id'] != set) continue;
        out = [
          for (final sec in (t['sections'] as List? ?? const []).whereType<Map>())
            for (final w in (sec['words'] as List? ?? const []).whereType<Map>())
              if ('${w['zh'] ?? ''}'.isNotEmpty && '${w['ko'] ?? ''}'.isNotEmpty) (zh: '${w['zh']}', rd: '${w['rd'] ?? ''}', ko: '${w['ko']}'),
        ];
      }
    } catch (_) {}
    return _words[set] = out;
  }

  /// 지금 고른 키가 단어 묶음이 있는 준비 급수면 그 문제를 섞는다(아니면 그대로).
  Future<List<CurQuestion>> withWords(List<CurQuestion> qs, {int cap = 30, int seed = 0}) async {
    final key = state.level;
    final u = key == null ? null : unit(key);
    if (u == null || !u.prep || u.wordSet.isEmpty) return qs;
    return mixWords(qs, await words(u.wordSet), u.wordMix, cap: cap, seed: seed);
  }

  /// 화면 이름: 판의 제목(「1단계」·「HSK 1급」), 판이 없으면 「R1 초보」.
  String unitTitle(String key) => unit(key)?.title ?? '$key ${DialogueService.levelKo[key] ?? ''}'.trim();

  /// 레벨의 편을 모두 통과했나.
  bool levelDone(String level) {
    final l = levelList(level);
    return l.isNotEmpty && l.every((d) => state.passedDialogues.contains(d.id));
  }

  /// 같은 줄(단계면 단계, 준비면 준비)의 다음 키, 없으면 null.
  String? nextLevel(String level) {
    final keys = prepKeys.contains(level) ? prepKeys : stageKeys;
    final i = keys.indexOf(level);
    return i >= 0 && i + 1 < keys.length ? keys[i + 1] : null;
  }

  Future<void> startCourse(List<String> ids) async {
    state.course = Course('c${now().millisecondsSinceEpoch}', ids);
    await save();
  }
}
