import Flutter
import UIKit
import MachO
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
        #if targetEnvironment(simulator)
            return false
        #else
            return DTTJailbreakDetection.isJailbroken()
                || hasJailbreakFiles()
                || hasJailbreakLibrariesLoaded()
                || canWriteOutsideSandbox()
        #endif
    }

    // DTTJailbreakDetection only knows rootful-era paths (Cydia, /bin/bash, ...).
    // Modern rootless jailbreaks (Dopamine, palera1n) live under /var/jb instead.
    private static let jailbreakPaths = [
        // Rootless jailbreaks
        "/var/jb",
        "/private/var/jb",
        "/var/binpack",
        "/private/preboot/jb",
        "/var/jb/usr/lib/libellekit.dylib",
        "/var/jb/Applications/Sileo.app",
        "/var/jb/Applications/Zebra.app",
        "/var/jb/usr/bin/su",
        // Package managers / tweak loaders
        "/Applications/Cydia.app",
        "/Applications/Sileo.app",
        "/Applications/Zebra.app",
        "/Applications/Installer.app",
        "/Library/MobileSubstrate/MobileSubstrate.dylib",
        "/usr/lib/libhooker.dylib",
        "/usr/lib/libsubstitute.dylib",
        "/usr/lib/substrate",
        "/usr/lib/TweakInject",
        "/usr/lib/ellekit",
        // Common jailbreak binaries
        "/bin/bash",
        "/usr/sbin/sshd",
        "/usr/bin/ssh",
        "/etc/apt",
        "/var/lib/apt",
        "/var/lib/cydia",
        "/usr/sbin/frida-server",
    ]

    private func hasJailbreakFiles() -> Bool {
        for path in Self.jailbreakPaths {
            if FileManager.default.fileExists(atPath: path) || access(path, F_OK) == 0 {
                return true
            }
        }
        return false
    }

    // Tweak injection and hooking frameworks loaded into this process.
    private func hasJailbreakLibrariesLoaded() -> Bool {
        let suspicious = [
            "mobilesubstrate", "substrate", "substitute", "libhooker",
            "tweakinject", "ellekit", "frida", "cycript", "sslkillswitch",
        ]
        for i in 0..<_dyld_image_count() {
            guard let cName = _dyld_get_image_name(i) else { continue }
            let name = String(cString: cName).lowercased()
            if suspicious.contains(where: { name.contains($0) }) {
                return true
            }
        }
        return false
    }

    // A sandboxed app must not be able to write to /private.
    private func canWriteOutsideSandbox() -> Bool {
        let path = "/private/" + UUID().uuidString
        do {
            try "jb".write(toFile: path, atomically: true, encoding: .utf8)
            try? FileManager.default.removeItem(atPath: path)
            return true
        } catch {
            return false
        }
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
