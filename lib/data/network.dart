import 'package:http/http.dart' as http;

class Network {
  static final Network shared = Network._();
  Network._();

  final http.Client _client = http.Client();

  Future<String> get(String url) async {
    final response = await _client
        .get(
          Uri.parse(url),
          headers: {
            'User-Agent': 'MisaTV-Flutter/1.0 (Android)',
            'Accept': '*/*',
          },
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('HTTP ${response.statusCode}: $url');
    }
    return response.body;
  }

  Uri buildUrl(String base, Map<String, String> params) {
    final uri = Uri.parse(base.trim());
    final query = Map<String, String>.from(uri.queryParameters);
    params.forEach((key, value) {
      if (value.isNotEmpty) query[key] = value;
    });
    return uri.replace(queryParameters: query);
  }

  String resolveUrl(String base, String raw) {
    final value = raw.trim();
    if (value.isEmpty) return '';
    if (value.startsWith('http://') || value.startsWith('https://')) return value;
    if (value.startsWith('//')) return 'https:$value';
    try {
      final root = Uri.parse(base);
      if (value.startsWith('/')) {
        return root.replace(path: value, query: '').toString();
      }
      return root.resolve(value).toString();
    } catch (_) {
      return value;
    }
  }

  String decode(String value) {
    try {
      return Uri.decodeComponent(value);
    } catch (_) {
      return value;
    }
  }
}
