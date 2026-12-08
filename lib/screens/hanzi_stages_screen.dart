import 'dart:convert';
import 'package:flutter/material.dart' hide Text;

import '../core/tr_text.dart';
import '../core/embed_env.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../core/theme.dart';
import '../widgets/chinese_decor.dart';
import 'hanzi_learn_screen.dart';
import 'hanzi_quiz_screen.dart';
import '../core/l10n.dart';
import '../core/level_label.dart';

/// 한자 허브 — 회화 시작점 209자 / HSK 1~5급 1,500자 선택.
/// learn = true 면 단계를 누를 때 「한자 배우기」(글자 정보 먼저 → 문제), 아니면 바로 4지선다.
class HanziHubScreen extends StatelessWidget {
  final bool learn;
  const HanziHubScreen({super.key, this.learn = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.xuanZhi,
      appBar: AppBar(title: Text(learn ? tr('한자 배우기') : tr('한자'))),
      body: SafeArea(
        // 아이폰 홈 표시줄·갤럭시 제스처 바 아래로 내용이 깔리지 않게
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _HubCard(
              seal: '崖',
              title: tr('절벽 한자 L0~L3'),
              sub: tr('영화·드라마 대사 빈도 · L0 129 · L1 226 · L2 411 · L3 2,000'),
              color: AppColors.copper,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => HanziStagesScreen(
                    asset: 'assets/data/hanzi/hanzi_cliff.json',
                    seal: '崖',
                    kicker: 'Hanzi cliff · 2,000 chars',
                    learn: learn,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _HubCard(
              seal: '209',
              title: tr('회화 시작점 한자 209'),
              sub: tr('20자 × 10단계 · 회화 토큰 89% 청취 커버'),
              color: AppColors.zhuHong,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => HanziStagesScreen(learn: learn)),
              ),
            ),
            const SizedBox(height: 12),
            _HubCard(
              seal: 'HSK',
              title: tr('HSK 1~5급 한자 1500'),
              sub: tr('회화 빈도순 5단계 × 300자 · 20자씩 75소단계'),
              color: const Color(0xFFC62828),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => HanziStagesScreen(
                    asset: 'assets/data/hanzi/hanzi_hsk1500.json',
                    seal: '1500',
                    kicker: 'HSK 1-5 · 1,500 chars',
                    learn: learn,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HubCard extends StatelessWidget {
  final String seal, title, sub;
  final Color color;
  final VoidCallback onTap;
  const _HubCard({
    required this.seal,
    required this.title,
    required this.sub,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.xuanZhi,
          border: Border.all(color: AppColors.jin.withValues(alpha: 0.6)),
          boxShadow: [
            BoxShadow(
              color: AppColors.mo.withValues(alpha: 0.06),
              blurRadius: 6,
              offset: const Offset(1, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            SealStamp(text: seal, size: 52, color: color),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.mo)),
                  const SizedBox(height: 4),
                  Text(sub,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.moLight, height: 1.4)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.moLight),
          ],
        ),
      ),
    );
  }
}

/// 한자 단계 목록. JSON `stages[]` 필수, `phases[]` 있으면 큰 단계로 묶어 표시.
class HanziStagesScreen extends StatefulWidget {
  final String asset;
  final String seal;
  final String kicker;
  final bool learn; // 단계 → 「한자 배우기」(글자 정보 먼저) / false 면 바로 문제
  const HanziStagesScreen({
    super.key,
    this.asset = 'assets/data/hanzi/hanzi_stages.json',
    this.seal = '209',
    this.kicker = 'Phase 2 sweet spot',
    this.learn = false,
  });

  @override
  State<HanziStagesScreen> createState() => _HanziStagesScreenState();
}

class _HanziStagesScreenState extends State<HanziStagesScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  int _openPhase = 1;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final raw = await rootBundle.loadString(assetPath(widget.asset));
    setState(() {
      _data = json.decode(raw) as Map<String, dynamic>;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final rawTitle = _data?['title'] as String?;
    final title = rawTitle == null ? tr('한자') : tr(rawTitle); // 자료 제목 = 메뉴 문구와 같은 키
    final subtitle = _data?['subtitle'] as String? ?? '';
    return Scaffold(
      backgroundColor: AppColors.xuanZhi,
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title,
                style: const TextStyle(
                    color: AppColors.mo,
                    fontWeight: FontWeight.w800,
                    fontSize: 15)),
            const SizedBox(height: 2),
            Text(subtitle,
                style: const TextStyle(
                    color: AppColors.moLight, fontSize: 10, letterSpacing: 1),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ],
        ),
        backgroundColor: AppColors.xuanZhi,
        foregroundColor: AppColors.mo,
        elevation: 0,
        centerTitle: true,
      ),
      body: SafeArea(
        // 아이폰 홈 표시줄·갤럭시 제스처 바 아래로 내용이 깔리지 않게
        top: false,
        child: _loading || _data == null
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.zhuHong))
            : _buildBody(),
      ),
    );
  }

  Widget _header(List stages) {
    final total = _data!['total'] ?? stages.fold<int>(
        0, (s, e) => s + ((e as Map)['chars'] as List).length);
    final phases = (_data!['phases'] as List?) ?? const [];
    final cliff = phases.isNotEmpty && (phases.first as Map)['name'] != null; // 절벽 한자(R1~R5)
    final headline = phases.isEmpty
        ? trf('20자 × {0}단계', [stages.length])
        : cliff
            ? trf('L0~L{0} · 20자 단원 {1}', [phases.length - 2, stages.length])
            : trf('{0}단계 × 300자', [phases.length]);
    final desc = phases.isEmpty
        ? tr('누적 4지선다 — 회화 토큰 89% 청취 커버')
        : cliff
            ? trf('영화·드라마 대사 한자 빈도 · L0 {0}자만 익혀도 한자 {1}% 커버', [_l0(phases)['to'], _l0(phases)['coverage_pct']])
            : trf('회화 빈도순 · 1단계 300자만 익혀도 회화 한자 {0}% 커버', [(phases.first as Map)['coverage_pct']]);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.zhuHongDeep, AppColors.zhuHong],
        ),
        border: Border.all(color: AppColors.jin, width: 1.2),
      ),
      child: Row(
        children: [
          SealStamp(text: widget.seal, size: 56),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.kicker,
                  style: const TextStyle(
                    color: AppColors.jinBright,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  trf('{0} · {1}자', [headline, total]),
                  style: const TextStyle(
                    color: AppColors.xuanZhi,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  desc,
                  style: TextStyle(
                    color: AppColors.xuanZhi.withValues(alpha: 0.9),
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 화면 이름이 같은 구간(R1·R2 = L0)을 한 줄로 묶는다 — 자료의 phase 번호는 그대로 두고 보이는 줄만 합친다(2026-12-03).
  static List<Map<String, dynamic>> _merged(List phases) {
    final out = <Map<String, dynamic>>[];
    for (final p in phases.cast<Map>()) {
      final name = p['name'];
      if (out.isNotEmpty && name is String && out.last['name'] is String && cliffL(out.last['name'] as String) == cliffL(name)) {
        out.last
          ..['to'] = p['to']
          ..['coverage_pct'] = p['coverage_pct']
          ..['phases'] = [...(out.last['phases'] as List), p['phase']];
      } else {
        out.add({...p.cast<String, dynamic>(), 'phases': [p['phase']]});
      }
    }
    return out;
  }

  static Map<String, dynamic> _l0(List phases) => _merged(phases).first;

  Widget _buildBody() {
    final stages = (_data!['stages'] as List?) ?? [];
    final phases = (_data!['phases'] as List?) ?? const [];
    final children = <Widget>[_header(stages), const SizedBox(height: 12)];

    if (phases.isEmpty) {
      children.addAll(List.generate(stages.length, (i) {
        final s = stages[i] as Map<String, dynamic>;
        return _StageRow(stageData: s, allStages: stages, learn: widget.learn);
      }));
    } else {
      for (final p in _merged(phases)) {
        final n = p['phase'] as int;
        final ns = (p['phases'] as List).cast<int>();
        final mine = stages
            .cast<Map<String, dynamic>>()
            .where((s) => ns.contains(s['phase']))
            .toList();
        final open = _openPhase == n;
        children.add(
          InkWell(
            onTap: () => setState(() => _openPhase = open ? 0 : n),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: open ? AppColors.zhuHong : AppColors.xuanZhiDeep,
                border: Border.all(color: AppColors.jin.withValues(alpha: 0.6)),
              ),
              child: Row(
                children: [
                  Text(
                    p['name'] is String ? cliffL(p['name'] as String) : trf('{0}단계', [n]),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: open ? AppColors.xuanZhi : AppColors.mo,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      trf('{0}~{1}번째 한자 · 누적 커버 {2}%', [p['from'], p['to'], p['coverage_pct']]),
                      style: TextStyle(
                        fontSize: 11,
                        color: open
                            ? AppColors.xuanZhi.withValues(alpha: 0.9)
                            : AppColors.moLight,
                      ),
                    ),
                  ),
                  Icon(open ? Icons.expand_less : Icons.expand_more,
                      color: open ? AppColors.xuanZhi : AppColors.moLight),
                ],
              ),
            ),
          ),
        );
        if (open) {
          children.addAll(
              mine.map((s) => _StageRow(stageData: s, allStages: stages, learn: widget.learn)));
          children.add(const SizedBox(height: 6));
        }
      }
    }
    children.add(const SizedBox(height: 20));
    return ListView(padding: const EdgeInsets.all(16), children: children);
  }
}

class _StageRow extends StatelessWidget {
  final Map<String, dynamic> stageData;
  final List allStages;
  final bool learn;

  const _StageRow({required this.stageData, required this.allStages, this.learn = false});

  @override
  Widget build(BuildContext context) {
    final stage = stageData['stage'] as int;
    final chars = (stageData['chars'] as List?) ?? [];
    final preview =
        chars.take(8).map((c) => (c as Map)['char'] as String).join(' ');
    final cov = stageData['coverage_pct'];

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => learn
                ? HanziLearnStageScreen(stage: stage, allStages: allStages)
                : HanziQuizScreen(stage: stage, allStages: allStages),
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.xuanZhi,
            border: Border.all(color: AppColors.jin.withValues(alpha: 0.5)),
            boxShadow: [
              BoxShadow(
                color: AppColors.mo.withValues(alpha: 0.06),
                blurRadius: 6,
                offset: const Offset(1, 2),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  alignment: Alignment.center,
                  color: AppColors.zhuHong,
                  child: Text(
                    '$stage',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: AppColors.xuanZhi,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            trf('단계 {0}', [stage]),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.mo,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 1),
                            color: AppColors.jin.withValues(alpha: 0.2),
                            child: Text(
                              trf('{0}자', [chars.length]),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.mo,
                              ),
                            ),
                          ),
                          if (cov != null) ...[
                            const SizedBox(width: 6),
                            Text(
                              trf('누적 {0}%', [cov]),
                              style: const TextStyle(
                                  fontSize: 10, color: AppColors.moLight),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$preview …',
                        style: const TextStyle(
                          fontSize: 16,
                          color: AppColors.mo,
                          height: 1.3,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Icon(learn ? Icons.menu_book : Icons.quiz, color: AppColors.zhuHong),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
