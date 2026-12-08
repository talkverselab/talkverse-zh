import 'package:flutter/foundation.dart';
import '../core/l10n.dart';
import '../core/prefs.dart';

/// 학습자 프로필(「나」) — 2026-11-02 사용자 지시 "성별이 정해지면 나가 나오는 거니까".
/// 회화의 화자 A = 학습자. 성별 → A 의 목소리(나중엔 장면 그림의 A 도), 이름 → `{name}` 자리.
class LearnerPrefs {
  LearnerPrefs._();
  static const _kName = 'learner_name';
  static const _kGender = 'learner_gender'; // male | female

  static final ValueNotifier<String> name = ValueNotifier('');
  static final ValueNotifier<String> gender = ValueNotifier('male');

  static Future<void> load() async {
    final p = await Prefs.getInstance();
    name.value = p.getString(_kName) ?? '';
    gender.value = p.getString(_kGender) ?? 'male';
  }

  static Future<void> setName(String v) async {
    name.value = v.trim();
    (await Prefs.getInstance()).setString(_kName, name.value);
  }

  static Future<void> setGender(String v) async {
    gender.value = v == 'female' ? 'female' : 'male';
    (await Prefs.getInstance()).setString(_kGender, gender.value);
  }

  static bool get isFemale => gender.value == 'female';

  /// 화자 코드 → 목소리 성별. A = 학습자(프로필), C = 남성 조연, 그 밖(B·D) = 여성.
  static String voiceGender(String speaker) => speaker == 'A' ? gender.value : (speaker == 'C' ? 'male' : 'female');

  /// 이름을 안 정했을 때의 학습자 이름 — 전 언어 Alex(남)·Stella(여), 한국 이름은 쓰지 않는다(uk 공지 12-02).
  static String get defaultName => isFemale ? 'Stella' : 'Alex';

  /// 보이는 이름(안 정했으면 기본 이름).
  static String get shownName => name.value.isNotEmpty ? name.value : defaultName;

  /// 본문의 `{name}` 치환. 이름이 없으면 기본 이름(Alex·Stella).
  static String fill(String text, {bool ko = false}) {
    if (!text.contains('{')) return text;
    // 다른 화면 언어: 이름을 끼우기 전에 옮긴 글부터 찾는다(끼운 뒤에는 원문과 달라 못 찾는다 — 2026-12-08)
    text = trc(text);
    final n = shownName;
    return text.replaceAll('{name}', n).replaceAll(RegExp(r'\{(country|city|lang)\}'), '○○');
  }
}
