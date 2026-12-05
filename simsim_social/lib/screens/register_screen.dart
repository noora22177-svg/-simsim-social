import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.backendConfigured});
  final bool backendConfigured;
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() { _name.dispose(); _username.dispose(); _phone.dispose(); _password.dispose(); super.dispose(); }

  Future<void> _register() async {
    if (_name.text.trim().isEmpty || _username.text.trim().isEmpty || _phone.text.trim().isEmpty || _password.text.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('أكمل الحقول وتأكد أن كلمة المرور 6 أحرف على الأقل')));
      return;
    }
    if (!widget.backendConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اربط Supabase أولاً لتفعيل إنشاء الحساب')));
      return;
    }
    setState(() => _busy = true);
    try {
      final result = await Supabase.instance.client.auth.signUp(
        phone: _phone.text.trim(),
        password: _password.text,
        data: {'display_name': _name.text.trim(), 'username': _username.text.trim()},
      );
      if (!mounted) return;
      final message = result.session == null ? 'تم إرسال رمز التحقق إلى رقمك' : 'تم إنشاء الحساب بنجاح';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      Navigator.pop(context);
    } on AuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر إنشاء الحساب. حاول مرة أخرى')));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(title: const Text('إنشاء حساب جديد'), backgroundColor: Colors.transparent),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        const SizedBox(height: 12),
        const Text('انضم إلى سمسم', textAlign: TextAlign.center, style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
        const SizedBox(height: 26),
        _field(_name, 'الاسم الكامل', Icons.person_outline),
        const SizedBox(height: 14),
        _field(_username, 'اسم المستخدم', Icons.alternate_email),
        const SizedBox(height: 14),
        _field(_phone, 'رقم الهاتف مع مفتاح الدولة', Icons.phone_android, phone: true),
        const SizedBox(height: 14),
        _field(_password, 'كلمة المرور (6 أحرف على الأقل)', Icons.lock_outline, obscure: true),
        const SizedBox(height: 26),
        SizedBox(height: 54, child: DecoratedBox(
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [simsimPink, simsimPurple]), borderRadius: BorderRadius.circular(16)),
          child: ElevatedButton(onPressed: _busy ? null : _register, style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent), child: _busy ? const CircularProgressIndicator() : const Text('إنشاء الحساب', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17))),
        )),
      ]),
    ),
  );

  Widget _field(TextEditingController c, String hint, IconData icon, {bool phone = false, bool obscure = false}) => TextField(
    controller: c, keyboardType: phone ? TextInputType.phone : TextInputType.text, obscureText: obscure,
    textDirection: phone ? TextDirection.ltr : TextDirection.rtl,
    decoration: InputDecoration(hintText: hint, prefixIcon: Icon(icon)),
  );
}
