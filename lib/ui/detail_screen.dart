import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:misatv_mobile/data/models.dart';
import 'package:misatv_mobile/data/network.dart';
import 'package:misatv_mobile/data/repository.dart';
import 'package:misatv_mobile/ui/player_screen.dart';

class DetailScreen extends StatefulWidget {
  final Vod vod;
  final Site site;
  const DetailScreen({super.key, required this.vod, required this.site});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  late Vod _vod;
  int _line = 0;
  bool _loadingDetail = true;

  @override
  void initState() {
    super.initState();
    _vod = widget.vod;
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final fresh = await context.read<Repository>().loadDetail(widget.site, widget.vod.id);
      if (fresh != null && mounted) {
        setState(() {
          _vod = fresh.playUrls.isNotEmpty ? fresh : _vod;
          _loadingDetail = false;
        });
        return;
      }
    } catch (_) {}
    if (mounted) setState(() => _loadingDetail = false);
  }

  void _play(int index, Repository repo) {
    final episodes = _vod.getEpisodes(_line);
    if (episodes.isEmpty) return;
    repo.pendingPlay = PlayRequest(
      vod: _vod,
      title: _vod.name,
      episodes: episodes,
      startIndex: index,
    );
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PlayerScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<Repository>();
    final episodes = _vod.getEpisodes(_line);
    final favorite = repo.isFavorite(_vod);
    final theme = Theme.of(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 240,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                _vod.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              background: _vod.pic.isEmpty
                  ? Container(color: theme.colorScheme.surfaceContainerHighest)
                  : Image.network(
                      _vod.pic,
                      fit: BoxFit.cover,
                      headers: const {'User-Agent': 'MisaTV-Flutter/1.0 (Android)'},
                      errorBuilder: (_, __, ___) =>
                          Container(color: theme.colorScheme.surfaceContainerHighest),
                    ),
            ),
            actions: [
              IconButton(
                tooltip: favorite ? '取消收藏' : '收藏',
                icon: Icon(favorite ? Icons.favorite : Icons.favorite_border),
                onPressed: () => repo.toggleFavorite(_vod),
              ),
            ],
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    if (_vod.year.isNotEmpty) Chip(label: Text(_vod.year)),
                    if (_vod.category.isNotEmpty) Chip(label: Text(_vod.category)),
                    if (_vod.remarks.isNotEmpty) Chip(label: Text(_vod.remarks)),
                    Chip(label: Text(_vod.siteName)),
                  ],
                ),
                if (_vod.actor.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text('主演：${_vod.actor}', style: theme.textTheme.bodyMedium),
                  ),
                if (_vod.director.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('导演：${_vod.director}', style: theme.textTheme.bodyMedium),
                  ),
                if (_vod.description.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text('简介：${_vod.description}', style: theme.textTheme.bodyMedium),
                  ),
                const SizedBox(height: 20),
                Text('选集', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                if (_loadingDetail)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: LinearProgressIndicator(),
                  ),
                if (_vod.playFrom.length > 1)
                  SizedBox(
                    height: 44,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _vod.playFrom.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, i) => FilterChip(
                        label: Text(_vod.playFrom[i]),
                        selected: _line == i,
                        onSelected: (_) => setState(() => _line = i),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                if (episodes.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: Text('该站点没有返回播放地址')),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 0; i < episodes.length; i++)
                        SizedBox(
                          width: 76,
                          child: OutlinedButton(
                            onPressed: () => _play(i, repo),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                            ),
                            child: Text(
                              episodes[i].name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                    ],
                  ),
                const SizedBox(height: 32),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
