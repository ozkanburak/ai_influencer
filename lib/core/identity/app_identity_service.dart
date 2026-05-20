import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

class AppIdentityService {
  AppIdentityService(this._prefs);

  static const appUserIdKey = 'app_user_id_v1';

  final SharedPreferences _prefs;

  Future<String> getOrCreateAppUserId() async {
    final existing = _prefs.getString(appUserIdKey)?.trim();
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }

    final appUserId = 'instagen_${_uuidV4()}';
    await _prefs.setString(appUserIdKey, appUserId);
    return appUserId;
  }

  static String _uuidV4() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    String hex(int value) => value.toRadixString(16).padLeft(2, '0');
    final parts = [
      bytes.sublist(0, 4),
      bytes.sublist(4, 6),
      bytes.sublist(6, 8),
      bytes.sublist(8, 10),
      bytes.sublist(10, 16),
    ];

    return parts.map((part) => part.map(hex).join()).join('-');
  }
}
