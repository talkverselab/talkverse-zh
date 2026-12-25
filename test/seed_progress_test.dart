import 'package:chinese_universe/core/prefs.dart';
import 'package:chinese_universe/data/db/app_database.dart';
import 'package:chinese_universe/data/db/seed_loader.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 자료 번호가 바뀌어 DB 를 다시 채워도 학습 기록은 같은 문장에 남아야 한다.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  late AppDatabase db;
  late Prefs prefs;

  setUp(() async {
    prefs = await Prefs.getInstance();
    await prefs.clear();
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await SeedLoader(db).seedIfNeeded();
  });
  tearDown(() => db.close());

  Future<void> learn(int id) => db.into(db.userProgress).insert(UserProgressCompanion.insert(
        turnId: Value(id),
        learned: const Value(true),
        favorite: const Value(true),
        lastReviewed: Value(DateTime(2026, 11, 1)),
        reviewCount: const Value(5),
      ));

  test('다시 채워도 배운 문장·즐겨찾기·복습 횟수가 같은 문장에 남고, 없어진 문장의 기록만 버린다', () async {
    final turns = await db.select(db.turns).get();
    final t = turns[203];
    await learn(t.id);
    final gone = await db.into(db.turns).insert(TurnsCompanion.insert(level: 'L1', episodeId: const Value('gone'), num: 1, speaker: 'A', zh: '你好'));
    await learn(gone);

    await prefs.setInt('db_version', -1);
    await SeedLoader(db).seedIfNeeded();

    final after = await db.select(db.turns).get();
    expect(after.length, turns.length);
    final same = after.singleWhere((r) => r.key == t.key);
    expect(same.id, isNot(t.id), reason: 'id 가 새로 매겨진 상황이어야 뜻이 있다');
    expect(same.zh, t.zh);
    final p = (await db.select(db.userProgress).get()).single;
    expect(p.turnId, same.id);
    expect(p.learned && p.favorite, isTrue);
    expect(p.reviewCount, 5);
    expect(p.lastReviewed, DateTime(2026, 11, 1));
  });

  test('말하기 최고 단계: 턴 id 로 적힌 옛 기록이 같은 문장으로 옮겨지고 다시 채워도 남는다', () async {
    final t = (await db.select(db.turns).get())[10];
    await prefs.setInt('speak_best_${t.id}', 3);
    await SeedLoader(db).seedIfNeeded(); // 번호가 같아도 옮긴다
    expect(prefs.getInt(t.speakBestKey), 3);
    expect(prefs.containsKey('speak_best_${t.id}'), isFalse);

    await prefs.setInt('db_version', -1);
    await SeedLoader(db).seedIfNeeded();
    final same = (await db.select(db.turns).get()).singleWhere((r) => r.key == t.key);
    expect(prefs.getInt(same.speakBestKey), 3);
  });

  test('다시 채우다 멈추면 통째로 되돌아가 기록이 남는다', () async {
    final t = (await db.select(db.turns).get())[5];
    await learn(t.id);
    await db.customStatement("CREATE TRIGGER stop BEFORE INSERT ON turns BEGIN SELECT RAISE(ABORT, 'stop'); END");
    await prefs.setInt('db_version', -1);
    await expectLater(SeedLoader(db).seedIfNeeded(), throwsA(anything));

    expect((await db.select(db.userProgress).get()).single.turnId, t.id);
    expect((await db.select(db.turns).get()).any((r) => r.id == t.id), isTrue);
    expect(prefs.getInt('db_version'), -1, reason: '다음에 켤 때 다시 채운다');
  });
}
