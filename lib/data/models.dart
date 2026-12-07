class Site {
  final String key;
  final String name;
  final String api;
  final int type;
  final bool searchable;
  final bool enabled;

  Site({
    required this.key,
    required this.name,
    required this.api,
    this.type = 1,
    this.searchable = true,
    this.enabled = true,
  });

  factory Site.fromJson(Map<String, dynamic> j) => Site(
        key: asString(j['key']),
        name: asString(j['name']),
        api: asString(j['api']),
        type: asInt(j['type'], 1),
        searchable: asBool(j['searchable'], true),
        enabled: asBool(j['enabled'], true),
      );

  Map<String, dynamic> toJson() => {
        'key': key,
        'name': name,
        'api': api,
        'type': type,
        'searchable': searchable,
        'enabled': enabled,
      };

  Site copyWith({bool? enabled}) => Site(
        key: key,
        name: name,
        api: api,
        type: type,
        searchable: searchable,
        enabled: enabled ?? this.enabled,
      );
}

class Category {
  final String id;
  final String name;
  const Category(this.id, this.name);

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
  factory Category.fromJson(Map<String, dynamic> j) =>
      Category(asString(j['id']), asString(j['name']));
}

class Episode {
  final String name;
  final String url;
  const Episode(this.name, this.url);

  Map<String, dynamic> toJson() => {'name': name, 'url': url};
  factory Episode.fromJson(Map<String, dynamic> j) =>
      Episode(asString(j['name']), asString(j['url']));
}

class Vod {
  final String id;
  final String name;
  final String pic;
  final String remarks;
  final String category;
  final String year;
  final String description;
  final String actor;
  final String director;
  final List<String> playFrom;
  final List<List<Episode>> playUrls;
  final String siteKey;
  final String siteName;

  Vod({
    required this.id,
    required this.name,
    this.pic = '',
    this.remarks = '',
    this.category = '',
    this.year = '',
    this.description = '',
    this.actor = '',
    this.director = '',
    this.playFrom = const [],
    this.playUrls = const [],
    this.siteKey = '',
    this.siteName = '',
  });

