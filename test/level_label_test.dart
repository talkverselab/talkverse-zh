import 'package:flutter_test/flutter_test.dart';
import 'package:chinese_universe/core/level_label.dart';

void main() {
  test('절벽 구간 화면 이름 L0A·L0B·L1·L2·L3, 회화는 L1~L4', () {
    expect(['R1', 'R2', 'R3', 'R4', 'R5'].map(cliffL), ['L0A', 'L0B', 'L1', 'L2', 'L3']);
    expect(['R1', 'R2', 'R3', 'R4'].map(dialogueL), ['L1', 'L2', 'L3', 'L4']);
    expect(dialogueL('R5'), 'R5'); // 없는 단계
    expect(cliffL('회화'), '회화');
  });
}
