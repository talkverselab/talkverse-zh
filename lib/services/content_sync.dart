import 'dart:async';
import '../core/embed_env.dart';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/widgets.dart';
import '../core/prefs.dart';

/// 그림(장면 컷·단어 그림) 기기 내려받기 + 버전 관리 — 사용자 지시 2026-11-04(일본어앱 `content_sync.dart` 를 옮김)
/// "앱 시작할 때 로딩하면서 다운로드 받고, 업데이트 번호가 다르면 갱신".
///
/// - 시작 때 매니페스트 둘(단어 그림 `/art/zh/manifest`, 장면 컷 `/art/zh/scene/manifest`)을 받아
///   기기에 맞는 크기(폰 584·512, 태블릿 1168·512)의 파일 목록을 만들고, 그 목록의 `?v=` 해시로 **그림 버전**을 계산한다.
/// - 저장된 버전과 다르면(처음 설치 포함) 묻는 화면(`SyncScreen`)을 띄우고, 「지금 받기」를 누른 뒤에만 바뀐 파일을 내려받는다(같은 `?v=` 는 건너뜀).
///   「나중에」 = 받지 않는다(받던 중이면 멈춘다). 그림 판이 바뀌기 전에는 켤 때 다시 묻지 않고 프로필 → 설정에서 이어 받는다(12-25).
///   아직 없는 그림·소리는 볼 때 네트워크로 나온다.
/// - 파일은 앱 지원 폴더 `art/<키>` 에 두고, 색인 `art/index.json`(키 → v) 으로 관리한다.
/// - 그림을 그리는 쪽은 `artProvider(url)` 로 — 기기에 있으면 파일, 없으면 네트워크.
/// - 회화·단어 DB 버전은 번들 `assets/data/version.json` 의 `db` 번호(SeedLoader 가 비교).
/// 회화 음성 한 줄(매니페스트 `/art/zh/audio/manifest` 의 item) — 2026-11-07, 구조 = 일본어앱 docs/DIALOGUE_AUDIO.md.
class AudioLine {
  final String key; // audio/zh/<편>/<턴>_<m|f>.mp4?v=…
  final int ms;
  final String text; // 그 음성이 읽는 본문(이름이 들어간 글)
  final String reading; // 병음
  final String rd; // 한글 독음
  const AudioLine(this.key, this.ms, this.text, this.reading, this.rd);
}

class SyncProgress {
  final String phase; // idle | manifest | download | done | offline
  final int done, total;
  final bool running;
  const SyncProgress(this.phase, this.done, this.total, this.running);
  double get ratio => total == 0 ? 0 : done / total;
}

class ContentSync {
  ContentSync._();
  static final ContentSync instance = ContentSync._();

  static const wordsManifestUrl = 'https://auth.talkverse.uk/art/zh/manifest';
  static const sceneManifestUrl = 'https://auth.talkverse.uk/art/zh/scene/manifest';
  static const _prefVersion = 'art_version_v1';
  static const _prefScene = 'art_scene_manifest_v1';
  static const audioManifestUrl = 'https://auth.talkverse.uk/art/zh/audio/manifest';
  static const _prefAudio = 'art_audio_manifest_v1';
  static const _prefLater = 'art_later_v1'; // 「나중에」를 누른 그림 판
  static const _concurrency = 6;

  /// 켤 때 그림 목록을 기다리는 시간(전에는 10초).
  static const startupWait = Duration(seconds: 5);

  final ValueNotifier<SyncProgress> progress = ValueNotifier(const SyncProgress('idle', 0, 0, false));
  Directory? _dir;
  final Map<String, String> _index = {}; // 키(?v 뺀 것) → v
  final Map<String, String> _wanted = {}; // 키 → v (이번 버전 목록)
  String _base = 'https://auth.talkverse.uk/art';
  String? _wantedVersion;
  String? _artVersion; // 음성을 뺀 그림만의 판 — 학습자 성별을 바꿔도(받을 음성이 달라짐) 「나중에」를 다시 묻지 않게
  bool _large = false;
  bool _female = false; // 학습자 성별 판(m|f)의 음성만 내려받는다
  Map<String, Map<int, Map<String, AudioLine>>> audioIndex = {}; // 편id → {턴 → {m|f → 음성}}
  bool _cancel = false;
  Map<String, Map<int, String>> sceneIndex = {}; // 편id → {컷 → 키(?v 포함)} — SceneArtService 가 네트워크 전에 본다
  String get base => _base;

