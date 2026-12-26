import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint, visibleForTesting;
import '../core/prefs.dart';

import 'content_sync.dart';
import 'dialogue_service.dart' show Lemma;
import 'learner_prefs.dart';

/// 단어 그림(talkverse.uk 공용 그림 저장소) — 일본어앱 `art_service.dart` 를 옮김(2026-11-02).
///
/// talkverse.uk 세션이 Cloudflare 에 올린 공개 API(인증 없음):
/// - 목록 `GET https://auth.talkverse.uk/art/zh/manifest?level=R1` (level 생략 = 전체, word = 중국어 간체 단어)
///   → `{lang, level, count, base, items:[{id, rank, level, word, reading, ko, en, pos, key_1024, key_512}]}`
/// - 그림 = `base + key` (512·1024 webp, 1년 캐시). 한·중·일은 같은 그림을 쓰고 앱이 톤만 바꾼다.
/// 매니페스트는 Prefs 에 하루 캐시하고, 없거나 비어 있으면(2026-11-02 현재 zh 는 0개) 그림 없이 카드가 그대로 나온다.
class ArtService {
  ArtService._();
  static final ArtService instance = ArtService._();

  static const manifestUrl = 'https://auth.talkverse.uk/art/zh/manifest';
  static const _prefKey = 'art_manifest_zh_v1';
  static const _prefAt = 'art_manifest_zh_at';
  static const _ttl = Duration(hours: 24);

  String _base = '';
  final Map<String, String> _byWord = {}; // word → key_512
  final Map<String, int> _rankByWord = {}; // word → rank
  Future<void>? _loading;
  bool get isLoaded => _byWord.isNotEmpty;

  /// 단어(표제어)로 512px 그림 주소 — 낱말이 꼭 같을 때만. 없으면 null.
  /// 순위로는 찾지 않는다 — 그림 목록과 단어표의 순위가 어긋나면 남의 그림이 붙는다(2026-12-26).
  Future<String?> urlFor(String word) async {
    await _ensure();
    return urlForSync(word);
  }

  /// 이 한자를 품은 단어의 그림(한자 팝업용): 빈도 순위가 가장 높은 단어 하나. 없으면 null.
  Future<MapEntry<String, String>?> wordArtForHanzi(String ch) async {
    await _ensure();
    if (_base.isEmpty) return null;
    String? bestWord;
    int bestRank = 1 << 30;
    for (final e in _byWord.entries) {
      if (!e.key.contains(ch)) continue;
      final r = _rankByWord[e.key] ?? (1 << 29);
      if (r < bestRank) {
        bestRank = r;
        bestWord = e.key;
      }
    }
    if (bestWord == null) return null;
    final key = _byWord[bestWord]!;
    return MapEntry(bestWord, _base.endsWith('/') ? '$_base$key' : '$_base/$key');
  }

  /// 문장의 낱말 중 그림이 있는 가장 긴 것(2자 이상, 길이가 같으면 그림 목록 차례) — 새 단어·핵심 표현에 그림이 없을 때의 보조.
  /// 쪼갠 낱말([lemmas])과 꼭 같을 때만 — 글자만 겹친 것(明天下班 속의 天下, 十一点 속의 一点)은 붙이지 않는다(2026-12-26).
  Future<MapEntry<String, String>?> urlInText(String text, List<Lemma> lemmas) async {
    await _ensure();
    if (_base.isEmpty || text.isEmpty) return null;
    final words = wordsIn(text, lemmas, _byWord.keys);
    String? best;
    for (final w in _byWord.keys) {
      if (words.contains(w) && (best == null || w.length > best.length)) best = w;
    }
    if (best == null) return null;
    final key = _byWord[best]!;
    return MapEntry(best, _base.endsWith('/') ? '$_base$key' : '$_base/$key');
  }

  static final _han = RegExp(r'[\u4e00-\u9fff]+');

  /// 낱말 정보가 없는 토막에서 낱말 앞뒤에 붙어도 되는 글자(대명사·조사 등) — 谢谢你, 阿姨呢.
  static final _light = RegExp(r'^[我你他她它您们的了吗呢啊吧啦嘛是就也又小这那]*$');

