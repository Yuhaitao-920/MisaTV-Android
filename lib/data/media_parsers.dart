import 'dart:convert';
import 'package:xml/xml.dart';
import 'models.dart';
import 'network.dart';

/// TVBox / CatVod CMS 协议解析：type 1/4 JSON 与 type 0 XML。
class MediaParsers {
  static Future<PaginatedVods> home(Site site, String? categoryId, int page) async {
    final url = Network.shared.buildUrl(site.api, {
      'ac': 'list',
      't': categoryId ?? '',
      'pg': '$page',
    });
    return parse(await Network.shared.get(url.toString()), site);
  }

  static Future<List<Vod>> searchSite(Site site, String keyword) async {
    final url = Network.shared.buildUrl(site.api, {'ac': 'search', 'wd': keyword});
    return parse(await Network.shared.get(url.toString()), site).list;
  }

  static Future<Vod?> detail(Site site, String id) async {
    final url = Network.shared.buildUrl(site.api, {'ac': 'videolist', 'ids': id});
    final list = parse(await Network.shared.get(url.toString()), site).list;
    return list.isEmpty ? null : list.first;
  }

  static PaginatedVods parse(String body, Site site) {
    final text = body.trim().replaceFirst('\uFEFF', '');
    if (text.isEmpty) throw Exception('站点 ${site.name} 返回空内容');
    return text.startsWith('<') ? _parseXml(text, site) : _parseJson(text, site);
  }

  static PaginatedVods _parseJson(String text, Site site) {
    final dynamic decoded;
    try {
      decoded = jsonDecode(text);
    } catch (e) {
      throw Exception('JSON 解析失败: $e');
    }
    final Map<dynamic, dynamic>? root = decoded is Map
        ? decoded
        : (decoded is List && decoded.isNotEmpty && decoded.first is Map
            ? decoded.first as Map<dynamic, dynamic>
            : null);
    if (root == null) return const PaginatedVods();

    final list = <Vod>[];
    final listNode = root['list'];
    if (listNode is List) {
      for (final item in listNode) {
        if (item is Map) {
          final vod = _parseVod(item, site);
          if (vod != null) list.add(vod);
        }
      }
    }

    final categories = <Category>[];
    final classNode = root['class'];
    if (classNode is List) {
      for (final item in classNode) {
        if (item is! Map) continue;
        final id = asString(item['type_id'] ?? item['id'] ?? item['tid']);
        final name = asString(item['type_name'] ?? item['name']);
        if (id.isNotEmpty && name.isNotEmpty) categories.add(Category(id, name));
      }
    }

    final pageCount = asInt(root['pagecount'] ?? root['pageCount'], 1).clamp(1, 10000).toInt();
    return PaginatedVods(list: list, pageCount: pageCount, categories: categories);
  }

  static Vod? _parseVod(Map<dynamic, dynamic> obj, Site site) {
    final id = asString(obj['vod_id'] ?? obj['id'] ?? obj['videoid']);
    final name = asString(obj['vod_name'] ?? obj['name'] ?? obj['title']);
    if (id.isEmpty || name.isEmpty) return null;

    final fromText = asString(obj['vod_play_from'] ?? obj['playfrom'] ?? obj['play_from']);
    final urlText = asString(obj['vod_play_url'] ?? obj['playurl'] ?? obj['play_url']);
    final play = _parsePlay(fromText, urlText, site);

    return Vod(
      id: id,
      name: name,
      pic: Network.shared.resolveUrl(site.api, asString(obj['vod_pic'] ?? obj['pic'] ?? obj['img'])),
      remarks: asString(obj['vod_remarks'] ?? obj['remarks'] ?? obj['note'] ?? obj['vod_note']),
      category: asString(obj['type_name'] ?? obj['typename'] ?? obj['category']),
      year: asString(obj['vod_year'] ?? obj['year']),
      description: _cleanHtml(asString(obj['vod_content'] ?? obj['content'] ?? obj['description'] ?? obj['des'])),
      actor: asString(obj['vod_actor'] ?? obj['actor']),
      director: asString(obj['vod_director'] ?? obj['director']),
      playFrom: play.$1,
      playUrls: play.$2,
      siteKey: site.key,
      siteName: site.name,
    );
  }

  static PaginatedVods _parseXml(String text, Site site) {
    final document = XmlDocument.parse(text);
    final categories = <Category>[];
    for (final node in document.findAllElements('ty')) {
      final id = node.getAttribute('id')?.trim() ?? '';
      final name = node.innerText.trim();
      if (id.isNotEmpty && name.isNotEmpty) categories.add(Category(id, name));
    }
    if (categories.isEmpty) {
      for (final node in document.findAllElements('type')) {
        final id = node.getAttribute('id')?.trim() ?? '';
        final name = node.innerText.trim();
        if (id.isNotEmpty && name.isNotEmpty) categories.add(Category(id, name));
      }
    }

    final vods = <Vod>[];
    for (final video in document.findAllElements('video')) {
      final id = _xmlText(video, 'id');
      final name = _xmlText(video, 'name');
      if (id.isEmpty || name.isEmpty) continue;
      final play = _parsePlay(
        _xmlText(video, 'playfrom'),
        _xmlText(video, 'playurl'),
        site,
      );
      vods.add(Vod(
        id: id,
        name: name,
        pic: Network.shared.resolveUrl(site.api, _xmlText(video, 'pic')),
        remarks: _xmlText(video, 'remarks'),
        category: _xmlText(video, 'type'),
        year: _xmlText(video, 'year'),
        description: _cleanHtml(_xmlText(video, 'des')),
        actor: _xmlText(video, 'actor'),
        director: _xmlText(video, 'director'),
        playFrom: play.$1,
        playUrls: play.$2,
        siteKey: site.key,
        siteName: site.name,
      ));
    }
    return PaginatedVods(list: vods, pageCount: 1, categories: categories);
  }

  static String _xmlText(XmlElement element, String tag) {
    final nodes = element.findElements(tag);
    return nodes.isEmpty ? '' : nodes.first.innerText.trim();
  }

  static (List<String>, List<List<Episode>>) _parsePlay(
    String fromText,
    String urlText,
    Site site,
  ) {
    final from = fromText
        .split('\$\$\$')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final blocks = urlText.split('\$\$\$');
    final urls = blocks.map((block) => _parseEpisodes(block, site)).toList();
    if (from.isEmpty && urls.isNotEmpty) {
      return (List.generate(urls.length, (i) => '线路 ${i + 1}'), urls);
    }
    return (from, urls);
  }

  static List<Episode> _parseEpisodes(String block, Site site) {
    final result = <Episode>[];
    for (final part in block.split('#')) {
      final pieces = part.split('\$\$');
      if (pieces.length < 2) continue;
      final rawUrl = pieces.skip(1).join('\$\$').trim();
      final url = Network.shared.resolveUrl(site.api, rawUrl);
      if (url.isEmpty) continue;
      final name = Network.shared.decode(pieces.first.trim());
      result.add(Episode(name.isEmpty ? '第 ${result.length + 1} 集' : name, url));
    }
    return result;
  }

  static String _cleanHtml(String raw) => raw
      .replaceAll(RegExp(r'<[^>]+>'), ' ')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
