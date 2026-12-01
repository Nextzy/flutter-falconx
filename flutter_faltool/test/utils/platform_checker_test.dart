import 'package:device_info_plus_platform_interface/device_info_plus_platform_interface.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_faltool/flutter_faltool.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final originalDeviceInfo = DeviceInfoPlatform.instance;

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    PlatformChecker.debugUserAgentOverride = null;
    DeviceInfoPlatform.instance = originalDeviceInfo;
  });

  test('isAndroid follows defaultTargetPlatform', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(PlatformChecker.isAndroid, isTrue);
    expect(PlatformChecker.isIos, isFalse);
    expect(PlatformChecker.platform, DevicePlatform.android);
  });

  test('isWindows and isLinux are desktop', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    expect(PlatformChecker.isWindows, isTrue);
    expect(PlatformChecker.isDesktop, isTrue);
    expect(PlatformChecker.isMobile, isFalse);
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    expect(PlatformChecker.isLinux, isTrue);
    expect(PlatformChecker.isDesktopNative, !kIsWeb);
  });

  test('isFuchsia follows defaultTargetPlatform', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.fuchsia;
    expect(PlatformChecker.isFuchsia, isTrue);
  });

  test('platform and isNativeApplicaation cover native Fuchsia', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.fuchsia;
    expect(PlatformChecker.platform, DevicePlatform.fuchsia);
    expect(PlatformChecker.isNativeApplicaation, !kIsWeb);
  });

  group('isChromeOS', () {
    test('is true on Android with the ARC system feature', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      DeviceInfoPlatform.instance = _FakeDeviceInfo.withFeatures(const [
        'android.hardware.touchscreen',
        'org.chromium.arc',
      ]);
      expect(await PlatformChecker.isChromeOS, isTrue);
    }, testOn: 'vm');

    test('is false on Android without the ARC system feature', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      DeviceInfoPlatform.instance = _FakeDeviceInfo.withFeatures(const [
        'android.hardware.touchscreen',
      ]);
      expect(await PlatformChecker.isChromeOS, isFalse);
    }, testOn: 'vm');

    test('is false off Android without reading device info', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      DeviceInfoPlatform.instance = _FakeDeviceInfo.withFeatures(const [
        'org.chromium.arc',
      ]);
      expect(await PlatformChecker.isChromeOS, isFalse);
    }, testOn: 'vm');
  });

  test('isWeb equals kIsWeb', () {
    expect(PlatformChecker.isWeb, kIsWeb);
    expect(PlatformChecker.isNotWeb, !kIsWeb);
  });

  group('browser getters from the user agent', () {
    const linuxChrome =
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like '
        'Gecko) Chrome/126.0.0.0 Safari/537.36';
    const cases = <_BrowserCase>[
      _BrowserCase(
        'Chrome desktop',
        linuxChrome,
        chrome: true,
        chromium: true,
        linux: true,
      ),
      _BrowserCase(
        'Chromium',
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like '
            'Gecko) Ubuntu Chromium/126.0.0.0 Chrome/126.0.0.0 '
            'Safari/537.36',
        chromium: true,
        linux: true,
      ),
      _BrowserCase(
        'Edge',
        '$linuxChrome Edg/126.0.0.0',
        chromium: true,
        linux: true,
      ),
      _BrowserCase(
        'Opera',
        '$linuxChrome OPR/111.0.0.0',
        chromium: true,
        linux: true,
      ),
      _BrowserCase(
        'Samsung Internet',
        'Mozilla/5.0 (Linux; Android 14; SM-S918B) AppleWebKit/537.36 '
            '(KHTML, like Gecko) SamsungBrowser/25.0 Chrome/121.0.0.0 '
            'Mobile Safari/537.36',
        chromium: true,
        android: true,
      ),
      _BrowserCase(
        'Android Chrome',
        'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 '
            '(KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36',
        chrome: true,
        chromium: true,
        android: true,
      ),
      _BrowserCase(
        'Instagram',
        'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 '
            '(KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36 '
            'Instagram 330.0.0.0 Android',
        chrome: true,
        chromium: true,
        android: true,
        inApp: true,
      ),
      _BrowserCase(
        'Facebook',
        'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) '
            'AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 '
            '[FBAN/FBIOS;FBAV/460.0.0.0]',
        inApp: true,
        ios: true,
      ),
      _BrowserCase(
        'KakaoTalk',
        'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) '
            'AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 '
            'KAKAOTALK 10.9.0',
        inApp: true,
        ios: true,
      ),
      _BrowserCase('WhatsApp', 'WhatsApp/2.24.10.80 A', inApp: true),
      _BrowserCase(
        'Line',
        'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) '
            'AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 '
            'Safari Line/14.8.0',
        inApp: true,
        ios: true,
      ),
      _BrowserCase(
        'Chrome with a Pipeline/ token',
        '$linuxChrome Pipeline/1.0',
        chrome: true,
        chromium: true,
        linux: true,
      ),
      _BrowserCase(
        'Safari on iPhone',
        'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) '
            'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 '
            'Mobile/15E148 Safari/604.1',
        ios: true,
      ),
      _BrowserCase(
        'Chrome on Windows',
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
            '(KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36',
        chrome: true,
        chromium: true,
        windows: true,
      ),
      _BrowserCase(
        'Safari on Mac',
        'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) '
            'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 '
            'Safari/605.1.15',
        mac: true,
      ),
      _BrowserCase(
        'Firefox',
        'Mozilla/5.0 (X11; Linux x86_64; rv:127.0) Gecko/20100101 '
            'Firefox/127.0',
        linux: true,
      ),
    ];

    for (final c in cases) {
      test(c.name, () {
        PlatformChecker.debugUserAgentOverride = c.userAgent;
        expect(PlatformChecker.userAgent, c.userAgent);
        expect(PlatformChecker.isChromeWeb, c.chrome, reason: 'isChromeWeb');
        expect(
          PlatformChecker.isChromiumWeb,
          c.chromium,
          reason: 'isChromiumWeb',
        );
        expect(PlatformChecker.isLinuxOnWeb, c.linux, reason: 'isLinuxOnWeb');
        expect(
          PlatformChecker.isAndroidOnWeb,
          c.android,
          reason: 'isAndroidOnWeb',
        );
        expect(PlatformChecker.isIosOnWeb, c.ios, reason: 'isIosOnWeb');
        expect(
          PlatformChecker.isWindowsOnWeb,
          c.windows,
          reason: 'isWindowsOnWeb',
        );
        expect(PlatformChecker.isMacOsOnWeb, c.mac, reason: 'isMacOsOnWeb');
        expect(
          PlatformChecker.isInAppBrowser,
          c.inApp,
          reason: 'isInAppBrowser',
        );
      });
    }
  });

  test('isBraveWeb is false when the browser exposes no brave object', () {
    PlatformChecker.debugUserAgentOverride = 'Brave';
    expect(PlatformChecker.isBraveWeb, isFalse);
  });
}

