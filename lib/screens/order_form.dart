import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../api.dart';
import '../app_state.dart';
import '../config.dart';
import 'success.dart';

class OrderFormScreen extends StatefulWidget {
  const OrderFormScreen({super.key});

  @override
  State<OrderFormScreen> createState() => _OrderFormScreenState();
}

class _OrderFormScreenState extends State<OrderFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _name = TextEditingController();
  final _building = TextEditingController();
  final _address = TextEditingController();
  final _desc = TextEditingController();
  final _amount = TextEditingController();

  final _api = OrderApi();

  /// مفتاح الأوردر — بيفضل نفسه لو الإرسال فشل، عشان إعادة المحاولة
  /// ما تعملش أوردر مكرر على السيرفر.
  String? _clientOrderId;

  double? _lat;
  double? _lng;
  bool _locating = true;
  String? _locationError;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _restore();
    _locate();
  }

  @override
  void dispose() {
    _phone.dispose();
    _name.dispose();
    _building.dispose();
    _address.dispose();
    _desc.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    final pending = prefs.getString('pending_client_order_id');
    if (!mounted) return;
    setState(() {
      _clientOrderId = pending;
      final knownPhone = app.phone;
      if (knownPhone != null && knownPhone.isNotEmpty && _phone.text.isEmpty) {
        _phone.text = knownPhone;
      }
      if (app.name != null && _name.text.isEmpty) _name.text = app.name!;
      if (app.address != null && app.address!.isNotEmpty && _address.text.isEmpty) {
        _address.text = app.address!;
      }
      if (app.building != null && _building.text.isEmpty) _building.text = app.building!;
    });
  }

  Future<void> _locate() async {
    setState(() {
      _locating = true;
      _locationError = null;
    });
    try {
      final serviceOn = await Geolocator.isLocationServiceEnabled();
      if (!serviceOn) {
        if (!mounted) return;
        setState(() {
          _locating = false;
          _locationError = 'خدمة الموقع مقفولة في الموبايل. اكتب العنوان بإيدك، أو افتحها وجرّب تاني.';
        });
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _locating = false;
          _locationError = 'مش هنقدر نحدد عنوانك تلقائيًا. اكتب العنوان بإيدك، أو جرّب تاني بعد ما تسمح بالموقع.';
        });
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 30),
      );

      String? readable;
      try {
        final marks = await placemarkFromCoordinates(pos.latitude, pos.longitude);
        if (marks.isNotEmpty) {
          final p = marks.first;
          final parts = <String>{
            if ((p.street ?? '').trim().isNotEmpty) p.street!.trim(),
            if ((p.subLocality ?? '').trim().isNotEmpty) p.subLocality!.trim(),
            if ((p.locality ?? '').trim().isNotEmpty) p.locality!.trim(),
          };
          if (parts.isNotEmpty) readable = parts.join('، ');
        }
      } catch (_) {
        readable = null;
      }

      if (!mounted) return;
      setState(() {
        _lat = pos.latitude;
        _lng = pos.longitude;
        _locating = false;
        if (readable != null && readable.isNotEmpty && _address.text.trim().isEmpty) {
          _address.text = readable;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _locating = false;
        _locationError = 'معرفناش نجيب موقعك دلوقتي. اكتب العنوان بإيدك، أو جرّب تاني.';
      });
    }
  }

  void _shareApp() {
    final link = kApkUrl.isEmpty
        ? 'اطلب من وصل — تطبيق التوصيل'
        : 'اطلب من وصل — حمّل التطبيق من هنا:\n$kApkUrl';
    Share.share(link);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _submitting = true);
    final prefs = await SharedPreferences.getInstance();

    var cid = _clientOrderId;
    if (cid == null) {
      cid = const Uuid().v4();
      await prefs.setString('pending_client_order_id', cid);
      _clientOrderId = cid;
    }

    final amountText = _amount.text.trim().replaceAll(',', '.');
    try {
      final order = await _api.createOrder(
        clientOrderId: cid,
        phone: _phone.text.trim(),
        name: _name.text.trim().isEmpty ? null : _name.text.trim(),
        buildingNo: _building.text.trim(),
        address: _address.text.trim(),
        lat: _lat,
        lng: _lng,
        amount: double.tryParse(amountText),
        description: _desc.text.trim(),
        token: app.token,
      );

      await prefs.remove('pending_client_order_id');
      await app.rememberOrder(cid, _phone.text.trim());
      _clientOrderId = null;

      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SuccessScreen(order: order, clientOrderId: cid!),
        ),
      );
      if (!mounted) return;
      _name.clear();
      _building.clear();
      _address.clear();
      _desc.clear();
      _amount.clear();
      setState(() {
        _lat = null;
        _lng = null;
      });
      _locate();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: const Color(0xFFB42318)),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('branding/mark-white.png', height: 22),
            const SizedBox(width: 8),
            const Text('وصل'),
          ],
        ),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _shareApp,
            icon: const Icon(Icons.share_outlined),
            tooltip: 'شير التطبيق',
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
          children: [
            _section(
              title: 'بياناتك',
              children: [
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]'))],
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'رقم التليفون',
                    hintText: '01012345678',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: (v) {
                    final digits = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                    if (digits.length < 10) return 'اكتب رقم تليفون صحيح';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _name,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'الاسم (اختياري)',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _section(
              title: 'مكان التوصيل',
              children: [
                _locationBox(),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _building,
                  decoration: const InputDecoration(
                    labelText: 'رقم العمارة',
                    prefixIcon: Icon(Icons.apartment_outlined),
                  ),
                  validator: (v) => (v ?? '').trim().isEmpty ? 'اكتب رقم العمارة' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _address,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'العنوان',
                    hintText: 'الشارع والمنطقة',
                    prefixIcon: const Icon(Icons.place_outlined),
                    suffixIcon: IconButton(
                      onPressed: _locating ? null : _locate,
                      icon: const Icon(Icons.my_location),
                      tooltip: 'حدّد موقعي',
                    ),
                  ),
                  validator: (v) => (v ?? '').trim().isEmpty ? 'اكتب العنوان' : null,
                ),
              ],
            ),
            const SizedBox(height: 14),
            _section(
              title: 'تفاصيل الطلب',
              children: [
                TextFormField(
                  controller: _desc,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'وصف الطلب',
                    hintText: 'مثال: ٢ كيلو طماطم + عيش + علبة لبن',
                    alignLabelWithHint: true,
                  ),
                  validator: (v) => (v ?? '').trim().isEmpty ? 'اكتب تفاصيل الطلب' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                  decoration: const InputDecoration(
                    labelText: 'المبلغ المطلوب في المكان (جنيه)',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                  validator: (v) {
                    final t = (v ?? '').trim().replaceAll(',', '.');
                    if (t.isEmpty) return 'اكتب المبلغ';
                    final n = double.tryParse(t);
                    if (n == null || n < 0) return 'المبلغ مش صحيح';
                    return null;
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 54,
              child: FilledButton(
                onPressed: _submitting ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0F3D33),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: _submitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                      )
                    : const Text('إرسال الطلب',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(height: 10),
            const Center(
              child: Text(
                'مش محتاج تسجيل — ابعت طلبك وخلاص',
                style: TextStyle(color: Color(0xFF667085), fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section({required String title, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECEEEC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0F3D33))),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _locationBox() {
    if (_locating) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFEFF8F5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Row(
          children: [
            SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            SizedBox(width: 10),
            Expanded(child: Text('بحدد موقعك تلقائيًا…', style: TextStyle(fontSize: 14))),
          ],
        ),
      );
    }
    if (_locationError != null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F4F3),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            const Icon(Icons.location_off_outlined, size: 20, color: Color(0xFF98A2B3)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(_locationError!, style: const TextStyle(fontSize: 13, color: Color(0xFF667085))),
            ),
            TextButton(
              onPressed: _locate,
              style: TextButton.styleFrom(foregroundColor: const Color(0xFF667085)),
              child: const Text('جرّب تاني'),
            ),
          ],
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF8F5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline, size: 20, color: Color(0xFF0F6E5C)),
          const SizedBox(width: 10),
          const Expanded(
            child: Text('الموقع اتحدد تلقائيًا', style: TextStyle(fontSize: 14, color: Color(0xFF0F6E5C))),
          ),
          TextButton(onPressed: _locate, child: const Text('تحديث')),
        ],
      ),
    );
  }
}
