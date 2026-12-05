import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart';
import 'register_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.backendConfigured});
  final bool backendConfigured;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final phone = _phone.text.trim();
    final password = _password.text;
    if (phone.isEmpty || password.isEmpty) {
      _message('أدخل رقم الهاتف وكلمة المرور');
      return;
    }
    if (!widget.backendConfigured) {
      _message('اربط مشروع Supabase أولاً حتى يعمل تسجيل الدخول الحقيقي');
      return;
    }
    setState(() => _busy = true);
    try {
      await Supabase.instance.client.auth.signInWithPassword(
        phone: phone,
        password: password,
      );
      if (mounted) Navigator.pushReplacementNamed(context, '/home');
    } on AuthException catch (e) {
      _message(e.message);
    } catch (_) {
      _message('تعذر تسجيل الدخول. تحقق من الاتصال وحاول مرة أخرى');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value), behavior: SnackBarBehavior.floating));
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(26, 34, 26, 24),
            child: Column(
              children: [
                const SizedBox(height: 34),
                _brand(),
                const SizedBox(height: 42),
                const Text('مرحباً بك في سمسم', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                const Text('سجّل دخولك وتابع ما تحب', style: TextStyle(color: Colors.white60, fontSize: 14)),
                const SizedBox(height: 32),
                TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(hintText: 'رقم الهاتف', prefixIcon: Icon(Icons.phone_android_rounded)),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _password,
                  obscureText: _hidePassword,
                  decoration: InputDecoration(
                    hintText: 'كلمة المرور',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _hidePassword = !_hidePassword),
                      icon: Icon(_hidePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(onPressed: () => _message('ميزة استعادة كلمة المرور تحتاج إعداد مزود الرسائل في Supabase'), child: const Text('نسيت كلمة المرور؟')),
                ),
                const SizedBox(height: 8),
                _gradientButton('تسجيل الدخول', _busy ? null : _login, busy: _busy),
                const SizedBox(height: 26),
                const Row(children: [Expanded(child: Divider(color: Color(0xFF494052))), Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('أو تابع باستخدام', style: TextStyle(color: Colors.white54))), Expanded(child: Divider(color: Color(0xFF494052)))]),
                const SizedBox(height: 18),
                _socialButton(Icons.g_mobiledata_rounded, 'Google'),
                const SizedBox(height: 12),
                _socialButton(Icons.apple, 'Apple'),
                const SizedBox(height: 28),
                Wrap(alignment: WrapAlignment.center, children: [
                  const Text('ليس لديك حساب؟ ', style: TextStyle(color: Colors.white70)),
                  GestureDetector(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RegisterScreen(backendConfigured: widget.backendConfigured))),
                    child: const Text('إنشاء حساب جديد', style: TextStyle(color: Color(0xFFD45BFF), fontWeight: FontWeight.bold)),
                  ),
                ]),
                if (!widget.backendConfigured) ...[
                  const SizedBox(height: 22),
                  const Text('وضع التجهيز: أضف مفاتيح Supabase لتفعيل الحسابات والبيانات الحقيقية', textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 11)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _brand() => Column(children: [
    Container(
      width: 82,
      height: 82,
      decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(colors: [simsimPink, simsimPurple]), boxShadow: [BoxShadow(color: simsimPurple.withOpacity(.35), blurRadius: 28)]),
      child: const Icon(Icons.play_arrow_rounded, size: 56, color: Colors.white),
    ),
    const SizedBox(height: 10),
    const Text('سمسم', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 1)),
    const SizedBox(height: 4),
    const Text('اكتشف .. تواصل .. شارك', style: TextStyle(color: Colors.white54, fontSize: 13)),
  ]);

  Widget _gradientButton(String label, VoidCallback? onTap, {bool busy = false}) => SizedBox(
    width: double.infinity,
    height: 56,
    child: DecoratedBox(
      decoration: BoxDecoration(gradient: const LinearGradient(colors: [simsimPink, simsimPurple]), borderRadius: BorderRadius.circular(18)),
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
        child: busy ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)) : Text(label, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white)),
      ),
    ),
  );

  Widget _socialButton(IconData icon, String label) => SizedBox(
    width: double.infinity,
    height: 52,
    child: OutlinedButton.icon(
      onPressed: () => _message('تسجيل $label يحتاج تفعيل مزود $label في Supabase'),
      icon: Icon(icon, size: 25),
      label: Text('المتابعة بواسطة $label'),
      style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Color(0xFF51465F)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
    ),
  );
}
