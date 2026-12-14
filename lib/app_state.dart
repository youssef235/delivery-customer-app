import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// حالة التطبيق: الجلسة (اختيارية)، الأوردرات اللي اتعملت من الجهاز، والعنوان المحفوظ.
/// مفيش تسجيل = كل حاجة شغالة زي ما هي.
class AppState extends ChangeNotifier {
  String? token;
  Map<String, dynamic>? user;
  List<String> myOrderIds = [];
  bool seenWelcome = false;
  String? savedAddress;
  String? savedBuilding;
  String? lastPhone;
  bool ready = false;

  bool get loggedIn => token != null && user != null;
  String? get phone => (user?['phone'] ?? lastPhone)?.toString();
  String? get name => user?['name']?.toString();
  String? get address => (user?['address_text'] ?? savedAddress)?.toString();
  String? get building => (user?['building_no'] ?? savedBuilding)?.toString();

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    token = p.getString('token');
    final rawUser = p.getString('user');
    if (rawUser != null) {
      try {
        user = Map<String, dynamic>.from(jsonDecode(rawUser) as Map);
      } catch (_) {
        user = null;
      }
    }
    myOrderIds = p.getStringList('my_order_ids') ?? <String>[];
    seenWelcome = p.getBool('seen_welcome') ?? false;
    savedAddress = p.getString('saved_address');
    savedBuilding = p.getString('saved_building');
    lastPhone = p.getString('last_phone');
    ready = true;
    notifyListeners();
  }

  Future<void> markWelcomeSeen() async {
    seenWelcome = true;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool('seen_welcome', true);
  }

  Future<void> setSession(String newToken, Map<String, dynamic> newUser) async {
    token = newToken;
    user = newUser;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString('token', newToken);
    await p.setString('user', jsonEncode(newUser));
    final ph = newUser['phone']?.toString();
    if (ph != null) await p.setString('last_phone', ph);
  }

  Future<void> setUser(Map<String, dynamic> newUser) async {
    user = newUser;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString('user', jsonEncode(newUser));
  }

  Future<void> clearSession() async {
    token = null;
    user = null;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.remove('token');
    await p.remove('user');
  }

  Future<void> rememberOrder(String clientOrderId, String phone) async {
    if (!myOrderIds.contains(clientOrderId)) myOrderIds.insert(0, clientOrderId);
    if (myOrderIds.length > 100) myOrderIds = myOrderIds.sublist(0, 100);
    lastPhone = phone;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setStringList('my_order_ids', myOrderIds);
    await p.setString('last_phone', phone);
  }

  Future<void> saveLocalAddress(String? address, String? building) async {
    savedAddress = address;
    savedBuilding = building;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    if (address == null) {
      await p.remove('saved_address');
    } else {
      await p.setString('saved_address', address);
    }
    if (building == null) {
      await p.remove('saved_building');
    } else {
      await p.setString('saved_building', building);
    }
  }
}

final AppState app = AppState();
