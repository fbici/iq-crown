import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';

/// Service singleton pour la gestion des effets sonores et de la musique.
///
/// Politique musicale :
/// - Piste MENU (`background_music.wav`) : écrans hors jeu (home,
///   classement, profil, réglages, boutiques...).
/// - Piste JEU (`gameplay_music.wav`) : écrans de partie (quiz,
///   millionnaire, défi du jour, continental).
/// - L'app passe en arrière-plan → la musique est mise en pause et
///   reprend au retour (observer global, quel que soit l'écran).
/// - Les appels sont idempotents : pas de redémarrage de la piste
///   si la bonne est déjà en train de jouer.
class SoundService with WidgetsBindingObserver {
  static final SoundService _instance = SoundService._internal();
  factory SoundService() => _instance;
  SoundService._internal();

  static const String _menuTrack = 'sounds/background_music.wav';
  static const String _gameTrack = 'sounds/gameplay_music.wav';

  bool _soundEnabled = true;
  bool _musicEnabled = true;
  bool _initialized = false;
  bool _musicPlaying = false;
  bool _observerRegistered = false;
  String? _currentTrack;
  final double _volume = 1.0;
  final double _musicVolume = 0.5;

  AudioPlayer? _musicPlayer;

  /// Player SFX général (effets courts) — mode lowLatency (SoundPool),
  /// bien plus fiable que mediaPlayer pour des sons de quelques ms.
  AudioPlayer? _sfxPlayer;

  /// Player dédié au tic-tac du décompte (réutilisé à chaque seconde).
  AudioPlayer? _tickPlayer;

  bool get soundEnabled => _soundEnabled;
  bool get musicEnabled => _musicEnabled;
  bool get isInitialized => _initialized;
  String? get currentTrack => _currentTrack;

  static final AudioContext _musicContext = AudioContext(
    android: AudioContextAndroid(
      usageType: AndroidUsageType.media,
      contentType: AndroidContentType.music,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.playback,
      options: {AVAudioSessionOptions.mixWithOthers},
    ),
  );

  static final AudioContext _sfxContext = AudioContext(
    android: AudioContextAndroid(
      usageType: AndroidUsageType.game,
      contentType: AndroidContentType.sonification,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.playback,
      options: {AVAudioSessionOptions.mixWithOthers},
    ),
  );

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      _musicPlayer = AudioPlayer();
      await _musicPlayer!.setReleaseMode(ReleaseMode.loop);
      await _musicPlayer!.setVolume(_musicVolume);
      await _musicPlayer!.setAudioContext(_musicContext);

      // SFX en lowLatency : obligatoire pour des sons très courts
      // (tic-tac de 70 ms) — sinon mediaPlayer rate le début du son.
      _sfxPlayer = AudioPlayer();
      await _sfxPlayer!.setPlayerMode(PlayerMode.lowLatency);
      await _sfxPlayer!.setAudioContext(_sfxContext);
      await _sfxPlayer!.setVolume(_volume);

      _tickPlayer = AudioPlayer();
      await _tickPlayer!.setPlayerMode(PlayerMode.lowLatency);
      await _tickPlayer!.setAudioContext(_sfxContext);
      await _tickPlayer!.setVolume(_volume);

