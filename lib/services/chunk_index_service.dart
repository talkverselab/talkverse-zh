import 'dart:convert';
import '../core/embed_env.dart';

import 'package:flutter/services.dart' show rootBundle;

import 'lexicon_service.dart';
import 'pinyin_util.dart';
import '../core/l10n.dart';

/// 인덱싱된 문장 하나. 앱의 모든 문장 소스(문법 예문·대화)를 통합한 단위.
class IndexedSentence {
  final String zh;
  final String? pinyin;
  final String? ko;
  final String source; // 예: '문법 L1', '대화 L1'
  final String? speaker; // 'A'(남) | 'B'(여) | null
  final List<Map<String, dynamic>> tokens; // [{text, compound}]

  IndexedSentence({
    required this.zh,
    this.pinyin,
    this.ko,
    required this.source,
    this.speaker,
    required this.tokens,
  });
}

/// 검색 결과의 청크 하나 + 그 청크가 등장하는 문장들.
class ChunkHit {
  final String chunk;
  final String? pinyin;
  final String? ko;
  final List<String> meanings; // 앱 사전
  final List<IndexedSentence> sentences;

  ChunkHit({
    required this.chunk,
    this.pinyin,
    this.ko,
    this.meanings = const [],
    required this.sentences,
  });
}

/// 앱의 모든 문장을 청크(단어) 기준으로 역인덱싱해 검색 제공.
///
/// - 토큰이 있는 문장(문법 예문)은 그대로 사용.
/// - 없는 문장(대화)은 앱 사전 최장일치(4→2자)로 분절.
/// - 검색: 한자 / 병음(성조 무시: keai→可爱) / 한국어 뜻.
class ChunkIndexService {
  ChunkIndexService._();
  static final ChunkIndexService instance = ChunkIndexService._();

  final List<IndexedSentence> _sentences = [];
  final Map<String, List<int>> _byChunk = {}; // chunk → sentence indices
  final Map<String, Map<String, dynamic>> _chunkDict = {}; // 문법 chunks dict 병합
  bool _loaded = false;
  bool _loading = false;

  Map<String, Map<String, dynamic>> get chunkDict => _chunkDict;
  int get sentenceCount => _sentences.length;
  int get chunkCount => _byChunk.length;

  Future<void> ensureLoaded() async {
    if (_loaded || _loading) return;
    _loading = true;
    await LexiconService.instance.ensureLoaded();

    await _loadGrammarLessons();
    await _loadDialogues();

    _buildIndex();
    _loaded = true;
    _loading = false;
  }

  Future<void> _loadGrammarLessons() async {
    for (final n in [1]) {
      final Map<String, dynamic> data;
      try {
        final raw = await rootBundle.loadString(assetPath('assets/data/grammar/lesson$n.json'));
        data = json.decode(raw) as Map<String, dynamic>;
      } catch (_) {
        continue;
      }
      final chunks = data['chunks'];
      if (chunks is Map) {
        for (final e in chunks.entries) {
          if (e.value is Map<String, dynamic>) {
            _chunkDict[e.key as String] = e.value as Map<String, dynamic>;
          }
        }
      }
      final patterns = (data['patterns'] as List?) ?? [];
      for (final p in patterns) {
        final examples = ((p as Map)['examples'] as List?) ?? [];
        for (final ex in examples) {
          final m = ex as Map<String, dynamic>;
          final zh = m['zh'] as String?;
          if (zh == null || zh.isEmpty) continue;
          final rawTokens = (m['tokens'] as List?)
              ?.whereType<Map>()
              .map((t) => t.cast<String, dynamic>())
              .toList();
          _sentences.add(IndexedSentence(
            zh: zh,
            pinyin: m['pinyin'] as String?,
            ko: m['ko'] as String?,
            source: trf('문법 L{0}', [n]),
            tokens: rawTokens ?? _segment(zh),
          ));
        }
      }
    }
  }

