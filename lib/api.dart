import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

typedef Json = Map<String, dynamic>;

class GlowlyApi {
  static String get defaultUrl =>
      const String.fromEnvironment('API_URL', defaultValue: '').isNotEmpty
      ? const String.fromEnvironment('API_URL')
      : (!kIsWeb && defaultTargetPlatform == TargetPlatform.android
            ? 'http://10.0.2.2:8000/api/v1'
            : 'http://127.0.0.1:8000/api/v1');
  String baseUrl = defaultUrl;
  String? token;
  Json user = {};
  bool demo = false;
  final Set<String> favoriteSalonIds = <String>{};
  bool favoritesLoaded = false;
  Future<void>? _favoriteLoad;

  String _normalizeBaseUrl(String url) {
    final normalized = url.trim().replaceFirst(RegExp(r'/+$'), '');
    return normalized.endsWith('/api') ? '$normalized/v1' : normalized;
  }

  String? imageUrl(dynamic value, [dynamic fallback]) {
    var raw = (value ?? '').toString().trim();
    if (raw.isEmpty) raw = (fallback ?? '').toString().trim();
    if (raw.isEmpty) return null;
    final parsed = Uri.tryParse(raw);
    final base = Uri.parse(baseUrl);
    var imagePath = raw;
    if (parsed != null && parsed.hasScheme) {
      if (parsed.host != base.host || !parsed.path.startsWith('/storage/')) {
        return raw;
      }
      imagePath = parsed.path;
    }
    final relativePath = imagePath.startsWith('/storage/')
        ? imagePath.substring('/storage/'.length)
        : imagePath.replaceFirst(RegExp(r'^/+'), '');
    final apiPath = base.path.replaceFirst(RegExp(r'/+$'), '');
    return base
        .replace(path: '$apiPath/media/$relativePath', query: '', fragment: '')
        .toString();
  }

  String get role {
    final value = user['role'];

    if (value is Map) {
      return (value['name'] ?? 'customer').toString().trim().toLowerCase();
    }

    return (value ?? 'customer').toString().trim().toLowerCase();
  }

  Future<void> restore() async {
    final p = await SharedPreferences.getInstance();
    baseUrl = _normalizeBaseUrl(p.getString('baseUrl') ?? defaultUrl);
    token = p.getString('token');
    if (token != null) {
      try {
        user = Map<String, dynamic>.from(
          jsonDecode(p.getString('user') ?? '{}') as Map,
        );
      } catch (_) {
        token = null;
      }
    }
  }

  Future<void> setUrl(String url) async {
    baseUrl = _normalizeBaseUrl(url);
    final p = await SharedPreferences.getInstance();
    await p.setString('baseUrl', baseUrl);
  }