      _initialized = true;
      if (!_observerRegistered) {
        WidgetsBinding.instance.addObserver(this);
        _observerRegistered = true;
      }
      debugPrint('✔ SoundService initialisé');
    } catch (e) {
      debugPrint('❌ SoundService init error: $e');
    }
  }

  void toggleSound(bool enabled) {
    _soundEnabled = enabled;
  }

  void toggleMusic(bool enabled) {
    _musicEnabled = enabled;
    if (!enabled) {
      stopBackgroundMusic();
    } else {
      startBackgroundMusic();
    }
  }

  void playClick() => _play('sounds/click.wav');
  void playCorrect() => _play('sounds/correct.wav');
  void playWrong() => _play('sounds/wrong.wav');
  void playVictory() => _play('sounds/victory.wav');
  void playDefeat() => _play('sounds/defeat.wav');
  void playTimerWarning() => _play('sounds/timer_warning.wav');
  void playCountdown() => _play('sounds/countdown.wav');

  /// Tic-tac du décompte (alternance tic/toc pour un rythme d'horloge).
  /// Joué sur un player dédié lowLatency — coupé puis relancé à chaque
  /// seconde pour garantir l'audibilité même avec la musique en pause.
  void playTick() => _playTickSound('sounds/tick.wav');
  void playTock() => _playTickSound('sounds/tock.wav');

  void _playTickSound(String path) {
    if (!_soundEnabled || !_initialized || _tickPlayer == null) return;
    try {
      final p = _tickPlayer!;
      // stop() puis play() : relance nette du son court à chaque tic.
      p.stop().then((_) async {
        if (!_soundEnabled) return;
        await p.play(AssetSource(path));
      }).catchError((e) {
        debugPrint('Tick sound error: $e');
      });
    } catch (e) {
      debugPrint('Sound error: $e');
    }
  }

  void _play(String path) {
    if (!_soundEnabled || !_initialized) return;
    try {
      final sfx = _sfxPlayer;
      if (sfx == null) {
        // Filet de sécurité : player temporaire si l'init n'est pas prête.
        final tmp = AudioPlayer();
        tmp.setPlayerMode(PlayerMode.lowLatency).then((_) {
          return tmp.setAudioContext(_sfxContext);
        }).then((_) {
          tmp.setVolume(_volume);
          return tmp.play(AssetSource(path));
        }).whenComplete(() => tmp.dispose());
        return;
      }
      sfx.stop().then((_) async {
        if (!_soundEnabled) return;
        await sfx.play(AssetSource(path));
      }).catchError((e) {
        debugPrint('SFX error: $e');
      });
    } catch (e) {
      debugPrint('Sound error: $e');
    }
  }

  // ── Musique de fond ─────────────────────────────────────────────

  /// Piste menu (alias rétrocompatible de [playMenuMusic]).
  void startBackgroundMusic() => playMenuMusic();

  /// Joue la musique des écrans hors jeu. Idempotent.
  void playMenuMusic() => _playTrack(_menuTrack);

  /// Joue la musique des écrans de partie. Idempotent.
  void playGameplayMusic() => _playTrack(_gameTrack);

  void _playTrack(String track) {
    if (!_musicEnabled || !_initialized || _musicPlayer == null) return;
    try {
      if (_currentTrack == track && _musicPlaying) {
        // Déjà la bonne piste : reprendre si en pause, sinon ne rien faire.
        if (_musicPlayer!.state != PlayerState.playing) {
          _musicPlayer!.resume();
        }
        return;
      }
      _musicPlayer!.setReleaseMode(ReleaseMode.loop);
      _musicPlayer!.setVolume(_musicVolume);
      _musicPlayer!.play(AssetSource(track));
      _currentTrack = track;
      _musicPlaying = true;
    } catch (e) {
      debugPrint('Music error: $e');
    }
  }

  void stopBackgroundMusic() {
    try {
      _musicPlayer?.stop();
      _musicPlaying = false;
      _currentTrack = null;
    } catch (_) {}
  }

  void pauseBackgroundMusic() {
    try {
      _musicPlayer?.pause();
    } catch (_) {}
  }

  void resumeBackgroundMusic() {
    if (!_musicEnabled || !_musicPlaying) return;
    try {
      if (_musicPlayer?.state != PlayerState.playing) {
        _musicPlayer?.resume();
      }
    } catch (_) {}
  }

  // ── Cycle de vie de l'app (global, quel que soit l'écran) ───────

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      pauseBackgroundMusic();
    } else if (state == AppLifecycleState.resumed) {
      resumeBackgroundMusic();
    }
  }

  void dispose() {
    if (_observerRegistered) {
      WidgetsBinding.instance.removeObserver(this);
      _observerRegistered = false;
    }
    _musicPlayer?.dispose();
    _sfxPlayer?.dispose();
    _tickPlayer?.dispose();
  }
}
