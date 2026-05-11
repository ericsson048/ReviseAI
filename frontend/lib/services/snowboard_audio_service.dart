// ─────────────────────────────────────────────
//  SNOWBOARD AUDIO SERVICE
//  Manages all audio playback for the Snowboard Quiz Adventure game.
//  Uses the `audioplayers` package (v6.x).
//
//  Requirements: 8.1, 8.2, 8.3, 8.4, 8.5, 8.6, 8.7
// ─────────────────────────────────────────────

import 'package:audioplayers/audioplayers.dart';

class SnowboardAudioService {
  // ── Dedicated players ──────────────────────────────────────────────────────

  /// Looping background music (req 8.1).
  final AudioPlayer _backgroundPlayer = AudioPlayer();

  /// Looping ambient snowboard-on-snow sound (req 8.2).
  final AudioPlayer _ambientPlayer = AudioPlayer();

  /// Looping wind sound with variable pitch (req 8.3).
  final AudioPlayer _windPlayer = AudioPlayer();

  /// One-shot effects player (correct, wrong, streak, collect).
  final AudioPlayer _effectPlayer = AudioPlayer();

  // ── State ──────────────────────────────────────────────────────────────────

  bool _isMuted = false;
  bool _backgroundPlaying = false;
  bool _ambientPlaying = false;
  bool _windPlaying = false;

  // ── Constructor ────────────────────────────────────────────────────────────

  SnowboardAudioService() {
    // Configure loop modes for persistent sounds.
    _backgroundPlayer.setReleaseMode(ReleaseMode.loop);
    _ambientPlayer.setReleaseMode(ReleaseMode.loop);
    _windPlayer.setReleaseMode(ReleaseMode.loop);
    _effectPlayer.setReleaseMode(ReleaseMode.release);
  }

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Plays looping background music (req 8.1).
  /// Safe to call multiple times — will not restart if already playing.
  Future<void> playBackground() async {
    if (_backgroundPlaying) return;
    try {
      await _backgroundPlayer.setVolume(_isMuted ? 0.0 : 0.6);
      await _backgroundPlayer.play(AssetSource('audio/snowboard/background.mp3'));
      _backgroundPlaying = true;
    } catch (_) {
      // Gracefully handle missing or invalid audio files.
    }
  }

  /// Stops the background music (req 8.1).
  Future<void> stopBackground() async {
    if (!_backgroundPlaying) return;
    try {
      await _backgroundPlayer.stop();
      _backgroundPlaying = false;
    } catch (_) {}
  }

  /// Plays looping ambient snowboard-on-snow sound (req 8.2).
  /// Safe to call multiple times — will not restart if already playing.
  Future<void> playAmbient() async {
    if (_ambientPlaying) return;
    try {
      await _ambientPlayer.setVolume(_isMuted ? 0.0 : 0.4);
      await _ambientPlayer.play(AssetSource('audio/snowboard/ambient.mp3'));
      _ambientPlaying = true;
    } catch (_) {}
  }

  /// Stops the ambient sound.
  Future<void> stopAmbient() async {
    if (!_ambientPlaying) return;
    try {
      await _ambientPlayer.stop();
      _ambientPlaying = false;
    } catch (_) {}
  }

  /// Plays wind sound with pitch proportional to [speedFactor] (req 8.3).
  ///
  /// [speedFactor] is in the range 0.0–2.0, where 1.0 = medium threshold.
  /// Pitch is mapped to playback rate: 0.8 at minimum, up to 2.0 at maximum.
  Future<void> playWind(double speedFactor) async {
    final clampedFactor = speedFactor.clamp(0.0, 2.0);
    // Map speedFactor 0.0–2.0 → playback rate 0.8–2.0
    final playbackRate = 0.8 + clampedFactor * 0.6;

    try {
      if (!_windPlaying) {
        await _windPlayer.setVolume(_isMuted ? 0.0 : 0.35);
        await _windPlayer.play(AssetSource('audio/snowboard/wind.mp3'));
        _windPlaying = true;
      }
      await _windPlayer.setPlaybackRate(playbackRate);
    } catch (_) {}
  }

  /// Stops the wind sound.
  Future<void> stopWind() async {
    if (!_windPlaying) return;
    try {
      await _windPlayer.stop();
      _windPlaying = false;
    } catch (_) {}
  }

  /// Plays the correct-answer reward sound once (req 8.4).
  Future<void> playCorrect() async {
    try {
      await _effectPlayer.setVolume(_isMuted ? 0.0 : 1.0);
      await _effectPlayer.play(AssetSource('audio/snowboard/correct.mp3'));
    } catch (_) {}
  }

  /// Plays the wrong-answer / fall sound once (req 8.5).
  Future<void> playWrong() async {
    try {
      await _effectPlayer.setVolume(_isMuted ? 0.0 : 1.0);
      await _effectPlayer.play(AssetSource('audio/snowboard/wrong.mp3'));
    } catch (_) {}
  }

  /// Plays the streak activation sound once (req 8.6).
  Future<void> playStreak() async {
    try {
      await _effectPlayer.setVolume(_isMuted ? 0.0 : 1.0);
      await _effectPlayer.play(AssetSource('audio/snowboard/streak.mp3'));
    } catch (_) {}
  }

  /// Plays the bonus-collect sound once.
  Future<void> playCollect() async {
    try {
      await _effectPlayer.setVolume(_isMuted ? 0.0 : 1.0);
      await _effectPlayer.play(AssetSource('audio/snowboard/collect.mp3'));
    } catch (_) {}
  }

  /// Mutes or unmutes all audio without stopping playback (req 8.7).
  void setMuted(bool muted) {
    _isMuted = muted;
    final volume = muted ? 0.0 : 1.0;
    try {
      _backgroundPlayer.setVolume(muted ? 0.0 : 0.6);
      _ambientPlayer.setVolume(muted ? 0.0 : 0.4);
      _windPlayer.setVolume(muted ? 0.0 : 0.35);
      _effectPlayer.setVolume(volume);
    } catch (_) {}
  }

  /// Releases all [AudioPlayer] resources.
  void dispose() {
    try {
      _backgroundPlayer.dispose();
      _ambientPlayer.dispose();
      _windPlayer.dispose();
      _effectPlayer.dispose();
    } catch (_) {}
  }
}
