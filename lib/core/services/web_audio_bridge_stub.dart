/// Web dışı platformlar için no-op köprü (koşullu import'un yedeği).
/// Gerçek uygulama `web_audio_bridge_web.dart` içindedir.
library;

void sfxLoad(String name, String url) {}
void sfxPlay(String name, [double rate = 1]) {}
void sfxSetVolume(double v) {}
void musicSetVolume(double v) {}
void sfxPlayEx(String name, double rate, double gain, double pan) {}
void ambSet(String name, double gain, double seconds) {}
void ambStopAll(double seconds) {}
void ambDuck(double amount, double seconds) {}