  Future<void> _loadDialogues() async {
    for (final dialect in ['north', 'south']) {
      for (final level in ['L1', 'L2', 'L3', 'L4']) {
        final Map<String, dynamic> data;
        try {
          final raw =
              await rootBundle.loadString(assetPath('assets/data/dialogues/$dialect/$level.json'));
          data = json.decode(raw) as Map<String, dynamic>;
        } catch (_) {
          continue;
        }
        final episodes = (data['episodes'] as List?) ?? (data['dialogues'] as List?) ?? []; // L2~L4 는 dialogues 아래에 있다
        for (final ep in episodes) {
          final turns = ((ep as Map)['turns'] as List?) ?? [];
          for (final t in turns) {
            final m = t as Map<String, dynamic>;
            final zh = m['zh'] as String?;
            if (zh == null || zh.isEmpty) continue;
            _sentences.add(IndexedSentence(
              zh: zh,
              pinyin: m['pinyin'] as String?,
              ko: m['ko'] as String?,
              source: trf('대화 {0}{1}', [level, dialect == 'south' ? ' (남방)' : '']),
              speaker: m['speaker'] as String?,
              tokens: _segment(zh),
            ));
          }
        }
      }
    }
  }

  bool _isCjk(int code) => code >= 0x4E00 && code <= 0x9FFF;

  /// 외부용: 문장을 청크 토큰으로 분절. ensureLoaded 이후 사용.
  List<Map<String, dynamic>> tokensFor(String zh) => _segment(zh);

  /// 앱 사전 + 문법 청크 사전 기준 최장일치 분절 (4→2자, 없으면 1자).
  List<Map<String, dynamic>> _segment(String zh) {
    final chars = zh.runes.map(String.fromCharCode).toList();
    final tokens = <Map<String, dynamic>>[];
    var i = 0;
    while (i < chars.length) {
      if (!_isCjk(chars[i].codeUnitAt(0))) {
        tokens.add({'text': chars[i], 'compound': false});
        i++;
        continue;
      }
      var matched = false;
      for (var len = 4; len >= 2; len--) {
        if (i + len > chars.length) continue;
        final cand = chars.sublist(i, i + len).join();
        if (cand.runes.any((c) => !_isCjk(c))) continue;
        if (LexiconService.instance.lookup(cand) != null || _chunkDict.containsKey(cand)) {
          tokens.add({'text': cand, 'compound': true});
          i += len;
          matched = true;
          break;
        }
      }
      if (!matched) {
        tokens.add({'text': chars[i], 'compound': false});
        i++;
      }
    }
    return tokens;
  }

  void _buildIndex() {
    for (var si = 0; si < _sentences.length; si++) {
      final seen = <String>{};
      for (final t in _sentences[si].tokens) {
        final txt = t['text'] as String? ?? '';
        if (txt.isEmpty || !_isCjk(txt.codeUnitAt(0))) continue;
        if (seen.contains(txt)) continue;
        seen.add(txt);
        _byChunk.putIfAbsent(txt, () => []).add(si);
      }
    }
  }

  ChunkHit _hitFor(String chunk) {
    final lex = LexiconService.instance.lookup(chunk);
    final dictData = _chunkDict[chunk];
    return ChunkHit(
      chunk: chunk,
      pinyin: lex?.pinyin ?? dictData?['pinyin'] as String?,
      ko: dictData?['ko'] as String?,
      meanings: lex?.meanings ??
          (dictData?['meanings'] as List?)?.map((e) => e.toString()).toList() ??
          const [],
      sentences: (_byChunk[chunk] ?? []).map((i) => _sentences[i]).toList(),
    );
  }

  static final _cjk = RegExp(r'[一-鿿]');

  /// 띄어 쓰는 글자(로마자·키릴)는 낱말 첫머리부터 맞을 때만(ear 로 hear 가 나오지 않게), 나머지 글자는 들어 있으면 맞음.
  static final _spaced = RegExp(r'^[\p{Script=Latin}\p{Script=Cyrillic}\p{M}\d\s\p{P}]+$', unicode: true);