  /// [text] 에 낱말로 들어 있는 것 — 쪼갠 낱말 하나, 이어진 낱말을 붙인 꼴(拿+铁), 사전형(五分钟 → 分钟),
  /// 그리고 낱말 정보가 비어 있는 토막(대개 谢谢·可是 같은 말)이 [known] 의 낱말과 가벼운 글자로만 된 것.
  @visibleForTesting
  static Set<String> wordsIn(String text, List<Lemma> lemmas, Iterable<String> known) {
    final parts = <String>[], gaps = <String>[];
    void gap(String s) {
      for (final m in _han.allMatches(s)) {
        parts.add(m[0]!);
        gaps.add(m[0]!);
      }
    }

    var p = 0;
    for (final l in lemmas) {
      final i = l.surface.isEmpty ? -1 : text.indexOf(l.surface, p);
      if (i < 0) continue;
      gap(text.substring(p, i));
      parts.add(l.surface);
      p = i + l.surface.length;
    }
    gap(text.substring(p));

    final out = <String>{for (final l in lemmas) if (l.base.isNotEmpty && text.contains(l.base)) l.base};
    for (var i = 0; i < parts.length; i++) {
      var w = '';
      for (var j = i; j < parts.length && j < i + 4; j++) {
        w += parts[j];
        if (!text.contains(w)) break; // 사이에 문장 부호가 있다
        out.add(w);
      }
    }
    for (final g in gaps) {
      for (final w in known) {
        final k = w.length < 2 ? -1 : g.indexOf(w);
        if (k >= 0 && _light.hasMatch(g.substring(0, k) + g.substring(k + w.length))) out.add(w);
      }
    }
    final other = {for (final l in lemmas) if (l.gloss.isNotEmpty) l.base}; // 이 문장에서 다른 뜻으로 쓰인 낱말(十分 「10분」)의 그림은 안 붙인다
    return out..removeWhere((w) => w.length < 2 || other.contains(w));
  }

  /// 시험용 — 그림 목록을 바로 넣는다.
  @visibleForTesting
  void setForTest(String manifest) {
    _apply(manifest);
    _loading = Future.value();
  }

  /// 로드 없이 즉시 조회(이미 받아 둔 경우만).
  String? urlForSync(String word) {
    final key = _byWord[word];
    if (key == null || _base.isEmpty) return null;
    return _base.endsWith('/') ? '$_base$key' : '$_base/$key';
  }

  Future<void> _ensure() => _loading ??= _load();

  Future<void> _load() async {
    final prefs = await Prefs.getInstance();
    final at = prefs.getInt(_prefAt) ?? 0;
    final cached = prefs.getString(_prefKey);
    final fresh = DateTime.now().millisecondsSinceEpoch - at < _ttl.inMilliseconds;
    if (cached != null && fresh && _apply(cached)) return;
    try {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
      final req = await client.getUrl(Uri.parse(manifestUrl));
      final res = await req.close().timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final body = await res.transform(utf8.decoder).join();
        if (_apply(body)) {
          await prefs.setString(_prefKey, body);
          await prefs.setInt(_prefAt, DateTime.now().millisecondsSinceEpoch);
          client.close();
          return;
        }
      }
      client.close();
    } catch (e) {
      debugPrint('ArtService: manifest 실패 $e');
    }
    if (cached != null) _apply(cached); // 오래된 캐시라도 쓴다
  }

  bool _apply(String body) {
    try {
      final j = json.decode(body) as Map<String, dynamic>;
      final base = j['base'] as String? ?? '';
      final items = j['items'] as List<dynamic>? ?? const [];
      if (base.isEmpty || items.isEmpty) return false;
      _base = base;
      _byWord.clear();
      _rankByWord.clear();
      for (final it in items) {
        final m = it as Map<String, dynamic>;
        final key = m['key_512'] as String? ?? m['key_1024'] as String?;
        if (key == null) continue;
        final w = m['word'] as String?;
        if (w != null && w.isNotEmpty) _byWord[w] = key;
        final r = m['rank'];
        final rank = r is int ? r : (r is String ? int.tryParse(r) : null);
        if (rank != null && w != null && w.isNotEmpty) _rankByWord[w] = rank;
      }
      return _byWord.isNotEmpty;
    } catch (e) {
      debugPrint('ArtService: manifest 파싱 실패 $e');
      return false;
    }
  }
}

/// 회화 장면 컷 — 대화를 컷 수만큼 고르게 나눠 보인다([SceneArtService.cutNo]). talkverse.uk 가 저장소 `talkverse_art/scene/zh/<편id>/cut<N>.jpg` 를 올려
/// `GET /art/zh/scene/manifest` → {base, items:[{episode, cut, key_1168, key_584}]} 로 준다. 없거나 실패하면 null(화면은 단어 그림·장면 카드로).
class SceneArtService {
  SceneArtService._();
  static final SceneArtService instance = SceneArtService._();

