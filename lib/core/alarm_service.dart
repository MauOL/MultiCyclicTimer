import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

/// Sonido de alarma: 3 pulsos con una pequeña pausa entre ellos.
/// Si el asset no existe o falla el audio, cae a un "beep" del sistema
/// + vibración, para que el usuario nunca se quede sin aviso.
class AlarmService {
  AlarmService._();

  static final AlarmService instance = AlarmService._();

  final AudioPlayer _player = AudioPlayer();
  bool _playing = false;
  bool _cancelled = false;

  Future<void> _configureAudioContext() async {
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContext(
          android: AudioContextAndroid(
            isSpeakerphoneOn: true,
            stayAwake: true,
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.alarm,
            audioFocus: AndroidAudioFocus.gain,
          ),
        ),
      );
    } catch (_) {
      // Si el plugin no está disponible, seguimos intentando reproducir.
    }
  }

  Future<void> playAlarm({int pulses = 10}) async {
    if (_playing) return;
    _playing = true;
    _cancelled = false;
    await _configureAudioContext();
    try {
      for (int i = 0; i < pulses; i++) {
        if (_cancelled) break;
        await _pulse();
        if (_cancelled) break;
        await Future<void>.delayed(const Duration(milliseconds: 350));
      }
    } finally {
      await _stopPlayback();
      _playing = false;
    }
  }

  Future<void> _pulse() async {
    HapticFeedback.heavyImpact();
    try {
      await _player.stop();
      await _player.play(AssetSource('audio/positivenotification.mp3'), volume: 1);
      await Future<void>.delayed(const Duration(milliseconds: 800));
      await _player.stop();
    } catch (_) {
      // Fallback sin asset
      SystemSound.play(SystemSoundType.alert);
      await Future<void>.delayed(const Duration(milliseconds: 700));
    }
  }

  Future<void> stop() async {
    _cancelled = true;
    await _stopPlayback();
  }

  Future<void> _stopPlayback() async {
    try {
      await _player.stop();
    } catch (_) {
      // Ignorado: el reproductor puede no estar inicializado.
    }
  }

  Future<void> dispose() async {
    await stop();
    await _player.dispose();
  }
}