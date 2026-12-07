import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:misatv_mobile/data/models.dart';
import 'package:misatv_mobile/data/network.dart';
import 'package:misatv_mobile/data/repository.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _urlController = TextEditingController();
  final _textController = TextEditingController();
  String? _message;
  bool _busy = false;

  @override
  void dispose() {
    _urlController.dispose();
    _textController.dispose();
    super.dispose();
  }

  void _say(String text) {
    if (!mounted) return;
    setState(() => _message = text);
  }

  Future<void> _importUrl() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) return;
    setState(() => _busy = true);
    try {
      final body = await Network.shared.get(url);
      final count = context.read<Repository>().importSubscription(body);
      _say('导入成功：$count 个站点');
      _urlController.clear();
    } catch (e) {
      _say('导入失败：$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _importText() {
    try {
      final count = context.read<Repository>().importSubscription(_textController.text);
      _say('导入成功：$count 个站点');
      _textController.clear();
    } catch (e) {
      _say('导入失败：$e');
    }
  }

  Future<void> _copyBackup() async {
    final text = context.read<Repository>().exportBackup();
    await Clipboard.setData(ClipboardData(text: text));
    _say('备份已复制到剪贴板');
  }

  Future<void> _restoreBackup() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text ?? '';
      if (text.isEmpty) {
        _say('剪贴板中没有备份内容');
        return;
      }
      context.read<Repository>().importBackup(text);
      _say('备份已恢复');
    } catch (e) {
      _say('恢复失败：$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<Repository>();
    final settings = repo.data.settings;

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('订阅导入', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(
            controller: _urlController,
            decoration: const InputDecoration(
              hintText: '订阅地址（TVBox / CatVod JSON）',
              prefixIcon: Icon(Icons.link),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              FilledButton(
                onPressed: _busy ? null : _importUrl,
                child: Text(_busy ? '导入中…' : '从网址导入'),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () async {
                  final data = await Clipboard.getData(Clipboard.kTextPlain);
                  if (data?.text != null) _textController.text = data!.text!;
                },
                child: const Text('粘贴链接'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _textController,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: '或直接粘贴订阅 JSON 文本',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.tonal(onPressed: _importText, child: const Text('导入文本')),
          ),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_message!, style: TextStyle(color: Theme.of(context).colorScheme.primary)),
            ),
          const Divider(height: 32),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('站点管理（${repo.data.sites.length}）', style: Theme.of(context).textTheme.titleMedium),
              TextButton(onPressed: () => repo.update((d) => d.copyWith(sites: const [])), child: const Text('清空')),
            ],
          ),
          if (repo.data.sites.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('尚未导入站点'),
            )
          else
            ...repo.data.sites.map((site) => Card(
                  child: ListTile(
                    leading: Radio<String>(
                      value: site.key,
                      groupValue: settings.currentSiteKey,
                      onChanged: site.enabled ? (_) => repo.selectSite(site) : null,
                    ),
                    title: Text(site.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(site.api, maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Switch(
                          value: site.enabled,
                          onChanged: (_) => repo.toggleSite(site),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => repo.deleteSite(site),
                        ),
                      ],
                    ),
                  ),
                )),
          const Divider(height: 32),

          Text('播放与外观', style: Theme.of(context).textTheme.titleMedium),
          ListTile(
            title: const Text('主题'),
            trailing: DropdownButton<String>(
              value: settings.theme,
              underline: const SizedBox(),
              items: const [
                DropdownMenuItem(value: 'system', child: Text('跟随系统')),
                DropdownMenuItem(value: 'light', child: Text('浅色')),
                DropdownMenuItem(value: 'dark', child: Text('深色')),
              ],
              onChanged: (value) {
                if (value != null) repo.updateSettings((s) => s.copyWith(theme: value));
              },
            ),
          ),
          ListTile(
            title: const Text('默认倍速'),
            trailing: DropdownButton<double>(
              value: settings.speed,
              underline: const SizedBox(),
              items: const [0.5, 0.75, 1.0, 1.25, 1.5, 2.0]
                  .map((v) => DropdownMenuItem<double>(value: v, child: Text('${v}x')))
                  .toList(),
              onChanged: (value) {
                if (value != null) repo.updateSettings((s) => s.copyWith(speed: value));
              },
            ),
          ),
          SwitchListTile(
            title: const Text('记忆播放进度'),
            value: settings.rememberProgress,
            onChanged: (v) => repo.updateSettings((s) => s.copyWith(rememberProgress: v)),
          ),
          SwitchListTile(
            title: const Text('自动连播下一集'),
            value: settings.autoplayNext,
            onChanged: (v) => repo.updateSettings((s) => s.copyWith(autoplayNext: v)),
          ),
          SwitchListTile(
            title: const Text('允许画中画'),
            value: settings.pipEnabled,
            onChanged: (v) => repo.updateSettings((s) => s.copyWith(pipEnabled: v)),
          ),
          const Divider(height: 32),

          Text('数据备份', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Row(
            children: [
              OutlinedButton(onPressed: _copyBackup, child: const Text('复制备份')),
              const SizedBox(width: 8),
              OutlinedButton(onPressed: _restoreBackup, child: const Text('从剪贴板恢复')),
            ],
          ),
          const SizedBox(height: 32),
          const Text(
            '站源协议参考 yagami-hue/MisaTV\n本软件不内置任何影视资源，请自行导入合法来源。',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}