  static const manifestUrl = 'https://auth.talkverse.uk/art/zh/scene/manifest';
  static const _prefKey = 'scene_manifest_zh_v1';
  static const _prefAt = 'scene_manifest_zh_at';
  static const _ttl = Duration(hours: 1); // 컷이 계속 늘어나므로 자주 갱신

  final Map<String, Map<int, String>> _byEpisode = {}; // 편id → {컷 → key}
  String _base = '';
  Future<void>? _loading;

  Future<void> ensureLoaded() => _loading ??= _load();

  /// 대사 [turnIndex](0부터)에 보일 컷 번호 — 대사 [total] 줄을 컷 [cuts] 장으로 고르게 나눈다(모든 앱 같은 규칙, 2026-12-26).
  /// 그림은 대화를 네 부분으로 나눠 그렸다. 두 줄에 한 컷씩 넘기면 9줄이 넘는 편은 그림이 대사보다 앞서간다.
  /// 8줄·4컷처럼 컷이 줄 수의 반이면 두 줄에 한 컷 그대로.
  static int cutNo(int turnIndex, int total, int cuts) => (turnIndex * cuts ~/ total + 1).clamp(1, cuts);

  /// [cuts](컷 번호 → 그림)에서 그 대사의 그림. 컷 수는 가장 큰 번호로 세고, 빠진 컷은 가장 가까운 컷(같으면 앞 컷)으로.
  @visibleForTesting
  static String? pick(Map<int, String> cuts, int turnIndex, int total) {
    if (cuts.isEmpty || total <= 0) return null;
    final keys = cuts.keys.toList()..sort();
    final n = cutNo(turnIndex, total, keys.last);
    return cuts[n] ?? cuts[keys.reduce((a, b) => (a - n).abs() <= (b - n).abs() ? a : b)];
  }

  /// 편의 대사 [turnIndex](0부터, 모두 [total] 줄)에 보일 장면 컷. 컷이 없는 편이면 null.
  /// 학습자가 여자로 설정돼 있으면 여자판 컷(`<편id>_f`)을 먼저 — 없으면 기본 컷(2026-11-04).
  Future<String?> urlFor(String episode, int turnIndex, {required int total}) async {
    if (LearnerPrefs.isFemale) {
      final f = pick(await _cuts('${episode}_f'), turnIndex, total);
      if (f != null) return f;
    }
    return pick(await _cuts(episode), turnIndex, total);
  }

  Future<Map<int, String>> _cuts(String episode) async {
    // 시작 때 받아 둔 전체 장면 매니페스트(ContentSync) — 편마다 네트워크를 타지 않는다
    final idx = ContentSync.instance.sceneIndex[episode];
    if (idx != null && idx.isNotEmpty) {
      return {for (final e in idx.entries) e.key: '${ContentSync.instance.base}/${e.value}'};
    }
    await ensureLoaded();
    return {for (final e in (_byEpisode[episode] ?? const <int, String>{}).entries) e.key: _base + e.value};
  }

  Future<void> _load() async {
    final prefs = await Prefs.getInstance();
    final at = prefs.getInt(_prefAt) ?? 0;
    final cached = prefs.getString(_prefKey);
    final fresh = DateTime.now().millisecondsSinceEpoch - at < _ttl.inMilliseconds;
    if (cached != null && fresh && _apply(cached)) return;
    try {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
      final res = await (await client.getUrl(Uri.parse(manifestUrl))).close().timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final body = await res.transform(utf8.decoder).join();
        if (_apply(body)) {
          await prefs.setString(_prefKey, body);
          await prefs.setInt(_prefAt, DateTime.now().millisecondsSinceEpoch);
          client.close();
          return;
        }
      }
      client.close();
    } catch (e) {
      debugPrint('SceneArtService: manifest 실패 $e');
    }
    if (cached != null) _apply(cached);
  }

  bool _apply(String body) {
    try {
      final j = json.decode(body) as Map<String, dynamic>;
      final base = j['base'] as String? ?? '';
      final items = j['items'] as List<dynamic>? ?? const [];
      if (base.isEmpty || items.isEmpty) return false;
      _base = base;
      _byEpisode.clear();
      for (final it in items) {
        final m = it as Map<String, dynamic>;
        final key = m['key_1168'] as String? ?? m['key_584'] as String?;
        final ep = m['episode'] as String?;
        final cut = m['cut'];
        if (key == null || ep == null || cut is! int) continue;
        _byEpisode.putIfAbsent(ep, () => {})[cut] = key;
      }
      return _byEpisode.isNotEmpty;
    } catch (e) {
      debugPrint('SceneArtService: manifest 파싱 실패 $e');
      return false;
    }
  }
}
