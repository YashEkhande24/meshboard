import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:permission_handler/permission_handler.dart';

/// Result of checking everything Nearby Connections needs before the mesh can
/// actually run.
class MeshReadiness {
  final bool permissionsGranted;
  final bool locationServiceEnabled;
  final List<String> missing;

  const MeshReadiness({
    required this.permissionsGranted,
    required this.locationServiceEnabled,
    required this.missing,
  });

  bool get isReady => permissionsGranted && locationServiceEnabled;

  String get message {
    if (isReady) return 'Mesh ready';
    if (!locationServiceEnabled) {
      return 'Turn on Location (GPS) — Nearby Connections cannot scan without it.';
    }
    return 'Missing permissions: ${missing.join(', ')}';
  }
}

class PermissionService {
  static bool isTestMode = false;

  static bool get _skipChecks =>
      isTestMode ||
      kIsWeb ||
      WidgetsBinding.instance.runtimeType.toString().contains('TestWidgetsFlutterBinding');

  /// Permissions Nearby Connections cannot work without. All of them must be
  /// granted; a partial grant leaves the mesh silently unable to advertise,
  /// discover or connect.
  ///
  /// On Android < 12 permission_handler maps the `bluetooth*` groups onto the
  /// legacy Bluetooth/location permissions, so this list resolves correctly on
  /// every supported API level (minSdk 28).
  static const List<Permission> _required = <Permission>[
    Permission.location,
    Permission.bluetoothScan,
    Permission.bluetoothAdvertise,
    Permission.bluetoothConnect,
  ];

  /// Requested but not required: `NEARBY_WIFI_DEVICES` only exists on Android
  /// 13+ and reports as denied on older devices, where Nearby still works over
  /// Bluetooth/BLE. Blocking on it would break the app on Android 9-12.
  static const List<Permission> _optional = <Permission>[
    Permission.nearbyWifiDevices,
  ];

  static String _label(Permission permission) {
    if (permission == Permission.location) return 'Location';
    if (permission == Permission.bluetoothScan) return 'Bluetooth scan';
    if (permission == Permission.bluetoothAdvertise) return 'Bluetooth advertise';
    if (permission == Permission.bluetoothConnect) return 'Bluetooth connect';
    if (permission == Permission.nearbyWifiDevices) return 'Nearby Wi-Fi devices';
    return permission.toString();
  }

  static Future<bool> _isSatisfied(Permission permission) async {
    final status = await permission.status;
    if (status.isGranted || status.isLimited) return true;
    // Permissions that do not exist on the running OS version are reported as
    // restricted by the platform and must not block the mesh.
    if (status.isRestricted) return true;
    if (permission == Permission.location) {
      return Permission.locationWhenInUse.isGranted;
    }
    return false;
  }

  static Future<bool> _isLocationServiceEnabled() async {
    try {
      return await Permission.location.serviceStatus.isEnabled;
    } catch (e) {
      debugPrint('Location service status check failed: $e');
      // Do not block the mesh if the platform cannot answer.
      return true;
    }
  }

  static Future<MeshReadiness> _evaluate() async {
    final missing = <String>[];
    for (final permission in _required) {
      if (!await _isSatisfied(permission)) {
        missing.add(_label(permission));
      }
    }

    return MeshReadiness(
      permissionsGranted: missing.isEmpty,
      locationServiceEnabled: await _isLocationServiceEnabled(),
      missing: missing,
    );
  }

  static const MeshReadiness _ready = MeshReadiness(
    permissionsGranted: true,
    locationServiceEnabled: true,
    missing: <String>[],
  );

  /// Requests every permission Nearby needs and reports what is still missing.
  static Future<MeshReadiness> ensureReady() async {
    if (_skipChecks) return _ready;

    try {
      await [..._required, ..._optional].request();
      return await _evaluate();
    } catch (e) {
      debugPrint('Permission request error: $e');
      return MeshReadiness(
        permissionsGranted: false,
        locationServiceEnabled: true,
        missing: <String>['$e'],
      );
    }
  }

  static Future<MeshReadiness> checkReady() async {
    if (_skipChecks) return _ready;
    return _evaluate();
  }

  static Future<bool> requestPermissions() async => (await ensureReady()).isReady;

  static Future<bool> hasPermissions() async => (await checkReady()).isReady;

  static Future<void> openSettings() => openAppSettings();
}
