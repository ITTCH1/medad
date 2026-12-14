import 'package:web/web.dart' as web;

String? readAppSetting(String key) {
  try {
    return web.window.localStorage.getItem(key);
  } catch (_) {
    return null;
  }
}

void writeAppSetting(String key, String value) {
  try {
    web.window.localStorage.setItem(key, value);
  } catch (_) {
    // Keep the app usable if browser storage is unavailable.
  }
}