  /// 뜻 글 [text] 에 찾는 말 [query] 가 있는가(대소문자 무시).
  static bool meaningMatches(String text, String query) {
    final t = text.toLowerCase(), q = query.trim().toLowerCase();
    if (q.isEmpty || t.isEmpty) return false;
    if (!_spaced.hasMatch(q)) return t.contains(q);
    if (q.length < 2) return false;
    return RegExp('(^|[^\\p{L}\\p{M}])${RegExp.escape(q)}', unicode: true).hasMatch(t);
  }

  /// 이 낱말의 뜻 — 한국어와, 지금 화면 언어로 옮긴 것(2026-12-26).
  Iterable<String> _meaningsShown(String chunk) sync* {
    final ko = _chunkDict[chunk]?['ko'] as String?;
    for (final m in [if (ko != null) ko, ...?LexiconService.instance.lookup(chunk)?.meanings]) {
      if (m.isEmpty) continue;
      yield m;
      if (!AppLangPrefs.isKo) yield trw(chunk, m);
    }
  }

  /// 청크 검색. 한자·병음·뜻(화면 언어·한국어)을 함께 본다.
  List<ChunkHit> search(String query) {
    final q = query.trim();
    if (q.isEmpty) return [];

    final matches = <String>{}, exact = <String>{};
    final lq = q.toLowerCase();
    // 병음: 성조·공백·아포스트로피 무시 prefix/전체 일치
    final plain = PinyinUtil.stripTones(q).toLowerCase();
    final nq = RegExp(r"^[a-zü0-9' ’]+$").hasMatch(plain) ? plain.replaceAll(RegExp(r"[^a-zü]"), '') : '';
    final byHanzi = _cjk.hasMatch(q);
    for (final chunk in _byChunk.keys) {
      if (byHanzi && (chunk.contains(q) || q.contains(chunk) && chunk.length >= 2)) {
        matches.add(chunk);
        if (chunk == q) exact.add(chunk);
      }
      if (nq.isNotEmpty) {
        final py = LexiconService.instance.lookup(chunk)?.pinyin ?? _chunkDict[chunk]?['pinyin'] as String?;
        final np = py == null ? '' : PinyinUtil.stripTones(py).toLowerCase().replaceAll(RegExp(r"[^a-zü]"), '');
        if (np.startsWith(nq)) matches.add(chunk);
        if (np == nq) exact.add(chunk);
      }
      // 뜻: 화면에 보이는 뜻(학습자의 화면 언어)과 한국어 뜻
      for (final m in _meaningsShown(chunk)) {
        if (!meaningMatches(m, q)) continue;
        matches.add(chunk);
        if (m.toLowerCase().split(RegExp(r'[,;·/・、]')).any((x) => x.trim() == lq)) exact.add(chunk);
      }
    }

    final hits = matches.map(_hitFor).toList()
      // 꼭 맞는 것 먼저, 그다음 다(多)문장 청크, 짧은 청크
      ..sort((a, b) {
        final e = (exact.contains(b.chunk) ? 1 : 0) - (exact.contains(a.chunk) ? 1 : 0);
        if (e != 0) return e;
        final c = b.sentences.length.compareTo(a.sentences.length);
        if (c != 0) return c;
        return a.chunk.length.compareTo(b.chunk.length);
      });
    return hits;
  }

  /// 문장 번역에서 찾기 — 화면 언어로 옮긴 번역과 한국어 번역 모두.
  List<IndexedSentence> searchSentencesByMeaning(String query) {
    final q = query.trim();
    if (q.isEmpty) return [];
    return _sentences.where((s) {
      final ko = s.ko;
      if (ko == null || ko.isEmpty) return false;
      return meaningMatches(ko, q) || !AppLangPrefs.isKo && meaningMatches(trc(ko), q);
    }).toList(growable: false);
  }
}
