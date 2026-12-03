// 화면 표기(사용자 11-29·12-01, `~/talkverse/VI_STANDARD.md` §1): 단계·구간 이름은 Level 약자 L.
// **보이는 글자만** 바꾼다 — 내부 키(`R1`, `r1_` 편 id, `dialogues/R1/`, 열람 기록 page id)는 서버·잠금 때문에 그대로.

/// 절벽 구간(단어·한자): R1·R2 → L0, R3~R5 → L1·L2·L3(사용자 12-03 — 앞 두 구간을 L0 하나로 합침). 내부 키는 R1~R5 그대로(학습 기록·서버 자료 보존).
const kCliffNames = ['L0', 'L0', 'L1', 'L2', 'L3'];
String cliffL(String r) {
  final m = RegExp(r'^R([1-5])$').firstMatch(r);
  return m == null ? r : kCliffNames[int.parse(m.group(1)!) - 1];
}

/// 회화 단계: R1~R4 → L1~L4 네 단계까지(L5 없음, 사용자 12-01). 절벽 구간 이름과는 따로다.
String dialogueL(String r) => RegExp(r'^R[0-4]$').hasMatch(r) ? 'L${r.substring(1)}' : r;

/// 커리큘럼 단계 배지: 숫자 키 '2' → 'L2', 단계표가 없을 때의 R 키는 회화 단계와 같게.
String stageL(String k) => RegExp(r'^\d+$').hasMatch(k) ? 'L$k' : dialogueL(k);

/// 언어감각 급: 화면은 S1~S10(S = 세션) — 커리큘럼 L 과 헷갈리지 않게. 내부 id·page id·영상 주소는 `L<n>` 그대로.
String senseLabel(String id) => id.replaceFirst(RegExp(r'^L'), 'S');
