import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/net/connectivity_tester.dart';
import '../../core/net/proxy_config.dart';
import '../../data/models/app_settings.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/providers.dart';

class ProxyPage extends ConsumerStatefulWidget {
  const ProxyPage({super.key});

  @override
  ConsumerState<ProxyPage> createState() => _ProxyPageState();
}

class _ProxyPageState extends ConsumerState<ProxyPage> {
  late TextEditingController _host;
  late TextEditingController _port;
  late TextEditingController _username;
  late TextEditingController _password;
  late ProxyType _type;

  bool _testing = false;
  ProbeResult? _result;

  @override
  void initState() {
    super.initState();
    final ProxyConfig proxy = ref.read(settingsProvider).proxy;
    _host = TextEditingController(text: proxy.host);
    _port = TextEditingController(
      text: proxy.port == 0 ? '' : '${proxy.port}',
    );
    _username = TextEditingController(text: proxy.username ?? '');
    _password = TextEditingController(text: proxy.password ?? '');
    _type = proxy.type;
  }

  @override
  void dispose() {
    _host.dispose();
    _port.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  ProxyConfig _currentProxy() {
    return ProxyConfig(
      type: _type,
      host: _host.text.trim(),
      port: int.tryParse(_port.text.trim()) ?? 0,
      username: _username.text.trim().isEmpty ? null : _username.text.trim(),
      password: _password.text.isEmpty ? null : _password.text,
    );
  }

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _result = null;
    });
    final ProbeResult result = await ConnectivityTester.test(
      proxy: _currentProxy(),
      timeout: ref.read(settingsProvider).timeout,
    );
    if (!mounted) return;
    setState(() {
      _testing = false;
      _result = result;
    });
  }

  Future<void> _save() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ProxyConfig proxy = _currentProxy();
    await ref.read(settingsProvider.notifier).patch(
      (AppSettings settings) => settings.copyWith(proxy: proxy),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.proxySaved)),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final bool enabled = _type != ProxyType.none;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.proxyTitle),
        actions: <Widget>[
          TextButton(onPressed: _save, child: Text(l10n.save)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: <Widget>[
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(l10n.settingsProxy, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 6),
                  Text(l10n.proxyHint, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 16),
                  SegmentedButton<ProxyType>(
                    segments: <ButtonSegment<ProxyType>>[
                      ButtonSegment<ProxyType>(
                        value: ProxyType.none,
                        label: Text(l10n.settingsProxyNone),
                      ),
                      ButtonSegment<ProxyType>(
                        value: ProxyType.http,
                        label: Text(l10n.settingsProxyHttp),
                      ),
                      ButtonSegment<ProxyType>(
                        value: ProxyType.https,
                        label: Text(l10n.settingsProxyHttps),
                      ),
                      ButtonSegment<ProxyType>(
                        value: ProxyType.socks5,
                        label: Text(l10n.settingsProxySocks5),
                      ),
                    ],
                    selected: <ProxyType>{_type},
                    showSelectedIcon: false,
                    onSelectionChanged: (Set<ProxyType> selection) {
                      setState(() => _type = selection.first);
                    },
                  ),
                ],
              ),
            ),
          ),
          if (enabled) ...<Widget>[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                child: Column(
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: _host,
                            // 地址变化会影响「测试连通性」按钮的可用状态。
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: l10n.settingsProxyHost,
                              hintText: '127.0.0.1',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _port,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                            inputFormatters: <TextInputFormatter>[
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: InputDecoration(
                              labelText: l10n.settingsProxyPort,
                              hintText: '7890',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _username,
                      decoration: InputDecoration(
                        labelText: l10n.settingsProxyUser,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _password,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: l10n.settingsProxyPassword,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _testing || !_currentProxy().isValid ? null : _test,
            icon: _testing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.network_check_rounded),
            label: Text(_testing ? l10n.testing : l10n.settingsTestConnection),
          ),
          if (_result != null) ...<Widget>[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: (_result!.ok
                        ? const Color(0xFF16A34A)
                        : theme.colorScheme.error)
                    .withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    _result!.ok
                        ? Icons.check_circle_rounded
                        : Icons.error_outline_rounded,
                    color: _result!.ok
                        ? const Color(0xFF16A34A)
                        : theme.colorScheme.error,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _result!.ok
                          ? l10n.testSuccess(_result!.latencyMs)
                          : l10n.testFailed(
                              _result!.message ?? '${_result!.statusCode ?? ''}',
                            ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: _result!.ok
                            ? const Color(0xFF16A34A)
                            : theme.colorScheme.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