  factory Vod.fromJson(Map<String, dynamic> j) => Vod(
        id: asString(j['id']),
        name: asString(j['name']),
        pic: asString(j['pic']),
        remarks: asString(j['remarks']),
        category: asString(j['category']),
        year: asString(j['year']),
        description: asString(j['description']),
        actor: asString(j['actor']),
        director: asString(j['director']),
        playFrom: (j['playFrom'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        playUrls: (j['playUrls'] as List?)
                ?.map((line) => (line as List)
                    .map((e) => Episode.fromJson(e as Map<String, dynamic>))
                    .toList())
                .toList() ??
            const [],
        siteKey: asString(j['siteKey']),
        siteName: asString(j['siteName']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'pic': pic,
        'remarks': remarks,
        'category': category,
        'year': year,
        'description': description,
        'actor': actor,
        'director': director,
        'playFrom': playFrom,
        'playUrls': playUrls.map((line) => line.map((e) => e.toJson()).toList()).toList(),
        'siteKey': siteKey,
        'siteName': siteName,
      };

  List<Episode> getEpisodes(int line) =>
      line >= 0 && line < playUrls.length ? playUrls[line] : const [];
}

class PaginatedVods {
  final List<Vod> list;
  final int pageCount;
  final List<Category> categories;
  const PaginatedVods({
    this.list = const [],
    this.pageCount = 1,
    this.categories = const [],
  });
}

class Favorite {
  final Vod vod;
  const Favorite(this.vod);

  factory Favorite.fromJson(Map<String, dynamic> j) =>
      Favorite(Vod.fromJson(asMap(j['vod'])));
  Map<String, dynamic> toJson() => {'vod': vod.toJson()};
}

class History {
  final Vod vod;
  final Episode episode;
  final int position;
  final int duration;

  History({
    required this.vod,
    required this.episode,
    this.position = 0,
    this.duration = 0,
  });

  factory History.fromJson(Map<String, dynamic> j) => History(
        vod: Vod.fromJson(asMap(j['vod'])),
        episode: Episode.fromJson(asMap(j['episode'])),
        position: asInt(j['position'], 0),
        duration: asInt(j['duration'], 0),
      );

  Map<String, dynamic> toJson() => {
        'vod': vod.toJson(),
        'episode': episode.toJson(),
        'position': position,
        'duration': duration,
      };
}

class AppSettings {
  final String theme;
  final double speed;
  final bool rememberProgress;
  final bool autoplayNext;
  final bool pipEnabled;
  final String currentSiteKey;

  const AppSettings({
    this.theme = 'system',
    this.speed = 1.0,
    this.rememberProgress = true,
    this.autoplayNext = true,
    this.pipEnabled = true,
    this.currentSiteKey = '',
  });

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
        theme: asString(j['theme'], 'system'),
        speed: asDouble(j['speed'], 1.0),
        rememberProgress: asBool(j['rememberProgress'], true),
        autoplayNext: asBool(j['autoplayNext'], true),
        pipEnabled: asBool(j['pipEnabled'], true),
        currentSiteKey: asString(j['currentSiteKey']),
      );

  Map<String, dynamic> toJson() => {
        'theme': theme,
        'speed': speed,
        'rememberProgress': rememberProgress,
        'autoplayNext': autoplayNext,
        'pipEnabled': pipEnabled,
        'currentSiteKey': currentSiteKey,
      };

  AppSettings copyWith({
    String? theme,
    double? speed,
    bool? rememberProgress,
    bool? autoplayNext,
    bool? pipEnabled,
    String? currentSiteKey,
  }) =>
      AppSettings(
        theme: theme ?? this.theme,
        speed: speed ?? this.speed,
        rememberProgress: rememberProgress ?? this.rememberProgress,
        autoplayNext: autoplayNext ?? this.autoplayNext,
        pipEnabled: pipEnabled ?? this.pipEnabled,
        currentSiteKey: currentSiteKey ?? this.currentSiteKey,
      );
}

class AppData {
  final List<Site> sites;
  final List<Favorite> favorites;
  final List<History> history;
  final Map<String, int> progress;
  final List<String> searchHistory;
  final AppSettings settings;

  AppData({
    this.sites = const [],
    this.favorites = const [],
    this.history = const [],
    this.progress = const {},
    this.searchHistory = const [],
    this.settings = const AppSettings(),
  });

  factory AppData.fromJson(Map<String, dynamic> j) => AppData(
        sites: (j['sites'] as List?)
                ?.map((e) => Site.fromJson(asMap(e)))
                .toList() ??
            const [],
        favorites: (j['favorites'] as List?)
                ?.map((e) => Favorite.fromJson(asMap(e)))
                .toList() ??
            const [],
        history: (j['history'] as List?)
                ?.map((e) => History.fromJson(asMap(e)))
                .toList() ??
            const [],
        progress: (j['progress'] as Map?)?.map(
              (k, v) => MapEntry(k.toString(), (v as num).toInt()),
            ) ??
            {},
        searchHistory: (j['searchHistory'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        settings: AppSettings.fromJson(asMap(j['settings'])),
      );

  Map<String, dynamic> toJson() => {
        'sites': sites.map((e) => e.toJson()).toList(),
        'favorites': favorites.map((e) => e.toJson()).toList(),
        'history': history.map((e) => e.toJson()).toList(),
        'progress': progress,
        'searchHistory': searchHistory,
        'settings': settings.toJson(),
      };

  AppData copyWith({
    List<Site>? sites,
    List<Favorite>? favorites,
    List<History>? history,
    Map<String, int>? progress,
    List<String>? searchHistory,
    AppSettings? settings,
  }) =>
      AppData(
        sites: sites ?? this.sites,
        favorites: favorites ?? this.favorites,
        history: history ?? this.history,
        progress: progress ?? this.progress,
        searchHistory: searchHistory ?? this.searchHistory,
        settings: settings ?? this.settings,
      );
}

class PlayRequest {
  final Vod? vod;
  final String title;
  final List<Episode> episodes;
  final int startIndex;

  PlayRequest({
    required this.vod,
    required this.title,
    required this.episodes,
    this.startIndex = 0,
  });
}

String asString(dynamic value, [String fallback = '']) {
  if (value == null) return fallback;
  final text = value.toString().trim();
  return text.isEmpty ? fallback : text;
}

int asInt(dynamic value, [int fallback = 0]) =>
    (value is num) ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? fallback;

double asDouble(dynamic value, [double fallback = 0]) =>
    (value is num) ? value.toDouble() : double.tryParse(value?.toString() ?? '') ?? fallback;

bool asBool(dynamic value, [bool fallback = false]) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final s = value.toLowerCase().trim();
    if (s == '0' || s == 'false' || s == 'no') return false;
    if (s == '1' || s == 'true' || s == 'yes') return true;
  }
  return fallback;
}

Map<String, dynamic> asMap(dynamic value) =>
    value is Map ? value.map((k, v) => MapEntry(k.toString(), v)) : <String, dynamic>{};
