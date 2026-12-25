import 'package:flutter/material.dart' hide Text;

import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/theme.dart';
import '../services/dialogue_service.dart';
import '../services/lexicon_service.dart';
import 'selectable_hanzi.dart' show showChunkSheet;

/// 문장의 내용어(레마) 칩 — 단어장에 있는 말은 누르면 단어 시트, 없는 말은 회색(사용자 지시 2026-11-04 "문장 레마별로 단어장이랑 연결").
/// 같은 기본형은 한 번만. 단어장에 없는 레마 목록은 uk 세션이 채운다(data/review/lemmas_missing.csv).
class LemmaChips extends StatelessWidget {
  final DialogueTurn turn;
  final bool compact;
  const LemmaChips({super.key, required this.turn, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final seen = <String>{};
    final lemmas = [for (final l in turn.lemmas) if (seen.add(l.base)) l];
    if (lemmas.isEmpty) return const SizedBox.shrink();
    return FutureBuilder<Map<String, LemmaHit>>(
      key: ValueKey('${turn.num}:${turn.zh}'),
      future: LexiconService.instance.byLemmas(lemmas.map((l) => l.base)),
      builder: (context, snap) {
        final found = snap.data ?? const {};
        return Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final l in lemmas)
              _Chip(
                label: l.base,
                gloss: trwShort(l.base, l.gloss.isNotEmpty ? l.gloss : found[l.base]?.gloss ?? ''),
                compact: compact,
                onTap: found[l.base] == null ? null : () => showChunkSheet(context, l.base, pinyin: l.reading, gloss: l.gloss),
              ),
            if (snap.connectionState == ConnectionState.done && found.isEmpty)
              Padding(padding: const EdgeInsets.only(top: 2), child: Text(tr('단어장에 없는 말'), style: AppFonts.captionText(size: 10))),
          ],
        );
      },
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final String? gloss;
  final bool compact;
  final VoidCallback? onTap;
  const _Chip({required this.label, this.gloss, this.compact = false, this.onTap});
  @override
  Widget build(BuildContext context) {
    final on = onTap != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 9, vertical: compact ? 3 : 4),
        decoration: BoxDecoration(
          color: on ? AppColors.xuanZhi : AppColors.xuanZhiDeep,
          border: Border.all(color: on ? AppColors.copper.withValues(alpha: 0.7) : AppColors.line),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(label, style: AppFonts.zhText(size: compact ? 12 : 13.5, weight: FontWeight.w600, color: on ? AppColors.mo : AppColors.muted, height: 1.2)),
          if (gloss != null && gloss!.isNotEmpty) ...[
            const SizedBox(width: 5),
            Text(gloss!, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppFonts.captionText(size: compact ? 10 : 11, color: AppColors.moLight)),
          ],
        ]),
      ),
    );
  }
}
