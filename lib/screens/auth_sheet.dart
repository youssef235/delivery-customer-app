import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api.dart';
import '../app_state.dart';
import '../theme.dart';

Future<bool?> showAuthSheet(BuildContext context, {bool register = false}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: _AuthSheet(register: register),
    ),
  );
}

class _AuthSheet extends StatefulWidget {
  const _AuthSheet({required this.register});
  final bool register;

  @override
  State<_AuthSheet> createState() => _AuthSheetState();
}

class _AuthSheetState extends State<_AuthSheet> {
  final _api = OrderApi();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  late bool _register = widget.register;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _phone.text = app.phone ?? '';
    _name.text = app.name ?? '';
  }

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final phone = _phone.text.trim();
    final password = _password.text;
    if (phone.replaceAll(RegExp(r'[^0-9]'), '').length < 10) {
      setState(() => _error = 'اكتب رقم تليفون صحيح');
      return;
    }
    if (password.length < 6) {
      setState(() => _error = 'كلمة السر 6 حروف أو أرقام على الأقل');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final res = _register
          ? await _api.register(
              phone: phone, password: password, name: _name.text.trim().isEmpty ? null : _name.text.trim())
          : await _api.login(phone: phone, password: password);
      await app.setSession(res['token'] as String, Map<String, dynamic>.from(res['user'] as Map));
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(color: const Color(0xFFE4E7EC), borderRadius: BorderRadius.circular(99)),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _register ? 'تسجيل سريع' : 'تسجيل الدخول',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kInk),
          ),
          const SizedBox(height: 6),
          Text(
            _register
                ? 'برقم تليفونك وكلمة سر. أوردراتك القديمة اللي بعتها بنفس الرقم هتظهر في حسابك.'
                : 'ادخل برقم تليفونك وكلمة السر.',
            style: const TextStyle(fontSize: 13, color: kMuted, height: 1.5),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]'))],
            decoration: const InputDecoration(labelText: 'رقم التليفون', hintText: '01012345678'),
          ),
          if (_register) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'الاسم (اختياري)'),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'كلمة السر'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: const TextStyle(color: Color(0xFFB42318), fontSize: 13)),
          ],
          const SizedBox(height: 16),
          SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: _busy ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: kBrand,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: _busy
                  ? const SizedBox(
                      width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                  : Text(_register ? 'إنشاء الحساب' : 'دخول',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        _register = !_register;
                        _error = null;
                      }),
              style: TextButton.styleFrom(foregroundColor: kMuted),
              child: Text(_register ? 'عندي حساب بالفعل — دخول' : 'معنديش حساب — تسجيل سريع'),
            ),
          ),
        ],
      ),
    );
  }
}
