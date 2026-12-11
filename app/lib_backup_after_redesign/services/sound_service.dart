import 'sound_service_stub.dart'
    if (dart.library.js_interop) 'sound_service_web.dart';

/// Synthesizes futuristic game/UI sound effects using Web Audio API on Chrome
/// and SystemSound on mobile/desktop—no external audio files required.
class SoundService {
  SoundService._();

  static bool enabled = true;

  /// Crisp sci-fi blip when tapping a house hotspot (Solar, Lights, HVAC, etc.)
  static void playHotspotTap() {
    if (!enabled) return;
    playToneImpl(520, 0.09, 'sine', 0.14);
  }

  /// Soft futuristic click when switching navigation tabs
  static void playTabSwitch() {
    if (!enabled) return;
    playToneImpl(380, 0.06, 'triangle', 0.10);
  }

  /// Energetic power-up chime for the center action button
  static void playPowerAction() {
    if (!enabled) return;
    playToneImpl(640, 0.14, 'sine', 0.16);
  }

  /// Warning tone for alerts
  static void playAlert() {
    if (!enabled) return;
    playToneImpl(260, 0.18, 'sawtooth', 0.10);
  }
}
