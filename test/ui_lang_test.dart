import 'package:chinese_universe/core/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => AppLangPrefs.debugSet(AppLang.ko, const {}));

  test('화면 언어: 29개(번체 없음, 간체는 中文 하나), 코드가 겹치지 않는다', () {
    expect(AppLang.values.length, 29);
    expect(AppLang.values.map((l) => l.code).toSet().length, 29);
    expect(AppLang.values.any((l) => l.code == 'zh-Hant' || l.code == 'zh-Hans'), isFalse);
    expect(AppLang.values.map((l) => l.code).skip(22).toList(), ['ru', 'tr', 'pl', 'hu', 'el', 'ar', 'fa']);
    expect(AppLang.values.where((l) => l.rtl).map((l) => l.code).toList(), ['ar', 'fa']);
  });

  test('화살표: 아랍어·페르시아어 화면에서는 ←', () {
    AppLangPrefs.debugSet(AppLang.ar, const {});
    expect(arrowFwd, '←');
    AppLangPrefs.debugSet(AppLang.ru, const {});
    expect(arrowFwd, '→');
  });

  test('찾는 차례: 번역 묶음 → 앱 안 사전 → 영어 → 한국어', () {
    AppLangPrefs.debugSet(AppLang.ko, const {});
    expect(tr('다음'), '다음');
    AppLangPrefs.debugSet(AppLang.th, const {'다음': 'ถัดไป', '{0}편 남음': 'เหลือ {0} ตอน'});
    expect(tr('다음'), 'ถัดไป');
    expect(trf('{0}편 남음', [3]), 'เหลือ 3 ตอน');
    expect(tr('건너뛰기'), 'Skip'); // 묶음에 없으면 영어
    expect(tr('사전에 없는 말'), '사전에 없는 말');
    AppLangPrefs.debugSet(AppLang.ja, const {});
    expect(tr('건너뛰기'), 'スキップ');
    AppLangPrefs.debugSet(AppLang.ja, const {'건너뛰기': '飛ばす'});
    expect(tr('건너뛰기'), '飛ばす'); // 묶음이 앱 안 사전을 덮는다
  });

  test('묶음 읽기: 빈 값은 버린다', () {
    expect(AppLangPrefs.parseBundle('{"s":{"가":"a","나":""}}'), {'가': 'a'});
  });

  test('뜻풀이: 화면 문구 묶음 → 뜻풀이 묶음 → 영어 뜻풀이, 없으면 한국어 그대로, 한글 없는 글은 그대로', () {
    AppLangPrefs.debugSet(AppLang.th, const {'다음': 'ถัดไป'}, const {'내 푸딩 없어졌어?': 'พุดดิ้งของฉันหายไปเหรอ', '다음': 'x'});
    expect(trc('내 푸딩 없어졌어?'), 'พุดดิ้งของฉันหายไปเหรอ');
    expect(trc(' 내 푸딩 없어졌어? '), ' พุดดิ้งของฉันหายไปเหรอ ');
    expect(trc('다음'), 'ถัดไป');
    expect(trc('건너뛰기'), '건너뛰기');
    AppLangPrefs.debugSet(AppLang.th, const {}, const {}, const {'죽을 먹다': 'eat porridge'});
    expect(trc('죽을 먹다'), 'eat porridge'); // 그 언어 뜻풀이가 없으면 영어 뜻풀이
    expect(trc('我的布丁没了？'), '我的布丁没了？');
    AppLangPrefs.debugSet(AppLang.ko, const {}, const {'가': 'a'});
    expect(trc('가'), '가');
  });
}
