import 'dart:js_interop';
import 'dart:js_interop_unsafe';

@JS('AudioContext')
external JSFunction get _audioContextCtor;

JSObject? _ctx;

JSObject? _getContext() {
  if (_ctx != null) return _ctx;
  try {
    _ctx = _audioContextCtor.callAsConstructor<JSObject>();
    return _ctx;
  } catch (_) {
    return null;
  }
}

void playToneImpl(double freq, double durationSec, String type, double gainVal) {
  final ctx = _getContext();
  if (ctx == null) return;

  try {
    final osc = ctx.callMethod<JSObject>('createOscillator'.toJS);
    final gain = ctx.callMethod<JSObject>('createGain'.toJS);
    final now = (ctx.getProperty<JSNumber>('currentTime'.toJS)).toDartDouble;

    osc.setProperty('type'.toJS, type.toJS);
    final freqParam = osc.getProperty<JSObject>('frequency'.toJS);
    freqParam.callMethod('setValueAtTime'.toJS, freq.toJS, now.toJS);
    freqParam.callMethod(
      'exponentialRampToValueAtTime'.toJS,
      (freq * 1.35).toJS,
      (now + durationSec).toJS,
    );

    final gainParam = gain.getProperty<JSObject>('gain'.toJS);
    gainParam.callMethod('setValueAtTime'.toJS, gainVal.toJS, now.toJS);
    gainParam.callMethod(
      'exponentialRampToValueAtTime'.toJS,
      0.001.toJS,
      (now + durationSec).toJS,
    );

    osc.callMethod('connect'.toJS, gain);
    gain.callMethod('connect'.toJS, ctx.getProperty<JSObject>('destination'.toJS));

    osc.callMethod('start'.toJS, now.toJS);
    osc.callMethod('stop'.toJS, (now + durationSec).toJS);
  } catch (_) {}
}
