import 'package:flutter/services.dart';

void playToneImpl(double freq, double durationSec, String type, double gainVal) {
  SystemSound.play(SystemSoundType.click);
}
