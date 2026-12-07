import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'config_parser.dart';
import 'media_parsers.dart';
import 'models.dart';
import 'network.dart';

class Repository extends ChangeNotifier {
  static final Repository instance = Repository._();
  Repository._();

  AppData _data = AppData();
  SharedPreferences? _prefs;

  PlayRequest? pendingPlay;
  Vod? pendingDetailVod;
  Site? pendingDetailSite;

  AppData get data => _data;
  List<Site> get enabledSites =>
      _data.sites.where((s) => s.enabled).toList(growable: false);

  Site? get currentSite {
    final key = _data.settings.currentSiteKey;
    if (key.isNotEmpty) {
      for (final site in enabledSites) {
        if (site.key == key) return site;
      }
    }
    return enabledSites.isEmpty ? null : enabledSites.first;
  }

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs?.getString('misatv_data');
    if (raw != null && raw.isNotEmpty) {
      try {
        _data = AppData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        _data = AppData();
      }
    }
    notifyListeners();
  }

  void _persist() => _prefs?.setString('misatv_data', jsonEncode(_data.toJson()));

  void update(AppData Function(AppData current) block) {
    _data = block(_data);
    _persist();
    notifyListeners();
  }

  int importSubscription(String text) {
    final sites = ConfigParser.parseSubscription(text);
    update((current) {
      final merged = <Site>[...current.sites];
      for (final site in sites) {
        final index = merged.indexWhere(
          (s) => '${s.key.isEmpty ? s.api : s.key}|${s.api}' ==
              '${site.key.isEmpty ? site.api : site.key}|${site.api}',
        );
        if (index >= 0) {
          merged[index] = site;
        } else {
          merged.add(site);
        }
      }
      final currentKey = current.settings.currentSiteKey;
      final key = currentKey.isEmpty && sites.isNotEmpty ? sites.first.key : currentKey;
      return current.copyWith(
        sites: merged,
        settings: current.settings.copyWith(currentSiteKey: key),
      );
    });
    return sites.length;
  }

  void deleteSite(Site site) {
    update((current) => current.copyWith(
          sites: current.sites.where((s) => s.key != site.key).toList(),
          settings: current.settings.currentSiteKey == site.key
              ? current.settings.copyWith(currentSiteKey: '')
              : current.settings,
        ));
  }

  void toggleSite(Site site) {
    update((current) => current.copyWith(
          sites: current.sites
              .map((s) => s.key == site.key ? s.copyWith(enabled: !s.enabled) : s)
              .toList(),
        ));
  }

  void selectSite(Site site) {
    update((current) => current.copyWith(
          settings: current.settings.copyWith(currentSiteKey: site.key),
        ));
  }

  void updateSettings(AppSettings Function(AppSettings settings) block) {
    update((current) => current.copyWith(settings: block(current.settings)));
  }

  bool isFavorite(Vod vod) => _data.favorites.any(
        (f) => f.vod.id == vod.id && f.vod.siteKey == vod.siteKey,
      );

  void toggleFavorite(Vod vod) {
    update((current) {
      final exists = current.favorites.any(
        (f) => f.vod.id == vod.id && f.vod.siteKey == vod.siteKey,
      );
      return current.copyWith(
        favorites: exists
            ? current.favorites
                .where((f) => !(f.vod.id == vod.id && f.vod.siteKey == vod.siteKey))
                .toList()
            : [Favorite(vod), ...current.favorites],
      );
    });
  }

  void addHistory(Vod vod, Episode episode, {int position = 0, int duration = 0}) {
    update((current) => current.copyWith(
          history: [
            History(vod: vod, episode: episode, position: position, duration: duration),
            ...current.history.where(
              (h) => !(h.vod.id == vod.id && h.episode.url == episode.url),
            ),
          ].take(100).toList(),
        ));
  }

  void clearHistory() => update(
        (current) => current.copyWith(history: const [], progress: const {}),
      );

  void saveProgress(String url, int position) {
    update((current) => current.copyWith(
          progress: {...current.progress, url: position},
        ));
  }

  int progressOf(String url) => _data.progress[url] ?? 0;

  void addSearchKeyword(String keyword) {
    final text = keyword.trim();
    if (text.isEmpty) return;
    update((current) => current.copyWith(
          searchHistory: [
            text,
            ...current.searchHistory.where((k) => k.toLowerCase() != text.toLowerCase()),
          ].take(20).toList(),
        ));
  }

  void clearSearchHistory() =>
      update((current) => current.copyWith(searchHistory: const []));

  String exportBackup() => jsonEncode(_data.toJson());

  void importBackup(String text) {
    final restored = AppData.fromJson(jsonDecode(text) as Map<String, dynamic>);
    update((_) => restored);
  }

  Future<PaginatedVods> loadHome(Site site, String? categoryId, int page) async {
    final url = Network.shared.buildUrl(site.api, {
      'ac': 'list',
      't': categoryId ?? '',
      'pg': '$page',
    });
    return MediaParsers.parse(await Network.shared.get(url.toString()), site);
  }

  Future<Vod?> loadDetail(Site site, String id) => MediaParsers.detail(site, id);

  Future<List<Vod>> search(String keyword, {String? onlySiteKey}) async {
    final targets = enabledSites
        .where((s) => s.searchable && (onlySiteKey == null || s.key == onlySiteKey))
        .take(12)
        .toList();
    final lists = await Future.wait(targets.map((site) async {
      try {
        return await MediaParsers.searchSite(site, keyword)
            .timeout(const Duration(seconds: 15));
      } catch (_) {
        return <Vod>[];
      }
    }));
    final seen = <String>{};
    final result = <Vod>[];
    for (final vod in lists.expand((e) => e)) {
      final key = '${vod.name.trim()}|${vod.year}';
      if (seen.add(key)) result.add(vod);
    }
    return result;
  }
}
