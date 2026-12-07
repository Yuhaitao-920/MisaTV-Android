import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:misatv_mobile/data/models.dart';
import 'package:misatv_mobile/data/repository.dart';
import 'package:misatv_mobile/ui/detail_screen.dart';
import 'package:misatv_mobile/ui/player_screen.dart';
import 'package:misatv_mobile/ui/widgets.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<Repository>();
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('我的'),
          bottom: const TabBar(
            tabs: [
              Tab(text: '收藏', icon: Icon(Icons.favorite_border)),
              Tab(text: '历史', icon: Icon(Icons.history)),
            ],
          ),
          actions: [
            IconButton(
              tooltip: '清空历史',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () {
                repo.clearHistory();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('历史记录已清空')),
                );
              },
            ),
          ],
        ),
        body: TabBarView(
          children: [
            _favorites(context, repo),
            _history(context, repo),
          ],
        ),
      ),
    );
  }

  Widget _favorites(BuildContext context, Repository repo) {
    if (repo.data.favorites.isEmpty) {
      return const EmptyHint(icon: Icons.favorite_border, text: '还没有收藏');
    }
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.62,
      ),
      itemCount: repo.data.favorites.length,
      itemBuilder: (context, i) {
        final vod = repo.data.favorites[i].vod;
        return VodCard(
          vod: vod,
          onTap: () {
            Site? site;
            for (final candidate in repo.data.sites) {
              if (candidate.key == vod.siteKey) {
                site = candidate;
                break;
              }
            }
            site ??= repo.currentSite;
            if (site == null) return;
            final targetSite = site;
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => DetailScreen(vod: vod, site: targetSite)),
            );
          },
        );
      },
    );
  }

  Widget _history(BuildContext context, Repository repo) {
    if (repo.data.history.isEmpty) {
      return const EmptyHint(icon: Icons.history, text: '还没有观看记录');
    }
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: repo.data.history.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final item = repo.data.history[i];
        final saved = repo.progressOf(item.episode.url);
        final percent = item.duration > 0
            ? (saved / item.duration * 100).clamp(0, 100).toInt()
            : 0;
        return ListTile(
          leading: SizedBox(
            width: 56,
            height: 78,
            child: item.vod.pic.isEmpty
                ? const Icon(Icons.movie)
                : Image.network(
                    item.vod.pic,
                    fit: BoxFit.cover,
                    headers: const {'User-Agent': 'MisaTV-Flutter/1.0 (Android)'},
                    errorBuilder: (_, __, ___) => const Icon(Icons.movie),
                  ),
          ),
          title: Text(item.vod.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text('${item.episode.name} · 进度 $percent%'),
          trailing: const Icon(Icons.play_arrow),
          onTap: () {
            final episodes = item.vod.playUrls.expand((e) => e).toList();
            if (episodes.isEmpty) {
              final index = item.vod.playUrls
                  .indexWhere((line) => line.any((e) => e.url == item.episode.url));
              if (index < 0) return;
              episodes.addAll(item.vod.playUrls[index]);
            }
            var start = episodes.indexWhere((e) => e.url == item.episode.url);
            if (start < 0) start = 0;
            repo.pendingPlay = PlayRequest(
              vod: item.vod,
              title: item.vod.name,
              episodes: episodes,
              startIndex: start,
            );
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PlayerScreen()),
            );
          },
        );
      },
    );
  }
}
