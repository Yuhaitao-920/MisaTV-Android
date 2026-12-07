import 'dart:convert';
import 'models.dart';

class ConfigParser {
  /// 解析 TVBox / CatVod 订阅，容忍 BOM、注释、多仓数组与 sites/site 两种字段。
  static List<Site> parseSubscription(String raw, {String sourceName = '订阅'}) {
    var text = raw.trim().replaceFirst('\uFEFF', '');
    final firstObject = text.indexOf('{');
    final firstArray = text.indexOf('[');
    final start = firstObject < 0
        ? firstArray
        : firstArray < 0
            ? firstObject
            : (firstObject < firstArray ? firstObject : firstArray);
    if (start < 0) {
      throw ArgumentError('$sourceName 中没有找到 JSON 内容');
    }
    text = text.substring(start);
    // 去掉行注释，很多订阅会把说明写在 JSON 前面或中间。
    text = text.split('\n').where((line) => !line.trimLeft().startsWith('//')).join('\n');

    late final dynamic element;
    try {
      element = jsonDecode(text);
    } catch (e) {
      throw ArgumentError('$sourceName 不是合法的 JSON: $e');
    }

    final found = <Site>[];
    _collect(element, found);
    final deduped = <Site>[];
    final keys = <String>{};
    for (final site in found) {
      final key = '${site.key.isEmpty ? site.api : site.key}|${site.api}';
      if (keys.add(key) &&
          (site.api.startsWith('http://') || site.api.startsWith('https://'))) {
        deduped.add(site);
      }
    }
    if (deduped.isEmpty) {
      throw ArgumentError('$sourceName 中没有解析出有效站点');
    }
    return deduped.take(500).toList();
  }

  static void _collect(dynamic node, List<Site> out) {
    if (node is Map) {
      final array = node['sites'] ?? node['site'];
      if (array is List) {
        for (final item in array) {
          if (item is Map) {
            final site = _parseSite(item);
            if (site != null) out.add(site);
          }
        }
      }
      for (final value in node.values) {
        _collect(value, out);
      }
    } else if (node is List) {
      for (final item in node) {
        _collect(item, out);
      }
    }
  }

  static Site? _parseSite(Map<dynamic, dynamic> obj) {
    final name = _str(obj, const ['name', 'title']);
    final api = _str(obj, const ['api', 'url', 'url_api', 'api_url']);
    if (name.isEmpty || api.isEmpty) return null;
    final key = _str(obj, const ['key', 'id']);
    return Site(
      key: key.isEmpty ? name : key,
      name: name,
      api: api,
      type: asInt(obj['type'], 1),
      searchable: asBool(obj['searchable'] ?? obj['quickSearch'], true),
    );
  }

  static String _str(Map<dynamic, dynamic> obj, List<String> keys) {
    for (final key in keys) {
      final value = obj[key];
      if (value != null) {
        final text = value.toString().trim();
        if (text.isNotEmpty) return text;
      }
    }
    return '';
  }
}
