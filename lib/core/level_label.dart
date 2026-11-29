// 화면 표기(사용자 11-29, `~/talkverse/VI_STANDARD.md` §1): 단계·구간 이름은 Level 약자 L.
// **보이는 글자만** 바꾼다 — 내부 키(`R1`, `r1_` 편 id, `dialogues/R1/`, 열람 기록 page id)는 서버·잠금 때문에 그대로.

/// 절벽 구간(단어·한자): R1~R5 → L0~L4(한 칸 내림).
String cliffL(String r) {
  final m = RegExp(r'^R([1-5])$').firstMatch(r);
  return m == null ? r : 'L${int.parse(m.group(1)!) - 1}';
}

/// 회화 단계: 번호 그대로 R0~R5 → L0~L5.
String dialogueL(String r) => RegExp(r'^R[0-5]$').hasMatch(r) ? 'L${r.substring(1)}' : r;

/// 커리큘럼 단계 배지: 숫자 키 '2' → 'L2', 단계표가 없을 때의 R 키는 회화 단계와 같게.
String stageL(String k) => RegExp(r'^\d+$').hasMatch(k) ? 'L$k' : dialogueL(k);

/// 언어감각 급: 화면은 S1~S10(S = 세션) — 커리큘럼 L 과 헷갈리지 않게. 내부 id·page id·영상 주소는 `L<n>` 그대로.
String senseLabel(String id) => id.replaceFirst(RegExp(r'^L'), 'S');
