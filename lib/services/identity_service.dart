import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';

class IdentityService {
  static const String boxName = 'identity_box';
  static const String keyDeviceId = 'device_id';
  static const String keyUserAlias = 'user_alias';
  static const String keyAutoExpiryHours = 'auto_expiry_hours';
  static const String keyThemeMode = 'theme_mode';
  static const String keyPassphrasesPrefix = 'passphrase_';

  final Box _box;

  IdentityService(this._box);

  static Future<IdentityService> init() async {
    final box = await Hive.openBox(boxName);
    return IdentityService(box);
  }

  String getOrCreateDeviceId() {
    String? deviceId = _box.get(keyDeviceId) as String?;
    if (deviceId == null || deviceId.isEmpty) {
      deviceId = const Uuid().v4();
      _box.put(keyDeviceId, deviceId);
    }
    return deviceId;
  }

  String getUserAlias() {
    final alias = _box.get(keyUserAlias) as String?;
    if (alias == null || alias.trim().isEmpty) {
      final id = getOrCreateDeviceId();
      final shortId = id.length >= 6 ? id.substring(0, 6).toUpperCase() : id;
      return 'Node-$shortId';
    }
    return alias;
  }

  Future<void> setUserAlias(String alias) async {
    await _box.put(keyUserAlias, alias.trim());
  }

  int getAutoExpiryHours() {
    return (_box.get(keyAutoExpiryHours) as int?) ?? 0;
  }

  Future<void> setAutoExpiryHours(int hours) async {
    await _box.put(keyAutoExpiryHours, hours);
  }

  String getThemeMode() {
    return (_box.get(keyThemeMode) as String?) ?? 'slate';
  }

  Future<void> setThemeMode(String mode) async {
    await _box.put(keyThemeMode, mode);
  }

  String? getChannelPassphrase(String channel) {
    return _box.get('$keyPassphrasesPrefix${channel.toLowerCase()}') as String?;
  }

  Future<void> setChannelPassphrase(String channel, String passphrase) async {
    await _box.put('$keyPassphrasesPrefix${channel.toLowerCase()}', passphrase.trim());
  }

  ValueListenable<Box> get listenable => _box.listenable();
}
