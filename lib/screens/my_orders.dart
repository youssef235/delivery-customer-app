import 'package:flutter/material.dart';

import '../api.dart';
import '../app_state.dart';
import '../theme.dart';
import 'auth_sheet.dart';

class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => MyOrdersScreenState();
}

class MyOrdersScreenState extends State<MyOrdersScreen> {
  final _api = OrderApi();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _orders = [];

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    if (mounted) {
      setState(() {
        _loading = _orders.isEmpty;
        _error = null;
      });
    }
    try {
      List<Map<String, dynamic>> list;
      if (app.loggedIn) {
        final res = await _api.myOrders(app.token!);
        list = (res['orders'] as List).cast<Map<String, dynamic>>();
      } else {
        list = await _api.statuses(app.myOrderIds);
      }
      if (!mounted) return;
      setState(() {
        _orders = list;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('branding/mark-white.png', height: 20),
            const SizedBox(width: 8),
            const Text('أوردراتي'),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
          children: [
            if (!app.loggedIn) _guestBanner(),
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 60),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              _message(_error!, retry: true)
            else if (_orders.isEmpty)
              _message('لسه مبعتتش أي أوردر.\nأول ما تبعت طلب هيظهر هنا مع حالته.')
            else
              ..._orders.map(_orderCard),
          ],
        ),
      ),
    );
  }

  Widget _guestBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF4F2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('الأوردرات اللي بعتها من الموبايل ده',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: kInk)),
          const SizedBox(height: 4),
          const Text(
            'سجّل برقم تليفونك عشان تشوف كل أوردراتك — حتى اللي بعتها قبل ما تسجّل — من أي موبايل.',
            style: TextStyle(fontSize: 13, color: kMuted, height: 1.5),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () async {
                final done = await showAuthSheet(context, register: true);
                if (done == true) refresh();
              },
              style: TextButton.styleFrom(foregroundColor: kBrand),
              child: const Text('تسجيل سريع برقم التليفون'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _message(String text, {bool retry = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 20),
      child: Column(
        children: [
          const Icon(Icons.receipt_long_outlined, size: 44, color: Color(0xFF98A2B3)),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: kMuted, height: 1.6),
          ),
          if (retry) ...[
            const SizedBox(height: 12),
            TextButton(onPressed: refresh, child: const Text('جرّب تاني')),
          ],
        ],
      ),
    );
  }

  Widget _orderCard(Map<String, dynamic> o) {
    final status = (o['status'] ?? 'new').toString();
    final no = o['order_no']?.toString() ?? '—';
    final amount = o['amount_due'];
    final amountText = amount is num
        ? (amount == amount.roundToDouble() ? amount.toStringAsFixed(0) : amount.toStringAsFixed(2))
        : (amount ?? '0').toString();
    final desc = (o['description'] ?? '').toString();
    final created = DateTime.tryParse((o['created_at'] ?? '').toString());

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('#$no', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: statusBg(status),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  kStatusLabels[status] ?? status,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: statusColor(status)),
                ),
              ),
              const Spacer(),
              Text(
                created == null ? '' : _fmtDate(created),
                style: const TextStyle(fontSize: 12, color: kMuted),
              ),
            ],
          ),
          if (desc.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(desc,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, color: kInk, height: 1.5)),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.payments_outlined, size: 16, color: kMuted),
              const SizedBox(width: 6),
              Text('$amountText ج.م',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kBrandSoft)),
            ],
          ),
        ],
      ),
    );
  }

  String _fmtDate(DateTime d) {
    final local = d.toLocal();
    final h = local.hour;
    final ap = h < 12 ? 'ص' : 'م';
    final hh = h % 12 == 0 ? 12 : h % 12;
    final mm = local.minute.toString().padLeft(2, '0');
    return '${local.day}/${local.month} · $hh:$mm $ap';
  }
}
