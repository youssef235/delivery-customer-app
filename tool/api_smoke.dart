import '../lib/api.dart';

Future<void> main() async {
  final api = OrderApi();
  final cid = 'smoke-${DateTime.now().millisecondsSinceEpoch}';

  final order = await api.createOrder(
    clientOrderId: cid,
    phone: '01098765432',
    name: 'اختبار الكود',
    buildingNo: '14',
    address: 'شارع الهرم، الجيزة',
    lat: 30.0131,
    lng: 31.2089,
    amount: 95,
    description: 'اختبار من كود التطبيق نفسه',
  );
  print('created: #${order['order_no']} status=${order['status']} amount=${order['amount_due']}');

  final retry = await api.createOrder(
    clientOrderId: cid,
    phone: '01098765432',
    buildingNo: '14',
    address: 'شارع الهرم، الجيزة',
    amount: 95,
    description: 'اختبار من كود التطبيق نفسه',
  );
  print('retry same client_order_id: #${retry['order_no']} (same order: ${retry['order_no'] == order['order_no']})');

  final look = await api.lookup(cid);
  print('lookup: #${look['order_no']} status=${look['status']}');
}