  /// 시작 때 한 번. 색인을 읽고 매니페스트를 받아 "받을 게 있는지"를 돌려준다(오프라인이면 false).
  Future<bool> init({bool large = false, bool female = false}) => _initing = _init(large: large, female: female);
  Future<bool>? _initing;

  Future<bool> _init({required bool large, required bool female}) async {
    _large = large;
    _female = female;
    try {
      _dir = Directory('${await dataDir()}/art');
      if (!await _dir!.exists()) await _dir!.create(recursive: true);
      final f = File('${_dir!.path}/index.json');
      if (await f.exists()) _index.addAll((json.decode(await f.readAsString()) as Map).cast<String, String>());
    } catch (e) {
      debugPrint('ContentSync: 색인 읽기 실패 $e');
    }
    final prefs = await Prefs.getInstance();
    // 저장된 장면 매니페스트가 있으면 먼저 색인으로(오프라인 대비)
    final cachedScene = prefs.getString(_prefScene);
    if (cachedScene != null) _applyScene(cachedScene);
    final cachedAudio = prefs.getString(_prefAudio);
    if (cachedAudio != null) _applyAudio(cachedAudio);
    progress.value = const SyncProgress('manifest', 0, 0, true);
    final ok = await _fetchManifests(prefs);
    if (!ok) {
      progress.value = const SyncProgress('offline', 0, 0, false);
      return false;
    }
    final missing = _missing.length;
    final stored = prefs.getString(_prefVersion);
    final need = missing > 0 && stored != _wantedVersion && prefs.getString(_prefLater) != _artVersion;
    progress.value = SyncProgress(missing > 0 ? 'download' : 'done', _wanted.length - missing, _wanted.length, false);
    if (missing == 0 && stored != _wantedVersion) await prefs.setString(_prefVersion, _wantedVersion!);
    return need;
  }

  Iterable<String> get _missing => _wanted.entries.where((e) => _index[e.key] != e.value).map((e) => e.key);

  /// 설정에서 열 때 — 목록을 새로 받아 남은 것을 센다(받지는 않는다). 목록을 못 받으면 false.
  Future<bool> check({required bool female}) async {
    try {
      await _initing; // 켤 때 하던 목록 받기가 늦게 끝나 받는 중에 목록을 갈아치우지 않게
    } catch (_) {}
    if (_running != null) return true;
    _female = female;
    final ok = _dir != null && await _fetchManifests(await Prefs.getInstance());
    final n = _missing.length;
    progress.value = SyncProgress(!ok ? 'offline' : n > 0 ? 'download' : 'done', _wanted.length - n, _wanted.length, false);
    return ok;
  }

  /// 「나중에」 — 받던 것을 바로 멈추고, 이 그림 판은 켤 때 다시 묻지 않는다.
  Future<void> later() async {
    cancel();
    final v = _artVersion;
    if (v != null) await (await Prefs.getInstance()).setString(_prefLater, v);
  }

  Future<bool> _fetchManifests(Prefs prefs) async {
    try {
      // 셋을 함께 받는다(차례로 받으면 그만큼 시작이 늦다)
      final audio = _get(audioManifestUrl).then<String?>((v) => v, onError: (Object _) => null);
      final (w, s) = await (_get(wordsManifestUrl), _get(sceneManifestUrl)).wait;
      if (w == null || s == null) return false;
      _wanted.clear();
      final wj = json.decode(w) as Map<String, dynamic>;
      _base = (wj['base'] as String? ?? _base).replaceAll(RegExp(r'/$'), '');
      for (final it in (wj['items'] as List? ?? const [])) {
        final k = (it as Map)['key_512'] as String?;
        if (k != null) _put(k);
      }
      _applyScene(s);
      await prefs.setString(_prefScene, s);
      // 회화 음성(mp4) — 매니페스트가 없거나 실패해도 그림 동기화는 그대로
      try {
        final a = await audio;
        if (a != null && _applyAudio(a)) {
          await prefs.setString(_prefAudio, a);
        } else {
          final old = prefs.getString(_prefAudio);
          if (old != null) _applyAudio(old); // _wanted 를 비웠으니 저장본으로 다시 채운다
        }
      } catch (e) {
        debugPrint('ContentSync: 음성 매니페스트 없음 $e');
      }
      final keys = _wanted.entries.map((e) => '${e.key}@${e.value}').toList()..sort();
      String hash(Iterable<String> l) => sha1.convert(utf8.encode(l.join('\n'))).toString().substring(0, 16);
      _wantedVersion = hash(keys);
      _artVersion = hash(keys.where((k) => !k.startsWith('audio/')));
      return true;
    } catch (e) {
      debugPrint('ContentSync: 매니페스트 실패 $e');
      return false;
    }
  }

