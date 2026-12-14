import 'package:flutter/material.dart';

import '../app_state.dart';
import '../main.dart';
import '../theme.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBrand,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(flex: 2),
              Center(child: Image.asset('branding/mark-white.png', height: 96)),
              const SizedBox(height: 20),
              const Center(
                child: Text(
                  'وصل',
                  style: TextStyle(
                      fontSize: 40, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 1),
                ),
              ),
              const SizedBox(height: 12),
              const Center(
                child: Text('طلبك يوصلك في مكانه',
                    style: TextStyle(fontSize: 17, color: Color(0xFFD7E3DF))),
              ),
              const SizedBox(height: 28),
              const _Point(icon: Icons.place_outlined, text: 'اكتب طلبك، وموقعك بيتحدد تلقائيًا'),
              const SizedBox(height: 14),
              const _Point(
                  icon: Icons.receipt_long_outlined, text: 'تابع حالة أوردرك من «أوردراتي»'),
              const SizedBox(height: 14),
              const _Point(
                  icon: Icons.payments_outlined,
                  text: 'تعرف المبلغ المطلوب في المكان قبل ما تتحرك'),
              const Spacer(flex: 3),
              SizedBox(
                height: 54,
                child: FilledButton(
                  onPressed: () async {
                    await app.markWelcomeSeen();
                    if (!context.mounted) return;
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const HomeShell()),
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: kBrand,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child:
                      const Text('ابدأ', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(height: 10),
              const Center(
                child: Text('مش محتاج تسجيل — تقدر تسجّل بعدين لو حبيت',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFFB9CCC6))),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: const Color(0x1FFFFFFF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 20, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 15, color: Color(0xFFE7EFEC)))),
      ],
    );
  }
}
