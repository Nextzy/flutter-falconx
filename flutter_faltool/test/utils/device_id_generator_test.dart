import 'package:device_info_plus_platform_interface/device_info_plus_platform_interface.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_faltool/flutter_faltool.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final originalDeviceInfo = DeviceInfoPlatform.instance;
  final messenger = TestDefaultBinaryMessengerBinding.instance;
  const udidChannel = MethodChannel('flutter_udid');

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    messenger.defaultBinaryMessenger.setMockMethodCallHandler(
      udidChannel,
      (_) async => 'udid-1',
    );
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    DeviceInfoPlatform.instance = originalDeviceInfo;
    messenger.defaultBinaryMessenger.setMockMethodCallHandler(
      udidChannel,
      null,
    );
  });

  test('fallbackFingerprint names the platform without dart:io', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    final fp = DeviceIdGenerator.fallbackFingerprint();
    expect(fp, contains('linux'));
    expect(fp, contains(DateTime.now().timeZoneName));
  });

  group('generateDeviceId on iOS', () {
    Future<String> idFor({
      String name = 'Alice iPhone',
      String systemVersion = '17.0',
      String model = 'iPhone',
    }) {
      DeviceInfoPlatform.instance = _FakeIosDeviceInfo(
        name: name,
        systemVersion: systemVersion,
        model: model,
      );
      return DeviceIdGenerator.generateDeviceId();
    }

    test('ignores the OS version and the user-editable name', () async {
      final before = await idFor();
      final after = await idFor(name: 'Bob iPhone', systemVersion: '17.1');
      expect(after, before);
    }, testOn: 'vm');

    test('changes with a hardware input', () async {
      final before = await idFor();
      final after = await idFor(model: 'iPad');
      expect(after, isNot(before));
    }, testOn: 'vm');
  });
}

class _FakeIosDeviceInfo extends DeviceInfoPlatform {
  new({required this.name, required this.systemVersion, required this.model});

  final String name;
  final String systemVersion;
  final String model;

  @override
  Future<BaseDeviceInfo> deviceInfo() async => BaseDeviceInfo({
    'name': name,
    'systemName': 'iOS',
    'systemVersion': systemVersion,
    'model': model,
    'modelName': 'iPhone 15',
    'localizedModel': model,
    'identifierForVendor': 'vendor-1',
    'freeDiskSize': 1,
    'totalDiskSize': 2,
    'isPhysicalDevice': true,
    'physicalRamSize': 1,
    'availableRamSize': 1,
    'isiOSAppOnMac': false,
    'isiOSAppOnVision': false,
    'utsname': <String, dynamic>{
      'sysname': 'Darwin',
      'nodename': 'node',
      'release': '23.0',
      'version': 'v',
      'machine': 'iPhone16,1',
    },
  });
}
