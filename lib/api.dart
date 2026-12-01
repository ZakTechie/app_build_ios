import 'dart:convert';
import 'dart:math';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// ====== عنوان السيرفر (لازم يكون متاح من النت عشان الدكاترة يسجّلوا من الداتا/واي فاي بتاعهم) ======
const String kBaseUrl = 'http://41.33.119.19:3000';
const String kAppName = 'SGU Attendance';

class ApiResult {
  final int status;
  final Map<String, dynamic> data;
  ApiResult(this.status, this.data);
  bool get ok => status >= 200 && status < 300;
  String? get error => data['error'] as String?;
}

class Api {
  static String? token;
  static String? name;
  static String deviceId = '';
  static String baseUrl = kBaseUrl; // بيتغيّر من إعدادات التطبيق

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    token = p.getString('token');
    name = p.getString('name');
    baseUrl = kBaseUrl;
    await p.remove('base_url');
    var id = p.getString('device_id');
    if (id == null) {
      final r = Random.secure();
      id = List.generate(32, (_) => r.nextInt(16).toRadixString(16)).join();
      await p.setString('device_id', id);
    }
    deviceId = id;
  }

  /// تنضيف العنوان اللي المستخدم كتبه: يضيف http:// و :3000 لو ناقصين
  static String normalize(String input) {
    var u = input.trim();
    if (u.isEmpty) return kBaseUrl;
    if (!u.startsWith('http://') && !u.startsWith('https://')) u = 'http://$u';
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    final uri = Uri.tryParse(u);
    if (uri != null && !uri.hasPort && uri.scheme == 'http') u = '$u:3000';
    return u;
  }

  static Future<void> setBaseUrl(String input) async {
    baseUrl = normalize(input);
    final p = await SharedPreferences.getInstance();
    await p.setString('base_url', baseUrl);
  }

  static Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'x-device-id': deviceId,
        if (token != null) 'Authorization': 'Bearer $token',
      };

  static Future<ApiResult> _send(Future<http.Response> Function() call) async {
    try {
      final res = await call().timeout(const Duration(seconds: 6));
      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(res.body) as Map<String, dynamic>;
      } catch (_) {}
      return ApiResult(res.statusCode, body);
    } catch (_) {
      return ApiResult(0, {'error': 'network'});
    }
  }

  /// بيرد true لو السيرفر متاح (مش بيفحص مكان الدكتور؛ ده بيتم بالـ GPS)
  static Future<bool> ping() async =>
      (await _send(() => http.get(Uri.parse('$baseUrl/api/ping'), headers: _headers))).ok;

  /// إحداثيات الـ GPS اللي بتتبعت مع كل تسجيل. السيرفر هو اللي بيقرر جوه الجامعة ولا لأ.
  static String _gps(Position p) => jsonEncode({
        'lat': p.latitude,
        'lng': p.longitude,
        'accuracy': p.accuracy,
        'mocked': p.isMocked,
      });

  /// فحص الموقع بدون تسجيل (لعرض حالة النطاق للدكتور)
  static Future<ApiResult> locationCheck(Position p) => _send(() => http.post(
      Uri.parse('$baseUrl/api/location/check'),
      headers: _headers,
      body: _gps(p)));

  /// pos: موقع الدكتور. السيرفر بيطلبه (وبيتأكد إنه جوه الجامعة) في أول ربط للجهاز بس.
  static Future<ApiResult> login(String username, String password,
      [Position? pos]) async {
    final r = await _send(() => http.post(
          Uri.parse('$baseUrl/api/login'),
          headers: _headers,
          body: jsonEncode({
            'username': username.trim(),
            'password': password,
            'device_id': deviceId,
            if (pos != null) ...{
              'lat': pos.latitude,
              'lng': pos.longitude,
              'accuracy': pos.accuracy,
              'mocked': pos.isMocked,
            },
          }),
        ));
    if (r.ok) {
      token = r.data['token'] as String;
      name = r.data['name'] as String;
      final p = await SharedPreferences.getInstance();
      await p.setString('token', token!);
      await p.setString('name', name!);
    }
    return r;
  }

  static Future<ApiResult> today() =>
      _send(() => http.get(Uri.parse('$baseUrl/api/me/today'), headers: _headers));

  static Future<ApiResult> checkIn(Position p) => _send(() => http.post(
      Uri.parse('$baseUrl/api/check-in'),
      headers: _headers,
      body: _gps(p)));

  static Future<ApiResult> checkOut(Position p) => _send(() => http.post(
      Uri.parse('$baseUrl/api/check-out'),
      headers: _headers,
      body: _gps(p)));

  static Future<void> logout() async {
    token = null;
    name = null;
    final p = await SharedPreferences.getInstance();
    await p.remove('token');
    await p.remove('name');
  }
}
