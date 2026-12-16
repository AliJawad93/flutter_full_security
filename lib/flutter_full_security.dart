import 'dart:io';

import 'package:flutter/services.dart';

class FlutterFullSecurity {
  /// When true, [isAppFullSecurity] fails if a proxy is set.
  final bool checkProxy;

  /// When true, [isAppFullSecurity] fails on a rooted / jailbroken device.
  final bool checkRoot;

  /// When true, [isAppFullSecurity] fails on an emulator / simulator.
  final bool checkEmulator;

  /// When true, [isAppFullSecurity] fails if a VPN is active.
  final bool checkVpn;

  /// When true, [isAppFullSecurity] fails if developer mode is enabled.
  final bool checkDeveloperMode;

  /// When true, [isAppFullSecurity] fails if USB debugging is enabled.
  final bool checkUsbDebugging;

  FlutterFullSecurity({
    this.checkProxy = true,
    this.checkRoot = true,
    this.checkEmulator = true,
    this.checkVpn = true,
    this.checkDeveloperMode = true,
    this.checkUsbDebugging = true,
  });

  final MethodChannel _channel = const MethodChannel('flutter_full_security');

  Future<bool> get isAppFullSecurity async {
    var results = await Future.wait(
      [
        if (checkProxy) isProxyApply,
        if (checkRoot) isRootedDevice,
        if (checkEmulator) isEmulatorDevice,
        if (checkVpn) isVpnActive,
        if (checkDeveloperMode) isDeveloperModeEnabled,
        if (checkUsbDebugging) isUsbDebuggingEnabled,
      ],
    );
    return !results.contains(true);
  }

  Future<ProxySetting> get proxySetting async {
    return _channel
        .invokeMapMethod<String, dynamic>('getProxySetting')
        .then((e) => ProxySetting._fromMap(e ?? {}));
  }

  Future<bool> get isEmulatorDevice async {
    bool? isEmulator;
    if (Platform.isAndroid) {
      isEmulator = await _channel.invokeMethod('isEmulatorDevice');
    } else if (Platform.isIOS) {
      isEmulator = await _channel.invokeMethod('isSimulatorDevice');
    }
    return isEmulator ?? false;
  }

  Future<bool> get isRootedDevice async {
    final bool? isRooted = await _channel.invokeMethod('isRootedDevice');
    return isRooted ?? false;
  }

  Future<bool> get isProxyApply async {
    return _channel
        .invokeMapMethod<String, dynamic>('getProxySetting')
        .then((e) => ProxySetting._fromMap(e ?? {}).isProxyApply);
  }

  Future<bool> get isVpnActive async {
    final isActive = await _channel.invokeMethod('isVpnActive');
    return isActive ?? false;
  }

  /// Android: "Developer options" is turned on.
  /// iOS: always false — iOS exposes no public API for Developer Mode.
  Future<bool> get isDeveloperModeEnabled async {
    final bool? enabled = await _channel.invokeMethod('isDeveloperModeEnabled');
    return enabled ?? false;
  }

  /// Android: USB debugging (or wireless debugging on Android 11+) is on.
  /// iOS: a debugger (e.g. Xcode) is attached to the app.
  Future<bool> get isUsbDebuggingEnabled async {
    final bool? enabled = await _channel.invokeMethod('isUsbDebuggingEnabled');
    return enabled ?? false;
  }
}

class ProxySetting {
  String? host;

  int? port;

  ProxySetting._({
    this.host,
    this.port,
  });

  factory ProxySetting._fromMap(Map<String, dynamic> map) {
    return ProxySetting._(
      host: map['host'],
      port: map['port'] != null ? int.parse(map['port'].toString()) : null,
    );
  }

  bool get isProxyApply => (host?.isNotEmpty ?? false) && ((port ?? 0) > 0);
}
