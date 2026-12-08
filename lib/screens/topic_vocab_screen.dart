import 'dart:convert';

import 'package:flutter/material.dart' hide Text;

import '../core/tr_text.dart';
import '../core/embed_env.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../core/prefs.dart';

import '../core/theme.dart';
import '../data/entitlement.dart';
import '../services/lexicon_service.dart';
import '../services/chunk_index_service.dart';
import '../services/ko_reading.dart';
import '../services/tts_service.dart';
import '../widgets/chinese_decor.dart';
import '../widgets/selectable_hanzi.dart';
import '../core/platform.dart';
import '../core/l10n.dart';
import '../data/usage_pages.dart';

/// 외우기 모드: 전체 보기 / 한자·독음 가림 / 뜻 가림.
enum StudyMode { all, hideZh, hideKo }

/// 외운 단어 저장소 (zh 기준, Prefs 영구 저장).
class MemorizedStore {
  MemorizedStore._();
  static const _key = 'memorized_words';
  static final Set<String> _set = {};
  static final ValueNotifier<int> version = ValueNotifier(0);
  static bool _loaded = false;

  static Future<void> load() async {
    if (_loaded) return;
    final p = await Prefs.getInstance();
    _set.addAll(p.getStringList(_key) ?? const []);
    _loaded = true;
    version.value++;
  }

  static bool contains(String zh) => _set.contains(zh);

  static Future<void> toggle(String zh) async {
    if (!_set.remove(zh)) _set.add(zh);
    version.value++;
    final p = await Prefs.getInstance();
    await p.setStringList(_key, _set.toList());
  }
}


/// 주제별 단어장.
class VocabWord {
  final String ko;
  final String zh;
  final String rd; // 한국 독음
  final String? ic; // 아이콘 이모지
  VocabWord(this.ko, this.zh, this.rd, {this.ic});
}

class VocabSection {
  final String title;
  final List<VocabWord> words;
  VocabSection(this.title, this.words);
}

class VocabTheme {
  final String id;
  final String title;
  final String emoji;
  final List<VocabSection> sections;
  VocabTheme(this.id, this.title, this.emoji, this.sections);

  int get wordCount => sections.fold(0, (s, x) => s + x.words.length);
}

class VocabCatalog {
  VocabCatalog._();
  static final VocabCatalog instance = VocabCatalog._();

  final Map<String, List<VocabTheme>> _byAsset = {};

  List<VocabTheme> themesFor(String asset) => _byAsset[asset] ?? const [];

  Future<void> ensureLoaded(String asset) async {
    if (_byAsset.containsKey(asset)) return;
    final raw = await rootBundle.loadString(assetPath(asset));
    final data = json.decode(raw) as Map<String, dynamic>;
    _byAsset[asset] = [
      for (final t in (data['themes'] as List).whereType<Map>())
        VocabTheme(
          t['id'] as String,
          t['title'] as String,
          t['emoji'] as String? ?? '📚',
          [
            for (final s in (t['sections'] as List).whereType<Map>())
              VocabSection(
                s['title'] as String,
                [
                  for (final w in (s['words'] as List).whereType<Map>())
                    VocabWord(
                      w['ko'] as String? ?? '',
                      w['zh'] as String? ?? '',
                      w['rd'] as String? ?? '',
                      ic: w['ic'] as String?,
                    ),
                ],
              ),
          ],
        ),
    ];
  }

  final Map<String, String> _gloss = {};
  bool _glossLoaded = false;

  /// zh → 한국어 뜻 (주제별 단어·표현에서 수집).
  String? koFor(String zh) {
    final k = _gloss[zh];
    return k == null ? null : trw(zh, k);
  }

  Future<void> ensureGloss() async {
    if (_glossLoaded) return;
    for (final asset in [
      'assets/data/vocab/travel_words.json',
      'assets/data/vocab/travel_expressions.json',
    ]) {
      await ensureLoaded(asset);
      for (final t in themesFor(asset)) {
        for (final s in t.sections) {
          for (final w in s.words) {
            if (w.ko.isNotEmpty) _gloss.putIfAbsent(w.zh, () => w.ko);
          }
        }
      }
    }
    _glossLoaded = true;
  }

