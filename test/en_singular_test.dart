import 'package:flutter_test/flutter_test.dart';
import 'package:chinese_universe/core/l10n.dart';

void main() {
  test('영어 단수', () {
    expect(enSingular('1 episodes'), '1 episode');
    expect(enSingular('Current course · 1 episodes · 11 episodes'), 'Current course · 1 episode · 11 episodes');
    expect(enSingular('21 days, 1 days, 1 families, 0.1 days'), '21 days, 1 day, 1 family, 0.1 days');
    expect(enSingular('Lesson 1 Days'), 'Lesson 1 Day');
  });
}
