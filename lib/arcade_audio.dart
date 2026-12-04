import 'dart:async';
import 'package:just_audio/just_audio.dart';

/// Audio failures never block a match. Music intent is applied after loading.
class ArcadeAudio {
  ArcadeAudio({this.available = true});
  final bool available;
  final Map<String, AudioPlayer> _effects = {};
  AudioPlayer? _music;
  bool sound = true, music = true, foreground = true;
  bool _disposed = false;
  Future<void>? _loading;
  Future<void> init() => _loading ??= _init();
  Future<void> _init() async {
    if (!available || _disposed) return;
    await Future.wait([
      for (final name in ['place','tap','deck_redraw','win']) _loadEffect(name),
      _loadMusic(),
    ]);
    _syncMusic();
  }
  Future<void> _loadEffect(String name) async {
    final p = AudioPlayer();
    try {
      await p.setAsset('assets/audio/$name.wav');
      if (_disposed) { await p.dispose(); return; }
      _effects[name] = p;
    } catch (_) { await p.dispose(); }
  }
  Future<void> _loadMusic() async {
    final p = AudioPlayer();
    try {
      await p.setAsset('assets/music/lofi.mp3');
      await p.setLoopMode(LoopMode.one);
      await p.setVolume(.20);
      if (_disposed) { await p.dispose(); return; }
      _music = p;
    } catch (_) { await p.dispose(); }
  }
  void setMusic(bool enabled) { music=enabled; _syncMusic(); }
  void setForeground(bool active) { foreground=active; _syncMusic(); }
  void _syncMusic() {
    final p = _music;
    if (_disposed || p == null) return;
    unawaited(_safe(() async {
      if (music && foreground) {
        if (!p.playing) await p.play();
      } else { await p.pause(); }
    }));
  }
  void play(String name) {
    final p = _effects[name];
    if (_disposed || !sound || !foreground || p == null) return;
    unawaited(_safe(() async {
      await p.seek(Duration.zero);
      if (!_disposed && sound && foreground) await p.play();
    }));
  }
  Future<void> _safe(Future<void> Function() task) async {
    try { await task(); } catch (_) { /* Optional audio. */ }
  }
  void dispose() {
    _disposed=true;
    for (final p in _effects.values) { unawaited(_safe(p.dispose)); }
    if (_music != null) unawaited(_safe(_music!.dispose));
    _effects.clear();
  }
}
