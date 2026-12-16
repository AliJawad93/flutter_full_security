import Flutter
import UIKit
import DTTJailbreakDetection
public class FlutterFullSecurityPlugin: NSObject, FlutterPlugin {
    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: "flutter_full_security", binaryMessenger: registrar.messenger())
        let instance = FlutterFullSecurityPlugin()
        registrar.addMethodCallDelegate(instance, channel: channel)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "getProxySetting":
            result(getProxySettings3())
        case "isRootedDevice":
            result(NSNumber(value: isRootedDevice()))
        case "isSimulatorDevice":
            #if targetEnvironment(simulator)
                result(NSNumber(value: true))
            #else
                result(NSNumber(value: false))
            #endif
        case "isVpnActive":
            result(NSNumber(value: isVpnActive()))
        case "isDeveloperModeEnabled":
            // iOS has no public API to read the Developer Mode setting (iOS 16+),
            // so this always reports false.
            result(NSNumber(value: false))
        case "isUsbDebuggingEnabled":
            // Closest iOS equivalent: a debugger (e.g. Xcode over USB/Wi-Fi) is attached.
            result(NSNumber(value: isDebuggerAttached()))
        default:
            result(FlutterMethodNotImplemented)
        }
    }


    func getProxySetting() -> NSDictionary? {
        guard let proxySettings = CFNetworkCopySystemProxySettings()?.takeUnretainedValue(),
            let url = URL(string: "https://www.bing.com/") else {
                return nil
        }
        let proxies = CFNetworkCopyProxiesForURL((url as CFURL), proxySettings).takeUnretainedValue() as NSArray
        guard let settings = proxies.firstObject as? NSDictionary,
            let _ = settings.object(forKey: (kCFProxyTypeKey as String)) as? String else {
                return nil
        }

        if let hostName = settings.object(forKey: (kCFProxyHostNameKey as String)), let port = settings.object(forKey: (kCFProxyPortNumberKey as String)) {
            return ["host":hostName, "port":port]
        }
        return nil;
    }
     private func getProxySettings3() -> NSDictionary? {
        let proxyDict = CFNetworkCopySystemProxySettings()!.takeUnretainedValue() as! [String: Any]
        if let proxy = proxyDict["HTTPEnable"] as? Bool, proxy {
            let host = proxyDict["HTTPProxy"] as? String ?? ""
            let port = proxyDict["HTTPPort"] as? Int ?? 0
            return ["host":host, "port":port] 
        }
        return nil
    }
     private func isRootedDevice() -> Bool {
        return DTTJailbreakDetection.isJailbroken()
    }
      private func isVpnActive() -> Bool {
        let vpnProtocolsKeysIdentifiers = [
            "tap", "tun", "ppp", "ipsec", "utun", "pptp",
        ]
        
        guard let cfDict = CFNetworkCopySystemProxySettings() else { return false }
        let nsDict = cfDict.takeRetainedValue() as NSDictionary
        guard let keys = nsDict["__SCOPED__"] as? NSDictionary,
              let allKeys = keys.allKeys as? [String] else { return false }
        
        // Checking for tunneling protocols in the keys
        for key in allKeys {
            for protocolId in vpnProtocolsKeysIdentifiers
            where key.starts(with: protocolId) {
                return true
            }
        }
        return false
    }

    private func isDebuggerAttached() -> Bool {
        var info = kinfo_proc()
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
        var size = MemoryLayout<kinfo_proc>.stride
        let status = sysctl(&mib, UInt32(mib.count), &info, &size, nil, 0)
        guard status == 0 else { return false }
        return (info.kp_proc.p_flag & P_TRACED) != 0
    }
}