  Future<void> saveUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user', jsonEncode(user));
  }

  Future<dynamic> request(String method, String path, [Json? body]) async {
    final req = http.Request(
      method,
      Uri.parse('$baseUrl/${path.replaceFirst(RegExp(r'^/+'), '')}'),
    );
    req.headers.addAll({
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    });
    if (body != null) req.body = jsonEncode(body);
    final response = await http.Response.fromStream(
      await req.send().timeout(const Duration(seconds: 20)),
    ).timeout(const Duration(seconds: 20));
    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = response.body;
    }
    if (response.statusCode < 200 || response.statusCode >= 300)
      throw Exception(
        'HTTP ${response.statusCode}: ${data is Map ? data['errors'] ?? data['message'] ?? data : data}',
      );
    return data;
  }

  Future<List<Json>> list(String path) async {
    if (demo) return List<Json>.from(sample[path] ?? []);
    dynamic d = await request('GET', path);
    while (d is Map && d['data'] != null) {
      d = d['data'];
    }
    if (d is Map && d[path.split('/').last] is List)
      d = d[path.split('/').last];
    if (d is! List) throw Exception('Expected a list from $path');
    return d.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> login(String email, String password) async {
    final d = await request('POST', 'login', {
      'email': email,
      'password': password,
    });
    await _saveLoginResponse(d);
  }

  Future<void> loginWithTelegram(String chatId, String code) async {
    final d = await request('POST', 'login/telegram', {
      'telegram_chat_id': chatId,
      'otp_code': code,
    });
    await _saveLoginResponse(d);
  }

  Future<void> register(Json data) async {
    final response = await request('POST', 'register', data);
    await _saveLoginResponse(response);
  }

  Future<void> _saveLoginResponse(dynamic d) async {
    final m = Map<String, dynamic>.from(d as Map);
    final data = m['data'] is Map ? Map<String, dynamic>.from(m['data']) : m;
    token = (data['token'] ?? data['access_token'] ?? m['token'])?.toString();
    final u = data['user'] ?? m['user'];
    if (token == null || u is! Map) {
      token = null;
      throw Exception('Login response must contain token and user');
    }
    user = Map<String, dynamic>.from(u);
    demo = false;
    favoriteSalonIds.clear();
    favoritesLoaded = false;
    _favoriteLoad = null;
    final p = await SharedPreferences.getInstance();
    await p.setString('token', token!);
    await p.setString('user', jsonEncode(user));
  }

  void preview(String role) {
    demo = true;
    token = null;
    user = {'name': 'Preview user', 'role': role, 'email': 'demo@example.com'};
  }

  Future<void> logout() async {
    if (!demo && token != null) {
      try {
        await request('POST', 'logout');
      } catch (_) {}
    }
    token = null;
    user = {};
    demo = false;
    favoriteSalonIds.clear();
    favoritesLoaded = false;
    _favoriteLoad = null;
    final p = await SharedPreferences.getInstance();
    await p.remove('token');
    await p.remove('user');
  }

  Future<List<Json>> favorites() async {
    final rows = await list('favorites');
    favoriteSalonIds
      ..clear()
      ..addAll(rows.map((row) => row['id'].toString()));
    favoritesLoaded = true;
    _favoriteLoad = null;
    return rows;
  }

  Future<void> ensureFavoritesLoaded() async {
    if (favoritesLoaded) return;
    _favoriteLoad ??= favorites().then((_) {});
    await _favoriteLoad;
  }

  Future<void> toggleFavorite(dynamic salonId) async {
    final id = salonId.toString();
    if (demo) {
      final rows = sample.putIfAbsent('favorites', () => <Json>[]);
      if (favoriteSalonIds.remove(id)) {
        rows.removeWhere((row) => row['id'].toString() == id);
      } else {
        final salon = sample['salons']!.firstWhere(
          (row) => row['id'].toString() == id,
          orElse: () => <String, dynamic>{'id': salonId, 'salon_name': 'Salon'},
        );
        favoriteSalonIds.add(id);
        rows.add(Map<String, dynamic>.from(salon));
      }
      favoritesLoaded = true;
      return;
    }
    if (!favoritesLoaded) await favorites();
    if (favoriteSalonIds.contains(id)) {
      await request('DELETE', 'favorites/$id');
      favoriteSalonIds.remove(id);
    } else {
      await request('POST', 'favorites', {'salon_id': int.tryParse(id)});
      favoriteSalonIds.add(id);
    }
  }

  Future<void> mutate(String method, String path, Json body) async {
    if (demo) {
      final parts = path.split('/');
      final key = parts.length > 1 && parts[0] == 'manage'
          ? parts[1]
          : parts[0];
      final rows = sample.putIfAbsent(key, () => []);
      if (method == 'POST') {
        rows.add({'id': DateTime.now().millisecondsSinceEpoch, ...body});
      } else if (parts.length > 1) {
        final id = parts.firstWhere(
          (s) => int.tryParse(s) != null,
          orElse: () => '',
        );
        final i = rows.indexWhere((r) => r['id'].toString() == id);
        if (i >= 0) {
          if (method == 'DELETE') {
            rows.removeAt(i);
          } else {
            rows[i].addAll(body);
          }
        }
      }
      return;
    }
    await request(method, path, body);
  }

  final Map<String, List<Json>> sample = {
    'salons': [
      {
        'id': 1,
        'salon_name': 'Blue Lotus Studio',
        'address': 'Phnom Penh',
        'rating': 4.9,
      },
      {
        'id': 2,
        'salon_name': 'Glow Beauty Lounge',
        'address': 'BKK',
        'rating': 4.8,
      },
    ],
    'services': [
      {'id': 1, 'salon_id': 1, 'service_name': 'Hair styling', 'price': 15},
      {'id': 2, 'salon_id': 1, 'service_name': 'Manicure', 'price': 10},
      {'id': 3, 'salon_id': 2, 'service_name': 'Facial care', 'price': 25},
    ],
    'categories': [
      {'id': 1, 'name': 'Hair'},
      {'id': 2, 'name': 'Nails'},
    ],
    'staff': [
      {'id': 1, 'salon_id': 1, 'name': 'Stylist A'},
    ],
    'jobs': [
      {
        'id': 1,
        'title': 'Hair stylist',
        'description': 'Full time · Phnom Penh',
        'salary_min': 250,
      },
    ],
    'bookings': [],
    'favorites': [],
    'notifications': [],
  };
}

final api = GlowlyApi();
