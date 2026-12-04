import 'dart:async';
import 'package:just_audio/just_audio.dart';

/// Audio failures never block a match. Commands are serialized per player,
/// but playback futures are not awaited (looped music would never complete).
class ArcadeAudio {
  ArcadeAudio({this.available = true});
  final bool available;
  final Map<String, AudioPlayer> _effects = {};
  final Map<String, int> _effectGeneration = {};
  AudioPlayer? _music;
  bool sound = true, music = true, foreground = true;
  bool _disposed = false;
  Future<void>? _loading;
  Future<void> _musicCommands=Future.value();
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
    AudioPlayer? p;
    try {
      p=AudioPlayer();
      await p.setAsset('assets/audio/$name.wav');
      if (_disposed) { await _safe(p.dispose); return; }
      _effects[name] = p;
    } catch (_) { if(p!=null)await _safe(p.dispose); }
  }
  Future<void> _loadMusic() async {
    AudioPlayer? p;
    try {
      p=AudioPlayer();
      await p.setAsset('assets/music/lofi.mp3');
      await p.setLoopMode(LoopMode.one);
      await p.setVolume(.20);
      if (_disposed) { await _safe(p.dispose); return; }
      _music = p;
    } catch (_) { if(p!=null)await _safe(p.dispose); }
  }
  void setMusic(bool enabled) { music=enabled; _syncMusic(); }
  void setSound(bool enabled) {
    sound=enabled;
    if(!enabled)_stopEffects();
  }
  void setForeground(bool active) {
    foreground=active;
    if(!active)_stopEffects();
    _syncMusic();
  }
  void _stopEffects(){
    for(final entry in _effects.entries){
      _effectGeneration[entry.key]=(_effectGeneration[entry.key]??0)+1;
      unawaited(_safe(entry.value.pause));
    }
  }
  void _syncMusic() {
    _musicCommands=_musicCommands.then((_)async{
      final p = _music;
      if (_disposed || p == null) return;
      await _safe(() async {
        if (music && foreground) {
          if (!p.playing) unawaited(_safe(p.play));
        } else { await p.pause(); }
      });
    });
  }
  void play(String name) {
    final p = _effects[name];
    if (_disposed || !sound || !foreground || p == null) return;
    final generation=(_effectGeneration[name]??0)+1;
    _effectGeneration[name]=generation;
    unawaited(_safe(() async {
      await p.seek(Duration.zero);
      if (!_disposed && sound && foreground && _effectGeneration[name]==generation) {
        unawaited(_safe(p.play));
      }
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
