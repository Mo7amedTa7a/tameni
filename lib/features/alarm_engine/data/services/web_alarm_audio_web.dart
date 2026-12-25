import 'dart:js_interop';

@JS('tameniAudio.playAlarm')
external void _jsPlayAlarm(JSBoolean urgent, JSNumber maxDurationMs);

@JS('tameniAudio.stopAlarm')
external void _jsStopAlarm();

@JS('tameniAudio.playConfirmation')
external void _jsPlayConfirmation();

/// Browser Web Audio API alarm playback bridge (WASM & JS compatible).
void webPlayAlarm({required bool urgent, int maxDurationMs = 0}) {
  try {
    _jsPlayAlarm(urgent.toJS, maxDurationMs.toJS);
  } catch (_) {}
}

void webStopAlarm() {
  try {
    _jsStopAlarm();
  } catch (_) {}
}

void webPlayConfirmation() {
  try {
    _jsPlayConfirmation();
  } catch (_) {}
}
