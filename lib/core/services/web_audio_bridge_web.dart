/// index.html'deki WebAudio fonksiyonlarına köprü (yalnızca web).
/// SFX buffer'ları ve iOS müzik ses seviyesi (GainNode) buradan sürülür.
library;

import 'dart:js_interop';

@JS('sfxLoad')
external void _sfxLoad(JSString name, JSString url);

@JS('sfxPlay')
external void _sfxPlay(JSString name, JSNumber rate);

@JS('sfxSetVolume')
external void _sfxSetVolume(JSNumber v);

@JS('sfxPlayEx')
external void _sfxPlayEx(
    JSString name, JSNumber rate, JSNumber gain, JSNumber pan);

@JS('ambSet')
external void _ambSet(JSString name, JSNumber gain, JSNumber seconds);

@JS('ambStopAll')
external void _ambStopAll(JSNumber seconds);

@JS('ambDuck')
external void _ambDuck(JSNumber amount, JSNumber seconds);

@JS('musicSetVolume')
external void _musicSetVolume(JSNumber v);

void sfxLoad(String name, String url) {
  try {
    _sfxLoad(name.toJS, url.toJS);
  } catch (_) {}
}

void sfxPlay(String name, [double rate = 1]) {
  try {
    _sfxPlay(name.toJS, rate.toJS);
  } catch (_) {}
}

void sfxSetVolume(double v) {
  try {
    _sfxSetVolume(v.toJS);
  } catch (_) {}
}

void musicSetVolume(double v) {
  try {
    _musicSetVolume(v.toJS);
  } catch (_) {}
}

void sfxPlayEx(String name, double rate, double gain, double pan) {
  try {
    _sfxPlayEx(name.toJS, rate.toJS, gain.toJS, pan.toJS);
  } catch (_) {}
}

void ambSet(String name, double gain, double seconds) {
  try {
    _ambSet(name.toJS, gain.toJS, seconds.toJS);
  } catch (_) {}
}

void ambStopAll(double seconds) {
  try {
    _ambStopAll(seconds.toJS);
  } catch (_) {}
}

void ambDuck(double amount, double seconds) {
  try {
    _ambDuck(amount.toJS, seconds.toJS);
  } catch (_) {}
}
