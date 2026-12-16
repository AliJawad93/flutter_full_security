import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_full_security/flutter_full_security.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Full Security',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const SecurityPage(),
    );
  }
}

class SecurityPage extends StatefulWidget {
  const SecurityPage({super.key});

  @override
  State<SecurityPage> createState() => _SecurityPageState();
}

class _SecurityPageState extends State<SecurityPage> {
  // Feature flags: set any check to false to skip it in isAppFullSecurity.
  final _security = FlutterFullSecurity(
    checkProxy: true,
    checkRoot: true,
    checkEmulator: true,
    checkVpn: true,
    checkDeveloperMode: true,
    checkUsbDebugging: true,
  );

  bool _loading = false;
  String? _error;
  bool? _isSecure;
  ProxySetting? _proxy;
  Map<String, bool> _checks = {};

  @override
  void initState() {
    super.initState();
    _runChecks();
  }

  Future<void> _runChecks() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final security = _security;

    try {
      final results = await Future.wait([
        security.isRootedDevice,
        security.isEmulatorDevice,
        security.isProxyApply,
        security.isVpnActive,
        security.isDeveloperModeEnabled,
        security.isUsbDebuggingEnabled,
      ]);
      final proxy = await security.proxySetting;
      final isSecure = await security.isAppFullSecurity;

      if (!mounted) return;
      setState(() {
        _checks = {
          'Rooted / Jailbroken': results[0],
          'Emulator / Simulator': results[1],
          'Proxy applied': results[2],
          'VPN active': results[3],
          'Developer mode': results[4],
          'USB debugging': results[5],
        };
        _proxy = proxy;
        _isSecure = isSecure;
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message ?? e.code);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Flutter Full Security')),
      body: RefreshIndicator(
        onRefresh: _runChecks,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            _buildSummary(context),
            const SizedBox(height: 16),
            Text('Checks', style: Theme.of(context).textTheme.titleMedium),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text('Error: $_error',
                    style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            for (final entry in _checks.entries)
              ListTile(
                leading: Icon(
                  entry.value ? Icons.warning_amber_rounded : Icons.check_circle,
                  color: entry.value ? Colors.orange : Colors.green,
                ),
                title: Text(entry.key),
                trailing: Text(entry.value ? 'Detected' : 'OK'),
              ),
            if (_proxy?.isProxyApply ?? false)
              ListTile(
                leading: const Icon(Icons.dns_outlined),
                title: const Text('Proxy'),
                subtitle: Text('${_proxy!.host}:${_proxy!.port}'),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _loading ? null : _runChecks,
        child: const Icon(Icons.refresh),
      ),
    );
  }

  Widget _buildSummary(BuildContext context) {
    if (_loading && _isSecure == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final secure = _isSecure ?? false;
    return Card(
      color: secure ? Colors.green.shade50 : Colors.red.shade50,
      child: ListTile(
        leading: Icon(
          secure ? Icons.verified_user : Icons.gpp_bad,
          color: secure ? Colors.green : Colors.red,
          size: 36,
        ),
        title: Text(secure ? 'Device is secure' : 'Device is NOT secure'),
        subtitle: const Text('isAppFullSecurity'),
      ),
    );
  }
}