  void _applyScene(String body) {
    try {
      final sj = json.decode(body) as Map<String, dynamic>;
      _base = (sj['base'] as String? ?? _base).replaceAll(RegExp(r'/$'), '');
      final idx = <String, Map<int, String>>{};
      for (final it in (sj['items'] as List? ?? const [])) {
        final m = it as Map<String, dynamic>;
        final k = (_large ? m['key_1168'] : m['key_584']) as String? ?? m['key_1168'] as String?;
        final ep = m['episode'] as String?;
        final cut = m['cut'];
        if (k == null || ep == null || cut is! int) continue;
        idx.putIfAbsent(ep, () => {})[cut] = k;
        _put(k);
      }
      sceneIndex = idx;
    } catch (e) {
      debugPrint('ContentSync: 장면 매니페스트 해석 실패 $e');
    }
  }

  bool _applyAudio(String body) {
    try {
      final aj = json.decode(body) as Map<String, dynamic>;
      final mine = _female ? 'f' : 'm';
      final idx = <String, Map<int, Map<String, AudioLine>>>{};
      for (final it in (aj['items'] as List? ?? const [])) {
        final m = it as Map<String, dynamic>;
        final ep = m['episode'] as String?, k = m['key'] as String?, voice = m['voice'] as String?;
        final turn = m['turn'];
        if (ep == null || k == null || voice == null || turn is! int) continue;
        String s(String f) => m[f] is String ? m[f] as String : '';
        idx.putIfAbsent(ep, () => {}).putIfAbsent(turn, () => {})[voice] = AudioLine(k, (m['ms'] as num?)?.toInt() ?? 0, s('text'), s('reading'), s('rd'));
        if (voice == mine) _put(k);
      }
      audioIndex = idx;
      return true;
    } catch (e) {
      debugPrint('ContentSync: 음성 매니페스트 해석 실패 $e');
      return false;
    }
  }

  void _put(String keyWithV) {
    final i = keyWithV.indexOf('?v=');
    final key = i < 0 ? keyWithV : keyWithV.substring(0, i);
    final v = i < 0 ? '0' : keyWithV.substring(i + 3);
    _wanted[key] = v;
  }

  /// 모자란 파일을 내려받는다(여러 번 불러도 한 번만 돈다). 끝나면 버전을 저장.
  Future<void>? _running;
  int _stops = 0; // 멈춘 횟수 — 멈추기를 기다리는 사이에 또 멈췄으면 새로 시작하지 않는다
  Future<void> download() {
    final r = _running;
    if (r != null && _cancel) {
      final n = _stops;
      return r.then((_) => n == _stops ? download() : null); // 멈추는 중이면 다 멈춘 다음 새로 시작
    }
    return _running ??= _download().whenComplete(() => _running = null);
  }

  Future<void> _download() async {
    _cancel = false;
    final todo = _wanted.entries.where((e) => _index[e.key] != e.value).toList();
    var done = _wanted.length - todo.length;
    progress.value = SyncProgress('download', done, _wanted.length, true);
    final q = List.of(todo);
    var since = 0;
    Future<void> worker() async {
      while (q.isNotEmpty && !_cancel) {
        final e = q.removeAt(0);
        if (await _fetchFile(e.key, e.value)) {
          _index[e.key] = e.value;
          since++;
          done++;
        }
        progress.value = SyncProgress('download', done, _wanted.length, true);
        if (since >= 20) {
          since = 0;
          await _saveIndex();
        }
      }
    }
    await Future.wait([for (var i = 0; i < _concurrency; i++) worker()]);
    await _saveIndex();
    final left = _missing.length;
    if (left == 0 && _wantedVersion != null) {
      (await Prefs.getInstance()).setString(_prefVersion, _wantedVersion!);
    }
    progress.value = SyncProgress(left == 0 ? 'done' : 'download', _wanted.length - left, _wanted.length, false);
  }

