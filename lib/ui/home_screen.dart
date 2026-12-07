import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:misatv_mobile/data/models.dart';
import 'package:misatv_mobile/data/repository.dart';
import 'package:misatv_mobile/ui/detail_screen.dart';
import 'package:misatv_mobile/ui/widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  PaginatedVods _data = const PaginatedVods();
  List<Category> _categories = const [];
  String? _categoryId;
  int _page = 1;
  bool _loading = false;
  String? _error;
  String? _loadedKey;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load(reset: true));
  }

  Future<void> _load({bool reset = false}) async {
    final repo = context.read<Repository>();
    final site = repo.currentSite;
    if (!mounted) return;
    if (site == null) {
      setState(() {
        _data = const PaginatedVods();
        _categories = const [];
        _error = null;
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      if (reset) {
        _page = 1;
        _data = const PaginatedVods();
      }
    });
    try {
      final result = await repo.loadHome(site, _categoryId, _page);
      if (!mounted) return;
      setState(() {
        _data = reset
            ? result
            : PaginatedVods(
                list: [..._data.list, ...result.list],
                pageCount: result.pageCount,
                categories: result.categories.isEmpty ? _categories : result.categories,
              );
        _categories = result.categories.isEmpty ? _categories : result.categories;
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

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<Repository>();
    final site = repo.currentSite;
    final key = '${site?.key ?? ''}|${repo.data.sites.length}|${site?.api ?? ''}';
    if (key != _loadedKey) {
      _loadedKey = key;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load(reset: true);
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('MisaTV'),
        actions: [
          if (repo.enabledSites.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: DropdownButton<String>(
                value: site?.key,
                underline: const SizedBox(),
                items: repo.enabledSites
                    .map((s) => DropdownMenuItem(value: s.key, child: Text(s.name)))
                    .toList(),
                onChanged: (value) {
                  if (value == null) return;
                  for (final s in repo.enabledSites) {
                    if (s.key == value) {
                      repo.selectSite(s);
                      break;
                    }
                  }
                },
              ),
            ),
          IconButton(
            tooltip: '刷新',
            icon: const Icon(Icons.refresh),
            onPressed: () => _load(reset: true),
          ),
        ],
      ),
      body: site == null
          ? const EmptyHint(
              icon: Icons.cloud_off,
              text: '还没有站点\n请到「设置」导入 TVBox / CatVod 订阅',
            )
          : RefreshIndicator(
              onRefresh: () => _load(reset: true),
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  if (_categories.isNotEmpty)
                    SizedBox(
                      height: 44,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _categories.length + 1,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, i) {
                          final category = i == 0 ? null : _categories[i - 1];
                          final selected = _categoryId == category?.id;
                          return FilterChip(
                            label: Text(category?.name ?? '全部'),
                            selected: selected,
                            onSelected: (_) {
                              setState(() => _categoryId = category?.id);
                              _load(reset: true);
                            },
                          );
                        },
                      ),
                    ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        '加载失败：$_error',
                        style: TextStyle(color: Theme.of(context).colorScheme.error),
                      ),
                    ),
                  const SizedBox(height: 8),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.62,
                    ),
                    itemCount: _data.list.length,
                    itemBuilder: (context, i) {
                      final vod = _data.list[i];
                      return VodCard(
                        vod: vod,
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => DetailScreen(vod: vod, site: site),
                            ),
                          );
                        },
                      );
                    },
                  ),
                  if (_loading) const Center(child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(),
                  )),
                  if (!_loading && _page < _data.pageCount)
                    OutlinedButton(
                      onPressed: () {
                        setState(() => _page++);
                        _load();
                      },
                      child: const Text('加载更多'),
                    ),
                  if (!_loading && _data.list.isEmpty && _error == null)
                    const Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(child: Text('暂无内容')),
                    ),
                ],
              ),
            ),
    );
  }
}
