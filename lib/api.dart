import 'dart:convert';

import 'package:http/http.dart' as http;

import 'config.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

class OrderApi {
  OrderApi({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  Map<String, String> _headers({String? token, bool json = false}) {
    final h = <String, String>{};
    if (json) h['content-type'] = 'application/json';
    if (token != null && token.isNotEmpty) h['authorization'] = 'Bearer $token';
    return h;
  }

  Future<http.Response> _send(Future<http.Response> call, String fallback) async {
    try {
      return await call.timeout(const Duration(seconds: 30));
    } catch (_) {
      throw ApiException(fallback);
    }
  }

  Map<String, dynamic> _decode(http.Response res) {
    try {
      final value = jsonDecode(utf8.decode(res.bodyBytes));
      return value is Map<String, dynamic> ? value : <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  Never _throwFrom(http.Response res, String fallback) {
    final d = _decode(res);
    final err = d['error'];
    throw ApiException(err is String ? err : fallback, statusCode: res.statusCode);
  }

  /* ------------------------------- orders -------------------------------- */

  /// [clientOrderId] هو مفتاح الـidempotency: نفس المفتاح بيرجع نفس الأوردر
  /// لو الشبكة قطعت وأعدنا المحاولة.
  Future<Map<String, dynamic>> createOrder({
    required String clientOrderId,
    required String phone,
    String? name,
    String? buildingNo,
    String? address,
    double? lat,
    double? lng,
    double? amount,
    String? description,
    String? token,
  }) async {
    final body = <String, dynamic>{
      'client_order_id': clientOrderId,
      'customer_phone': phone,
      'customer_name': name,
      'building_no': buildingNo,
      'address_text': address,
      'lat': lat,
      'lng': lng,
      'amount_due': amount ?? 0,
      'description': description,
      'order_type': 'delivery',
    };
    final res = await _send(
      _client.post(Uri.parse('$kApiBaseUrl/api/orders'),
          headers: _headers(token: token, json: true), body: jsonEncode(body)),
      'مش قادر يوصل للسيرفر. اتأكد من النت وجرّب تاني.',
    );
    final d = _decode(res);
    if (res.statusCode == 200 || res.statusCode == 201) {
      return d['order'] as Map<String, dynamic>;
    }
    _throwFrom(res, 'حصل خطأ والسيرفر رفض الطلب.');
  }

  Future<Map<String, dynamic>> lookup(String clientOrderId) async {
    final res = await _send(
      _client.get(Uri.parse(
          '$kApiBaseUrl/api/lookup?client_order_id=${Uri.encodeQueryComponent(clientOrderId)}')),
      'مش قادر يوصل للسيرفر.',
    );
    if (res.statusCode == 200) return _decode(res);
    _throwFrom(res, 'مش لاقي الأوردر.');
  }

  /// حالة الأوردرات اللي اتعملت من الجهاز ده (للضيف).
  Future<List<Map<String, dynamic>>> statuses(List<String> clientOrderIds) async {
    if (clientOrderIds.isEmpty) return [];
    final res = await _send(
      _client.post(Uri.parse('$kApiBaseUrl/api/orders/statuses'),
          headers: _headers(json: true),
          body: jsonEncode({'client_order_ids': clientOrderIds.take(100).toList()})),
      'مش قادر يوصل للسيرفر.',
    );
    if (res.statusCode != 200) _throwFrom(res, 'مش قادر أجيب أوردراتك دلوقتي.');
    final list = _decode(res)['orders'];
    return (list is List ? list : const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  /* -------------------------------- account ------------------------------- */

  Future<Map<String, dynamic>> register({
    required String phone,
    required String password,
    String? name,
  }) async {
    final res = await _send(
      _client.post(Uri.parse('$kApiBaseUrl/api/auth/register'),
          headers: _headers(json: true),
          body: jsonEncode({'customer_phone': phone, 'password': password, 'name': name})),
      'مش قادر يوصل للسيرفر.',
    );
    if (res.statusCode == 201) return _decode(res);
    _throwFrom(res, 'مش قادر أعمل الحساب.');
  }

  Future<Map<String, dynamic>> login({required String phone, required String password}) async {
    final res = await _send(
      _client.post(Uri.parse('$kApiBaseUrl/api/auth/login'),
          headers: _headers(json: true),
          body: jsonEncode({'customer_phone': phone, 'password': password})),
      'مش قادر يوصل للسيرفر.',
    );
    if (res.statusCode == 200) return _decode(res);
    _throwFrom(res, 'مش قادر أسجل دخول.');
  }

  Future<void> logout(String token) async {
    await _send(
      _client.post(Uri.parse('$kApiBaseUrl/api/auth/logout'), headers: _headers(token: token)),
      'مش قادر يوصل للسيرفر.',
    );
  }

  Future<Map<String, dynamic>> myOrders(String token) async {
    final res = await _send(
      _client.get(Uri.parse('$kApiBaseUrl/api/my-orders'), headers: _headers(token: token)),
      'مش قادر يوصل للسيرفر.',
    );
    if (res.statusCode != 200) _throwFrom(res, 'مش قادر أجيب أوردراتك دلوقتي.');
    final list = _decode(res)['orders'];
    return {
      'orders': (list is List ? list : const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList()
    };
  }

  Future<Map<String, dynamic>> updateProfile(
    String token, {
    String? name,
    String? address,
    String? buildingNo,
    double? lat,
    double? lng,
  }) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (address != null) body['address_text'] = address;
    if (buildingNo != null) body['building_no'] = buildingNo;
    if (lat != null) body['lat'] = lat;
    if (lng != null) body['lng'] = lng;
    final res = await _send(
      _client.patch(Uri.parse('$kApiBaseUrl/api/me'),
          headers: _headers(token: token, json: true), body: jsonEncode(body)),
      'مش قادر يوصل للسيرفر.',
    );
    if (res.statusCode == 200) return _decode(res);
    _throwFrom(res, 'مش قادر أحفظ البيانات.');
  }
}
