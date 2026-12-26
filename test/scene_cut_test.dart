import 'package:flutter_test/flutter_test.dart';
import 'package:chinese_universe/services/art_service.dart';
import 'package:chinese_universe/services/content_sync.dart';
import 'package:chinese_universe/services/learner_prefs.dart';

/// 회화 그림이 대사보다 앞서 나오지 않는다 — 대사를 컷 수로 고르게 나눈다(2026-12-26).
void main() {
  List<int> cuts(int total, int c) => [for (var i = 0; i < total; i++) SceneArtService.cutNo(i, total, c)];

  test('줄 수·컷 수별 컷 번호', () {
    expect(cuts(8, 4), [1, 1, 2, 2, 3, 3, 4, 4]);
    expect(cuts(10, 4), [1, 1, 1, 2, 2, 3, 3, 3, 4, 4]);
    expect(cuts(12, 4), [1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4]);
    expect(cuts(14, 4), [1, 1, 1, 1, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4]);
  });

  test('컷이 줄 수의 반(홀수면 올림)이면 두 줄에 한 컷 그대로', () {
    for (var n = 1; n <= 20; n++) {
      expect(cuts(n, (n + 1) ~/ 2), [for (var i = 0; i < n; i++) i ~/ 2 + 1], reason: '$n줄');
    }
  });

  test('빠진 컷은 가장 가까운 컷, 컷이 없으면 null', () {
    expect(SceneArtService.pick({1: 'a', 2: 'b', 4: 'd'}, 4, 8), 'b');
    expect(SceneArtService.pick({3: 'c', 4: 'd'}, 0, 8), 'c');
    expect(SceneArtService.pick({}, 0, 8), isNull);
  });

  test('여자판은 여자판의 컷 수로 센다', () async {
    final keep = LearnerPrefs.gender.value;
    addTearDown(() {
      LearnerPrefs.gender.value = keep;
      ContentSync.instance.sceneIndex = {};
    });
    ContentSync.instance.sceneIndex = {
      'x': {for (var c = 1; c <= 4; c++) c: 'm$c'},
      'x_f': {1: 'f1', 2: 'f2'},
    };
    Future<String> at(int i) async => (await SceneArtService.instance.urlFor('x', i, total: 12))!.split('/').last;
    LearnerPrefs.gender.value = 'female';
    expect([await at(5), await at(6)], ['f1', 'f2']);
    LearnerPrefs.gender.value = 'male';
    expect([await at(5), await at(6), await at(11)], ['m2', 'm3', 'm4']);
  });
}
