import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:misatv_mobile/data/models.dart';
import 'package:misatv_mobile/data/repository.dart';
import 'package:misatv_mobile/ui/detail_screen.dart';
import 'package:misatv_mobile/ui/widgets.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  List<Vod> _results = const [];
  bool _loading = false;
  String? _error;
  String? _siteKey;
  String _searched = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final repo = context.read<Repository>();
    final keyword = _controller.text.trim();
    if (keyword.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
      _searched = keyword;
    });
    repo.addSearchKeyword(keyword);
    try {
      final result = await repo.search(keyword, onlySiteKey: _siteKey);
      if (!mounted) return;
      setState(() {
        _results = result;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  void _open(Vod vod, Repository repo) {
    Site? site;
    for (final s in repo.data.sites) {
      if (s.key == vod.siteKey) {
        site = s;
        break;
      }
    }
    site ??= repo.currentSite;
    if (site == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DetailScreen(vod: vod, site: site!)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<Repository>();
    final sites = repo.enabledSites;

    return Scaffold(
      appBar: AppBar(title: const Text('聚合搜索')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _search(),
                    decoration: InputDecoration(
                      hintText: '输入片名',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(onPressed: _search, child: const Text('搜索')),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                const Text('范围：'),
                DropdownButton<String?>(
                  value: _siteKey,
                  hint: const Text('全部站点'),
                  underline: const SizedBox(),
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('全部站点')),
                    ...sites.map((s) => DropdownMenuItem<String?>(
                          value: s.key,
                          child: Text(s.name),
                        )),
                  ],
                  onChanged: (value) => setState(() => _siteKey = value),
                ),
              ],
            ),
          ),
          if (repo.data.searchHistory.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 40,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: repo.data.searchHistory.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 6),
                        itemBuilder: (context, i) {
                          final word = repo.data.searchHistory[i];
                          return ActionChip(
                            label: Text(word),
                            onPressed: () {
                              _controller.text = word;
                              _search();
                            },
                          );
                        },
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: '清空历史',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: repo.clearSearchHistory,
                  ),
                ],
              ),
            ),
          if (_error != null)
            Text(
              '搜索失败：$_error',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(20),
              child: LinearProgressIndicator(),
            ),
          Expanded(
            child: _results.isEmpty
                ? EmptyHint(
                    icon: Icons.search,
                    text: _searched.isEmpty ? '搜索所有已启用站点' : '没有找到相关结果',
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.62,
                    ),
                    itemCount: _results.length,
                    itemBuilder: (context, i) {
                      final vod = _results[i];
                      return VodCard(vod: vod, onTap: () => _open(vod, repo));
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
