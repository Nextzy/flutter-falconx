import 'package:flutter_faltool/src/src.dart';
import 'package:flutter_faltool/utils/platform_checker_web.dart'
    if (dart.library.io) 'platform_checker_stub.dart'
    as web_impl;

enum DevicePlatform { android, ios, windows, macOs, linux, fuchsia, web }

class PlatformChecker {
  static DevicePlatform get platform {
    if (isAndroid) {
      return DevicePlatform.android;
    } else if (isIos) {
      return DevicePlatform.ios;
    } else if (isLinux) {
      return DevicePlatform.linux;
    } else if (isWindows) {
      return DevicePlatform.windows;
    } else if (isMacOs) {
      return DevicePlatform.macOs;
    } else if (isFuchsia) {
      return DevicePlatform.fuchsia;
    } else {
      return DevicePlatform.web;
    }
  }

  static bool get isNativeApplicaation =>
      (isAndroid || isIos || isWindows || isLinux || isMacOs || isFuchsia) &&
      isNotWeb; //
  static bool get isNotNativeApplicaation => !isNativeApplicaation; //

  static bool get isMobile => isAndroid || isIos; //
  static bool get isNotMobile => !isMobile; //
  static bool get isMobileNative => (isAndroid || isIos) && isNotWeb; //
  static bool get isNotMobileNative => !isMobileNative; //
  static bool get isMobileOnWeb => (isAndroid || isIos) && isWeb; //
  static bool get isNotMobileOnWeb => !isMobileOnWeb; //

  static bool get isDesktop => isMacOs || isLinux || isWindows || isFuchsia; //
  static bool get isNotDesktop => !isDesktop; //
  static bool get isDesktopNative =>
      (isMacOs || isLinux || isWindows || isFuchsia) && isNotWeb; //
  static bool get isNotDesktopNative => !isDesktopNative; //
  static bool get isDesktopOnWeb =>
      (isMacOs || isLinux || isWindows || isFuchsia) && isWeb; //
  static bool get isNotDesktopOnWeb => !isDesktopOnWeb; //

  static bool get isWeb => kIsWeb; //
  static bool get isNotWeb => !kIsWeb; //

  ///========================= PLATFORM =========================///

  static bool get isAndroid =>
      defaultTargetPlatform == TargetPlatform.android; //
  static bool get isNotAndroid => !isAndroid; //
  static bool get isAndroidNative => isAndroid && isNotWeb; //
  static bool get isNotAndroidNative => !isAndroidNative; //
  static bool get isAndroidOnWeb =>
      _isBrowser && _lowerUserAgent.contains('android'); //
  static bool get isNotAndroidOnWeb => !isAndroidOnWeb; //

  static bool get isIos => defaultTargetPlatform == TargetPlatform.iOS; //
  static bool get isNotIos => !isIos; //
  static bool get isIosNative => isIos && isNotWeb; //
  static bool get isNotIosNative => !isIosNative; //
  static bool get isIosOnWeb => //
      _isBrowser && _lowerUserAgent.contains('iphone'); //
  static bool get isNotIosOnWeb => !isIosOnWeb; //

  static bool get isLinux => defaultTargetPlatform == TargetPlatform.linux; //
  static bool get isNotLinux => !isLinux; //
  static bool get isLinuxNative => isLinux && isNotWeb; //
  static bool get isNotLinuxNative => !isLinuxNative; //
  static bool get isLinuxOnWeb =>
      _isBrowser &&
      _lowerUserAgent.contains('linux') &&
      !_lowerUserAgent.contains('android'); //
  static bool get isNotLinuxOnWeb => !isLinuxOnWeb; //

  static bool get isWindows =>
      defaultTargetPlatform == TargetPlatform.windows; //
  static bool get isNotWindows => !isWindows; //
  static bool get isWindowsNative => isWindows && isNotWeb; //
  static bool get isNotWindowsNative => !isWindowsNative; //
  static bool get isWindowsOnWeb =>
      _isBrowser && _lowerUserAgent.contains('windows'); //
  static bool get isNotWindowsOnWeb => !isWindowsOnWeb; //

  static bool get isMacOs => defaultTargetPlatform == TargetPlatform.macOS; //
  static bool get isNotMacOs => !isMacOs; //
  static bool get isMacOsNative => isMacOs && isNotWeb; //
  static bool get isNotMacOsNative => !isMacOsNative; //
  static bool get isMacOsOnWeb =>
      _isBrowser && _lowerUserAgent.contains('macintosh'); //
  static bool get isNotMacOsOnWeb => !isMacOsOnWeb; //

  static bool get isFuchsia =>
      defaultTargetPlatform == TargetPlatform.fuchsia; //
  static bool get isNotFuchsia => !isFuchsia; //
  static bool get isFuchsiaNative => isFuchsia && isNotWeb; //
  static bool get isNotFuchsiaNative => !isFuchsiaNative; //

  /// Whether the app runs on Chrome OS through the Android runtime (ARC).
  static Future<bool> get isChromeOS async {
    if (!isAndroidNative) return false;
    final info = await DeviceInfoPlugin().androidInfo;
    return info.systemFeatures.contains(_chromeOsSystemFeature);
  }

  static const _chromeOsSystemFeature = 'org.chromium.arc';

  ///========================= WEBSITE =========================///

  /// Replaces [userAgent] and makes the `*OnWeb` getters treat the run as a
  /// browser; tests only.
  @visibleForTesting
  static String? debugUserAgentOverride;

  static String get userAgent =>
      debugUserAgentOverride ?? (kIsWeb ? web_impl.getUserAgent() : '');

  static bool get _isBrowser => isWeb || debugUserAgentOverride != null;

  static String get _lowerUserAgent => userAgent.toLowerCase();

  static bool get _isChromiumEngine =>
      userAgent.contains('Chrome/') || userAgent.contains('Chromium/');

  static bool get isChromeWeb =>
      _isChromiumEngine &&
      !userAgent.contains('Chromium') &&
      !userAgent.contains('Edg/') &&
      !userAgent.contains('OPR/') &&
      !userAgent.contains('SamsungBrowser/'); //
  static bool get isChromiumWeb => _isChromiumEngine; //
  static bool get isFirefoxWeb => userAgent.contains('Firefox'); //
  static bool get isInternetExplorerWeb => userAgent.contains('Trident/7.0'); //
  static bool get isBraveWeb => isWeb && web_impl.isBrave(); //

  static bool get isInAppBrowser =>
      _lowerUserAgent.contains('instagram') ||
      _lowerUserAgent.contains('fbav/') ||
      _lowerUserAgent.contains('kakaotalk') ||
      _lowerUserAgent.contains('whatsapp/') ||
      _lowerUserAgent.contains(' line/');
}
