import 'package:flutter_faltool/src/src.dart';

class DeviceIdGenerator {
  static const String _deviceIdKey = 'device_id_key';

  /// Generates or retrieves a persistent device ID
  static Future<String> getDeviceId() async {
    // Try to get cached device ID first
    final prefs = await SharedPreferences.getInstance();
    var deviceId = prefs.getString(_deviceIdKey);

    if (deviceId != null) {
      return deviceId;
    }

    // Generate new device ID if none exists
    deviceId = await generateDeviceId();
    await prefs.setString(_deviceIdKey, deviceId);
    return deviceId;
  }

  /// Hashes the stable hardware inputs of this platform into a device id.
  @visibleForTesting
  static Future<String> generateDeviceId() async {
    final deviceData = StringBuffer();
    final deviceInfo = DeviceInfoPlugin();

    try {
      // Web first: in a browser defaultTargetPlatform reports the browser's
      // OS, so an OS branch would match and call FlutterUdid, which has no
      // web implementation.
      if (PlatformChecker.isWeb) {
        final webInfo = await deviceInfo.webBrowserInfo;
        deviceData.writeAll([
          webInfo.userAgent ?? '', // User agent
          webInfo.browserName.name, // Browser name
          webInfo.platform ?? '', // Platform
          webInfo.language ?? '', // Language
          webInfo.vendor ?? '', // Vendor
          webInfo.hardwareConcurrency?.toString() ?? '', // CPU cores
          webInfo.deviceMemory?.toString() ?? '', // Device memory
        ]);
      } else if (PlatformChecker.isAndroid) {
        final udid = await FlutterUdid.udid;
        final androidInfo = await deviceInfo.androidInfo;
        deviceData.writeAll([
          udid,
          androidInfo.brand, // Device brand
          androidInfo.model, // Device model
          androidInfo.device, // Device name
          androidInfo.product, // Product name
          androidInfo.hardware, // Hardware name
        ]);
      } else if (PlatformChecker.isIos) {
        final udid = await FlutterUdid.udid;
        final iosInfo = await deviceInfo.iosInfo;
        deviceData.writeAll([
          udid,
          iosInfo.identifierForVendor ?? '', // Vendor ID
          iosInfo.model, // Device model
          iosInfo.localizedModel, // Localized model
          iosInfo.utsname.machine, // Machine type
        ]);
      } else if (PlatformChecker.isMacOs) {
        final udid = await FlutterUdid.udid;
        final macOsInfo = await deviceInfo.macOsInfo;
        deviceData.writeAll([
          udid,
          macOsInfo.arch, // Architecture
          macOsInfo.model, // Model
        ]);
      } else if (PlatformChecker.isWindows) {
        final udid = await FlutterUdid.udid;
        final windowsInfo = await deviceInfo.windowsInfo;
        deviceData.writeAll([
          udid,
          windowsInfo.numberOfCores.toString(), // CPU cores
          windowsInfo.systemMemoryInMegabytes.toString(), // RAM
        ]);
      } else if (PlatformChecker.isLinux) {
        final udid = await FlutterUdid.udid;
        final linuxInfo = await deviceInfo.linuxInfo;
        deviceData.writeAll([
          udid,
          linuxInfo.id, // Linux ID
          linuxInfo.name, // Linux name
          linuxInfo.machineId ?? '', // Machine ID
        ]);
      } else {
        // Fallback for other platforms
        deviceData.write(fallbackFingerprint());
      }
    } on Exception {
      // Fallback if device info fails
      deviceData.write(fallbackFingerprint());
    }

    // Platform and runtime kind, both stable for a given install
    deviceData.writeAll([
      defaultTargetPlatform.name,
      if (kIsWeb) 'web' else 'native',
    ]);

    // Generate SHA-256 hash of the device data
    final bytes = utf8.encode(deviceData.toString());
    final hash = sha256.convert(bytes);
    return hash.toString();
  }

  /// Platform-derived salt used when no device_info branch applies or
  /// device_info throws. Web-safe: no dart:io.
  @visibleForTesting
  static String fallbackFingerprint() {
    final now = DateTime.now();
    return [
      now.millisecondsSinceEpoch.toString(),
      now.timeZoneName,
      defaultTargetPlatform.name,
      if (kIsWeb) 'web' else 'native',
    ].join('|');
  }
}