  /// 회화 핵심어휘 (FINAL wordset TSV) → 동적 테마.
  Future<VocabTheme> loadCoreWordset() async {
    const key = '_core_wordset';
    if (_byAsset.containsKey(key)) return _byAsset[key]!.first;
    final raw = await rootBundle
        .loadString('assets/data/freq/FINAL_wordset_for_conversation_app.tsv');
    final words = <VocabWord>[];
    final lines = raw.split('\n');
    for (var i = 1; i < lines.length; i++) {
      final c = lines[i].split('\t');
      if (c.length < 3 || c[0].trim().isEmpty) continue;
      words.add(VocabWord('', c[0].trim(), ''));
    }
    final theme = VocabTheme('core', tr('회화 핵심어휘'), '💬',
        [VocabSection(tr('회화 핵심어휘'), words)]);
    _byAsset[key] = [theme];
    return theme;
  }
}

/// 주제 목록 화면 — 단어(words)·표현(expressions) 겸용.
class TopicVocabScreen extends StatefulWidget {
  final String title;
  final String asset;
  final bool includeCoreWordset; // 회화 핵심어휘 테마 추가 여부
  final List<String> extraAssets; // 뒤에 이어 붙일 추가 자산 (HSK 등)

  const TopicVocabScreen({
    super.key,
    this.title = '주제별 단어',
    this.asset = 'assets/data/vocab/travel_words.json',
    this.includeCoreWordset = false,
    this.extraAssets = const [],
  });

  /// 여행·생활 주제별 단어·표현 데이터(travel_words·travel_expressions)가 들어 있나 — 지금은 비어 있어 메뉴를 숨긴다(11/23 심사 점검). 데이터를 채우면 true.
  static const hasTravelData = false;

  @override
  State<TopicVocabScreen> createState() => _TopicVocabScreenState();
}

