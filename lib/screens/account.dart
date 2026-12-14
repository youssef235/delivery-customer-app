import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../api.dart';
import '../app_state.dart';
import '../config.dart';
import '../theme.dart';
import 'auth_sheet.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _api = OrderApi();
  bool _busy = false;

  Future<void> _editAddress() async {
    final addressCtrl = TextEditingController(text: app.address ?? '');
    final buildingCtrl = TextEditingController(text: app.building ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('العنوان المحفوظ', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: addressCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'العنوان'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: buildingCtrl,
              decoration: const InputDecoration(labelText: 'رقم العمارة'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: kBrand),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (saved != true) return;

    final address = addressCtrl.text.trim();
    final building = buildingCtrl.text.trim();
    setState(() => _busy = true);
    try {
      if (app.loggedIn) {
        final res = await _api.updateProfile(
          app.token!,
          address: address,
          buildingNo: building,
        );
        await app.setUser(Map<String, dynamic>.from(res['user'] as Map));
      } else {
        await app.saveLocalAddress(address.isEmpty ? null : address, building.isEmpty ? null : building);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('العنوان اتحفظ')));
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message), backgroundColor: const Color(0xFFB42318)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logout() async {
    setState(() => _busy = true);
    try {
      if (app.token != null) await _api.logout(app.token!);
    } catch (_) {
      // حتى لو السيرفر مش متاح، بنطلع من الحساب على الجهاز
    }
    await app.clearSession();
    if (!mounted) return;
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final name = app.name;
    final phone = app.phone;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('branding/mark-white.png', height: 20),
            const SizedBox(width: 8),
            const Text('حسابي'),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: cardDecoration(),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: Color(0xFFEFF4F2), shape: BoxShape.circle),
                  child: Text(
                    (name != null && name.isNotEmpty)
                        ? name.characters.first
                        : (app.loggedIn ? 'و' : 'ض'),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kBrand),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        app.loggedIn ? (name ?? 'حسابك') : 'بتطلب كضيف',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kInk),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        phone == null || phone.isEmpty ? 'مفيش رقم محفوظ بعد' : _prettyPhone(phone),
                        style: const TextStyle(fontSize: 13.5, color: kMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (!app.loggedIn)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: cardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('الحساب اختياري',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kInk)),
                  const SizedBox(height: 6),
                  const Text(
                    'ممكن تطلب عادي من غير تسجيل. لو سجّلت برقمك، هتشوف كل أوردراتك — القديمة والجديدة — من أي موبايل.',
                    style: TextStyle(fontSize: 13, color: kMuted, height: 1.6),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: FilledButton(
                            onPressed: _busy
                                ? null
                                : () async {
                                    await showAuthSheet(context, register: true);
                                    if (mounted) setState(() {});
                                  },
                            style: FilledButton.styleFrom(
                              backgroundColor: kBrand,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text('تسجيل سريع',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: OutlinedButton(
                            onPressed: _busy
                                ? null
                                : () async {
                                    await showAuthSheet(context, register: false);
                                    if (mounted) setState(() {});
                                  },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: kBrand,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text('عندي حساب', style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: cardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('العنوان المحفوظ',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kInk)),
                const SizedBox(height: 6),
                Text(
                  (app.address == null || app.address!.isEmpty)
                      ? 'مفيش عنوان محفوظ — تقدر تحفظه عشان الطلبات الجاية تبقى أسرع.'
                      : '${app.address}${(app.building != null && app.building!.isNotEmpty) ? ' — عمارة ${app.building}' : ''}',
                  style: const TextStyle(fontSize: 13.5, color: kMuted, height: 1.6),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: _busy ? null : _editAddress,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('تعديل'),
                    style: TextButton.styleFrom(foregroundColor: kBrand),
                  ),
                ),
              ],
            ),
          ),
          if (app.loggedIn) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: _busy ? null : _logout,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFB42318),
                  side: const BorderSide(color: Color(0xFFF3D6D3)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('تسجيل الخروج', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: cardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('شارك التطبيق',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kInk)),
                const SizedBox(height: 6),
                const Text(
                  'ابعت اللينك لأي حد محتاج توصيل — التطبيق بسيط ومجاني.',
                  style: TextStyle(fontSize: 13, color: kMuted, height: 1.6),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () => Share.share(kApkUrl.isEmpty
                        ? 'اطلب من وصل — تطبيق التوصيل'
                        : 'اطلب من وصل — حمّل التطبيق من هنا:\n$kApkUrl'),
                    icon: const Icon(Icons.share_outlined, size: 18),
                    label: const Text('شير التطبيق'),
                    style: TextButton.styleFrom(foregroundColor: kBrand),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Center(
            child: Text('وصل — طلبك يوصلك في مكانه',
                style: TextStyle(fontSize: 12, color: Color(0xFF98A2B3))),
          ),
        ],
      ),
    );
  }

  String _prettyPhone(String p) {
    final d = p.replaceAll(RegExp(r'[^0-9]'), '');
    if (d.startsWith('20') && d.length == 12) return '0${d.substring(2)}';
    return d;
  }
}
