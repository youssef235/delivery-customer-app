import 'dart:async';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../api.dart';
import '../config.dart';
import '../theme.dart';

class SuccessScreen extends StatefulWidget {
  const SuccessScreen({super.key, required this.order, required this.clientOrderId});

  final Map<String, dynamic> order;
  final String clientOrderId;

  @override
  State<SuccessScreen> createState() => _SuccessScreenState();
}

class _SuccessScreenState extends State<SuccessScreen> {
  final _api = OrderApi();
  late String _status;
  Timer? _timer;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _status = (widget.order['status'] as String?) ?? 'new';
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      final data = await _api.lookup(widget.clientOrderId);
      final next = data['status'] as String?;
      if (next != null && mounted) setState(() => _status = next);
    } catch (_) {
      // الشبكة قطعت — نحاول تاني في الدورة الجاية
    } finally {
      _refreshing = false;
    }
  }

  String get _orderNo {
    final n = widget.order['order_no'];
    return n == null ? '—' : n.toString();
  }

  String get _amount {
    final raw = widget.order['amount_due'];
    final n = raw is num ? raw : double.tryParse('${raw ?? ''}') ?? 0;
    final text = n == n.roundToDouble() ? n.toStringAsFixed(0) : n.toStringAsFixed(2);
    return '$text ج.م';
  }

  void _shareApp() {
    final link = kApkUrl.isEmpty
        ? 'اطلب من وصل — تطبيق التوصيل'
        : 'اطلب من وصل — حمّل التطبيق من هنا:\n$kApkUrl';
    Share.share(link);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تم الإرسال'),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 28),
        children: [
          const Icon(Icons.check_circle, size: 84, color: Color(0xFF0F6E5C)),
          const SizedBox(height: 12),
          const Center(
            child: Text('طلبك وصل', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 6),
          const Center(
            child: Text(
              'هنكلمك على رقمك لو محتاجين أي حاجة',
              style: TextStyle(fontSize: 14, color: Color(0xFF667085)),
            ),
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFECEEEC)),
            ),
            child: Column(
              children: [
                const Text('رقم الأوردر', style: TextStyle(fontSize: 13, color: Color(0xFF667085))),
                const SizedBox(height: 4),
                Text(
                  '#$_orderNo',
                  style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 1),
                ),
                const SizedBox(height: 14),
                const Divider(height: 1),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('المبلغ المطلوب في المكان',
                        style: TextStyle(fontSize: 14, color: Color(0xFF667085))),
                    Text(_amount, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('حالة الطلب', style: TextStyle(fontSize: 14, color: Color(0xFF667085))),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF8F5),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        kStatusLabels[_status] ?? _status,
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700, color: statusColor(_status)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: _shareApp,
              icon: const Icon(Icons.share_outlined),
              label: const Text('شير التطبيق لأي حد',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              style: FilledButton.styleFrom(
                backgroundColor: kBrand,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 52,
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('طلب جديد', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}