class _TopicVocabScreenState extends State<TopicVocabScreen> {
  bool _loading = true;
  List<VocabTheme> _themes = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await VocabCatalog.instance.ensureLoaded(widget.asset);
    final list =
        List<VocabTheme>.from(VocabCatalog.instance.themesFor(widget.asset));
    if (widget.includeCoreWordset) {
      list.add(await VocabCatalog.instance.loadCoreWordset());
    }
    for (final a in widget.extraAssets) {
      await VocabCatalog.instance.ensureLoaded(a);
      list.addAll(VocabCatalog.instance.themesFor(a));
    }
    if (!mounted) return;
    setState(() {
      _themes = list;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final themes = _themes;
    final total = themes.fold(0, (s, t) => s + t.wordCount);
    return Scaffold(
      backgroundColor: AppColors.xuanZhi,
      appBar: AppBar(
        backgroundColor: AppColors.xuanZhi,
        foregroundColor: AppColors.mo,
        elevation: 0,
        centerTitle: true,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tr(widget.title),
                style: const TextStyle(
                    color: AppColors.mo, fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(trf('{0}항목', [total]),
                style: TextStyle(
                    color: AppColors.moLight, fontSize: 10, letterSpacing: 2)),
          ],
        ),
      ),
      body: SafeArea(
        // 아이폰 홈 표시줄·갤럭시 제스처 바 아래로 내용이 깔리지 않게
        top: false,
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: AppColors.zhuHong))
            : themes.isEmpty
            ? Center(child: Text(tr('준비 중'), style: const TextStyle(color: AppColors.moLight, fontSize: 15, fontWeight: FontWeight.w700)))
            : Column(
                children: [
                  const GreekKeyDivider(height: 8),
                  Expanded(
                    child: GridView.builder(
                      padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset(context)),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 1.5,
                      ),
                      itemCount: themes.length,
                      itemBuilder: (context, i) {
                        final t = themes[i];
                        // HSK 4·5급 단어장은 프로+HSK(2026-11-28 확정) — 잠겨도 숨기지 않고 자물쇠(애플 3.1.1)
                        final examLocked = Entitlement.examLevel(t.id) && !Entitlement.exam;
                        return InkWell(
                          onTap: () async {
                            if (Entitlement.examLevel(t.id) && !await Entitlement.gate(context, false, exam: true)) {
                              if (mounted) setState(() {});
                              return;
                            }
                            if (!context.mounted) return;
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => _ThemeDetailScreen(
                                      theme: t,
                                      gridMode: widget.asset
                                          .contains('travel_words'))),
                            );
                            if (mounted) setState(() {});
                          },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.xuanZhi,
                              border: Border.all(
                                  color: AppColors.zhuHong.withValues(alpha: 0.7)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Row(children: [
                                  Text(t.emoji, style: const TextStyle(fontSize: 26)),
                                  const Spacer(),
                                  if (examLocked) const LockBadge(size: 18),
                                ]),
                                const SizedBox(height: 6),
                                Text(
                                  t.title,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.mo,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  trf('{0}편 · {1}단어', [t.sections.length, t.wordCount]),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.moLight,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// 주제 상세 — 단어는 1×1 그리드(아이콘), 표현은 목록.
class _ThemeDetailScreen extends StatefulWidget {
  final VocabTheme theme;
  final bool gridMode;
  const _ThemeDetailScreen({required this.theme, this.gridMode = false});

  @override
  State<_ThemeDetailScreen> createState() => _ThemeDetailScreenState();
}

class _ThemeDetailScreenState extends State<_ThemeDetailScreen> {
  bool _chunkReady = false;
  StudyMode _mode = StudyMode.all;

  @override
  void initState() {
    super.initState();
    UsagePages.view(UsagePages.vocab(widget.theme.id)); // 열람 기록
    MemorizedStore.load().then((_) {
      if (mounted) setState(() {});
    });
    // 한자 탭 탐색용 (백그라운드 로드, 없어도 표시는 됨)
    ChunkIndexService.instance.ensureLoaded().then((_) {
      if (mounted) setState(() => _chunkReady = true);
    });
  }

  void _cycleMode() {
    setState(() {
      _mode = StudyMode
          .values[(_mode.index + 1) % StudyMode.values.length];
    });
  }

  String get _modeLabel => switch (_mode) {
        StudyMode.all => tr('전체'),
        StudyMode.hideZh => tr('한자가림'),
        StudyMode.hideKo => tr('뜻가림'),
      };

  @override
  Widget build(BuildContext context) {
    final t = widget.theme;
    final words = [for (final s in t.sections) ...s.words];
    return Scaffold(
      backgroundColor: AppColors.xuanZhi,
      appBar: AppBar(
        backgroundColor: AppColors.xuanZhi,
        foregroundColor: AppColors.mo,
        elevation: 0,
        centerTitle: true,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${t.emoji} ${t.title}',
                style: const TextStyle(
                    color: AppColors.mo, fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            ValueListenableBuilder<int>(
              valueListenable: MemorizedStore.version,
              builder: (context, _, _) {
                final done =
                    words.where((w) => MemorizedStore.contains(w.zh)).length;
                return Text(
                  trf('{0}단어 · 외움 {1}', [t.wordCount, done]),
                  style: TextStyle(
                      color: AppColors.moLight, fontSize: 10, letterSpacing: 2),
                );
              },
            ),
          ],
        ),
        actions: [
          const KoReadingToggleAction(),
          IconButton(
            tooltip: trf('외우기 모드: {0} (탭하여 전환)', [_modeLabel]),
            onPressed: _cycleMode,
            icon: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                border: Border.all(
                  color: _mode == StudyMode.all
                      ? AppColors.moLight
                      : AppColors.zhuHong,
                ),
                color: _mode == StudyMode.all
                    ? null
                    : AppColors.zhuHong.withValues(alpha: 0.08),
              ),
              child: Text(
                _modeLabel,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: _mode == StudyMode.all
                      ? AppColors.moLight
                      : AppColors.zhuHong,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        // 아이폰 홈 표시줄·갤럭시 제스처 바 아래로 내용이 깔리지 않게
        top: false,
        child: Builder(builder: (context) {
          if (!widget.gridMode) {
            return ListView.builder(
              padding: EdgeInsets.fromLTRB(12, 8, 12, 24 + bottomInset(context)),
              itemCount: words.length,
              itemBuilder: (context, i) => _WordRow(
                key: ValueKey('${_mode.name}_${words[i].zh}_$i'),
                word: words[i],
                chunkReady: _chunkReady,
                mode: _mode,
              ),
            );
          }
          // 1×1 그리드 (메인 메뉴 스타일) — 단어별 아이콘
          return GridView.builder(
            padding: EdgeInsets.fromLTRB(14, 10, 14, 24 + bottomInset(context)),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 9,
              crossAxisSpacing: 9,
              childAspectRatio: 0.82,
            ),
            itemCount: words.length,
            itemBuilder: (context, i) => _WordTile(
              key: ValueKey('${_mode.name}_${words[i].zh}_$i'),
              word: words[i],
              fallbackEmoji: t.emoji,
              chunkReady: _chunkReady,
              mode: _mode,
            ),
          );
        }),
      ),
    );
  }
}

/// 1×1 단어 타일 — 아이콘 + 한자 + 독음 + 뜻. 탭 → 상세 시트(+TTS).
/// 외우기 모드에서는 가려진 부분을 탭으로 공개하고, 체크로 외움 표시.
class _WordTile extends StatefulWidget {
  final VocabWord word;
  final String fallbackEmoji;
  final bool chunkReady;
  final StudyMode mode;
  const _WordTile({
    super.key,
    required this.word,
    required this.fallbackEmoji,
    required this.chunkReady,
    this.mode = StudyMode.all,
  });

  @override
  State<_WordTile> createState() => _WordTileState();
}

class _WordTileState extends State<_WordTile> {
  bool _revealed = false;

  void _openSheet(BuildContext context, String rd, String ko) {
    TtsService.instance.speak(widget.word.zh);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.xuanZhi,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(2)),
      ),
      builder: (_) => _WordDetailSheet(
        word: widget.word,
        rd: rd,
        ko: ko,
        emoji: widget.word.ic ?? widget.fallbackEmoji,
        chunkReady: widget.chunkReady,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final word = widget.word;
    var rd = word.rd;
    var ko = trw(word.zh, word.ko);
    if ((rd.isEmpty || ko.isEmpty) && widget.chunkReady) {
      final ce = LexiconService.instance.lookup(word.zh);
      if (rd.isEmpty) rd = ce?.pinyin ?? '';
      if (ko.isEmpty) {
        ko = VocabCatalog.instance.koFor(word.zh) ??
            (ce != null && ce.meanings.isNotEmpty ? ce.meanings.first : '');
      }
    }
    final study = widget.mode != StudyMode.all;
    final hideZh = widget.mode == StudyMode.hideZh && !_revealed;
    final hideKo = widget.mode == StudyMode.hideKo && !_revealed;

    return ValueListenableBuilder<int>(
      valueListenable: MemorizedStore.version,
      builder: (context, _, _) {
        final memorized = MemorizedStore.contains(word.zh);
        return InkWell(
          onTap: () {
            if (study && !_revealed) {
              setState(() => _revealed = true);
              TtsService.instance.speak(word.zh);
            } else {
              _openSheet(context, rd, ko);
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            decoration: BoxDecoration(
              color: memorized && study
                  ? AppColors.jin.withValues(alpha: 0.10)
                  : AppColors.xuanZhi,
              border: Border.all(
                color: memorized && study
                    ? AppColors.zhuHong.withValues(alpha: 0.7)
                    : AppColors.jin.withValues(alpha: 0.7),
              ),
            ),
            child: Stack(
              children: [
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(word.ic ?? widget.fallbackEmoji,
                          style: const TextStyle(fontSize: 26)),
                      const SizedBox(height: 5),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          hideZh ? '???' : word.zh,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: hideZh ? AppColors.moLight : AppColors.mo,
                          ),
                        ),
                      ),
                      if (rd.isNotEmpty && !hideZh)
                        KoReadingText(
                          rd,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            fontStyle: FontStyle.italic,
                            color: AppColors.jinDeep,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      if (ko.isNotEmpty)
                        Text(
                          hideKo ? '???' : ko,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: hideKo ? AppColors.moLight : AppColors.mo,
                          ),
                        ),
                    ],
                  ),
                ),
                if (study || memorized)
                  Positioned(
                    top: -6,
                    right: -6,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                          minWidth: 30, minHeight: 30),
                      tooltip: memorized ? tr('외움 해제') : tr('외웠어요'),
                      onPressed: () => MemorizedStore.toggle(word.zh),
                      icon: Icon(
                        memorized
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        size: 18,
                        color: memorized
                            ? AppColors.zhuHong
                            : AppColors.moLight.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 단어 상세 시트 — 큰 한자(청크·한자 탐색 가능) + TTS.
class _WordDetailSheet extends StatelessWidget {
  final VocabWord word;
  final String rd;
  final String ko;
  final String emoji;
  final bool chunkReady;
  const _WordDetailSheet({
    required this.word,
    required this.rd,
    required this.ko,
    required this.emoji,
    required this.chunkReady,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 26 + bottomInset(context)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 44)),
            const SizedBox(height: 10),
            chunkReady
                ? SelectableHanziText(
                    text: word.zh,
                    tokens: ChunkIndexService.instance.tokensFor(word.zh),
                    chunks: ChunkIndexService.instance.chunkDict,
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      color: AppColors.mo,
                      height: 1.3,
                    ),
                  )
                : Text(
                    word.zh,
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      color: AppColors.mo,
                    ),
                  ),
            if (rd.isNotEmpty) ...[
              const SizedBox(height: 6),
              KoReadingText(
                rd,
                style: const TextStyle(
                  fontSize: 16,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w700,
                  color: AppColors.jinDeep,
                ),
              ),
            ],
            if (ko.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                ko,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.mo,
                ),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.zhuHong,
                foregroundColor: AppColors.xuanZhi,
                shape: const RoundedRectangleBorder(),
                padding:
                    const EdgeInsets.symmetric(horizontal: 26, vertical: 12),
              ),
              onPressed: () => TtsService.instance.speak(word.zh),
              icon: const Icon(Icons.volume_up),
              label: Text(tr('다시 듣기'),
                  style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }
}

class _WordRow extends StatefulWidget {
  final VocabWord word;
  final bool chunkReady;
  final StudyMode mode;
  const _WordRow({
    super.key,
    required this.word,
    required this.chunkReady,
    this.mode = StudyMode.all,
  });

  @override
  State<_WordRow> createState() => _WordRowState();
}

class _WordRowState extends State<_WordRow> {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    final word = widget.word;
    final chunkReady = widget.chunkReady;
    final study = widget.mode != StudyMode.all;
    final hideZh = widget.mode == StudyMode.hideZh && !_revealed;
    final hideKo = widget.mode == StudyMode.hideKo && !_revealed;

    return ValueListenableBuilder<int>(
      valueListenable: MemorizedStore.version,
      builder: (context, _, _) {
        final memorized = MemorizedStore.contains(word.zh);
        return InkWell(
          onTap: study && !_revealed
              ? () {
                  setState(() => _revealed = true);
                  TtsService.instance.speak(word.zh);
                }
              : null,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
            decoration: BoxDecoration(
              color: memorized && study
                  ? AppColors.jin.withValues(alpha: 0.08)
                  : null,
              border: Border(
                top: BorderSide(color: AppColors.jin.withValues(alpha: 0.25)),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      hideZh
                          ? const Text(
                              '???',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: AppColors.moLight,
                                height: 1.3,
                              ),
                            )
                          : chunkReady
                              ? SelectableHanziText(
                                  text: word.zh,
                                  tokens: ChunkIndexService.instance
                                      .tokensFor(word.zh),
                                  chunks:
                                      ChunkIndexService.instance.chunkDict,
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.mo,
                                    height: 1.3,
                                  ),
                                )
                              : Text(
                                  word.zh,
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.mo,
                                    height: 1.3,
                                  ),
                                ),
                      const SizedBox(height: 2),
                      Builder(builder: (context) {
                        var rd = word.rd;
                        var ko = trw(word.zh, word.ko);
                        if ((rd.isEmpty || ko.isEmpty) && chunkReady) {
                          final ce = LexiconService.instance.lookup(word.zh);
                          if (rd.isEmpty) rd = ce?.pinyin ?? '';
                          if (ko.isEmpty) {
                            ko = VocabCatalog.instance.koFor(word.zh) ??
                                (ce != null && ce.meanings.isNotEmpty
                                    ? ce.meanings.first
                                    : '');
                          }
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (rd.isNotEmpty && !hideZh)
                              KoReadingText(
                                rd,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontStyle: FontStyle.italic,
                                  color: AppColors.jinDeep,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            if (ko.isNotEmpty)
                              Text(
                                hideKo ? '???' : ko,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: hideKo
                                      ? AppColors.moLight
                                      : AppColors.mo,
                                ),
                              ),
                          ],
                        );
                      }),
                    ],
                  ),
                ),
                if (study || memorized)
                  IconButton(
                    tooltip: memorized ? tr('외움 해제') : tr('외웠어요'),
                    icon: Icon(
                      memorized
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      size: 20,
                      color: memorized
                          ? AppColors.zhuHong
                          : AppColors.moLight.withValues(alpha: 0.6),
                    ),
                    onPressed: () => MemorizedStore.toggle(word.zh),
                  ),
                IconButton(
                  icon: const Icon(Icons.volume_up,
                      size: 20, color: AppColors.zhuHong),
                  onPressed: () => TtsService.instance.speak(word.zh),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