class const _BrowserCase(
  final String name,
  final String userAgent, {
  final bool chrome = false,
  final bool chromium = false,
  final bool linux = false,
  final bool android = false,
  final bool inApp = false,
  final bool ios = false,
  final bool windows = false,
  final bool mac = false,
});

class _FakeDeviceInfo extends DeviceInfoPlatform {
  new withFeatures(this.systemFeatures);

  final List<String> systemFeatures;

  @override
  Future<BaseDeviceInfo> deviceInfo() async => BaseDeviceInfo({
    'version': <String, dynamic>{
      'baseOS': null,
      'codename': 'REL',
      'incremental': '1',
      'previewSdkInt': null,
      'release': '14',
      'sdkInt': 34,
      'securityPatch': null,
    },
    'board': 'board',
    'bootloader': 'bootloader',
    'brand': 'brand',
    'device': 'device',
    'display': 'display',
    'fingerprint': 'fingerprint',
    'hardware': 'hardware',
    'host': 'host',
    'id': 'id',
    'manufacturer': 'manufacturer',
    'model': 'model',
    'product': 'product',
    'tags': 'tags',
    'time': 0,
    'type': 'type',
    'isPhysicalDevice': true,
    'freeDiskSize': 0,
    'totalDiskSize': 0,
    'systemFeatures': systemFeatures,
    'isLowRamDevice': false,
    'physicalRamSize': 0,
    'availableRamSize': 0,
  });
}