  /// 받기를 멈춘다 — 받던 연결도 바로 끊는다.
  void cancel() {
    if (_running == null) return;
    _cancel = true;
    _stops++;
    for (final c in _active.toList()) {
      c.close(force: true);
    }
  }

  final Set<HttpClient> _active = {};

  Future<bool> _fetchFile(String key, String v) async {
    try {
      final f = File('${_dir!.path}/$key');
      await f.parent.create(recursive: true);
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
      _active.add(client);
      try {
        final req = await client.getUrl(Uri.parse('$_base/$key${v == '0' ? '' : '?v=$v'}'));
        req.headers.set(HttpHeaders.userAgentHeader, 'talkverse-zh/0.1');
        final res = await req.close().timeout(const Duration(seconds: 40));
        if (res.statusCode != 200) return false;
        final tmp = File('${f.path}.part');
        final sink = tmp.openWrite();
        await res.pipe(sink).timeout(const Duration(seconds: 90));
        await tmp.rename(f.path);
        return true;
      } finally {
        _active.remove(client);
        client.close(force: true);
      }
    } catch (e) {
      debugPrint('ContentSync: 받기 실패 $key $e');
      return false;
    }
  }

  Future<void> _saveIndex() async {
    try {
      await File('${_dir!.path}/index.json').writeAsString(json.encode(_index), flush: true);
    } catch (_) {}
  }

  /// 그림 주소(또는 키) → 기기 파일이 있으면 FileImage, 없으면 NetworkImage.
  ImageProvider provider(String url) {
    final f = localFile(url);
    return f != null ? FileImage(f) : NetworkImage(url);
  }

  File? localFile(String url) {
    if (_dir == null) return null;
    final key = keyOf(url);
    if (_index[key.$1] != key.$2) return null;
    final f = File('${_dir!.path}/${key.$1}');
    return f.existsSync() ? f : null;
  }

  /// 주소 → (키, v). `base` 를 떼고 `?v=` 를 나눈다(시험용으로 공개).
  (String, String) keyOf(String url) {
    var key = url;
    if (key.startsWith(_base)) key = key.substring(_base.length);
    final i = key.indexOf('?v=');
    final v = i < 0 ? '0' : key.substring(i + 3);
    if (i >= 0) key = key.substring(0, i);
    key = key.replaceFirst(RegExp(r'^/'), '');
    return (key, v);
  }

  Future<String?> _get(String url) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client.getUrl(Uri.parse(url));
      req.headers.set(HttpHeaders.userAgentHeader, 'talkverse-zh/0.1');
      final res = await req.close().timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return null;
      return await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 30));
    } finally {
      client.close(force: true);
    }
  }

  /// 아직 받지 않은 그림 수·소리 수·대략 크기(MB) — 묻는 화면·설정 안내용.
  /// 한 개 평균은 2026-12-25 서버 파일을 종류마다 150개씩 재서 정했다(컷 38KB, 태블릿 컷 155KB, 단어 그림 19KB, 소리 22KB).
  ({int pics, int sounds, int mb}) get remaining {
    var cuts = 0, words = 0, sounds = 0;
    for (final k in _missing) {
      if (k.startsWith('scene/')) {
        cuts++;
      } else if (k.startsWith('audio/')) {
        sounds++;
      } else {
        words++;
      }
    }
    final kb = cuts * (_large ? 155 : 38) + words * 19 + sounds * 22;
    return (pics: cuts + words, sounds: sounds, mb: (kb / 1024).ceil());
  }

  /// 시험용 — 목록·폴더·서버 주소를 바로 넣는다.
  @visibleForTesting
  void setForTest({required Directory dir, required String base, required Map<String, String> wanted, String version = 'test'}) {
    _dir = dir;
    _base = base;
    _initing = null;
    _index.clear();
    _wanted
      ..clear()
      ..addAll(wanted);
    _wantedVersion = _artVersion = version;
    progress.value = SyncProgress('download', 0, wanted.length, false);
  }
}

/// 그림 주소 → 기기 파일 우선 ImageProvider(모든 Image.network 자리에서 쓴다).
ImageProvider artProvider(String url) => ContentSync.instance.provider(url);
