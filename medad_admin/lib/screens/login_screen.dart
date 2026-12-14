import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({
    super.key,
    required this.onLocaleChanged,
  });

  final ValueChanged<Locale> onLocaleChanged;

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final authService = AuthService();
      final userCredential = await authService.signInWithEmailAndPassword(
        _emailController.text.trim(),
        _passwordController.text,
      );

      final userDoc = await authService.getUserData(userCredential.user!.uid);
      final userData = userDoc.data() as Map<String, dynamic>?;
      if (userData == null || userData['role'] != 'admin') {
        await authService.signOut();
        _showMessage('هذا الحساب لا يملك صلاحية دخول لوحة الإدارة.');
        return;
      }

      if (mounted) {
        Navigator.pushReplacementNamed(context, '/');
      }
    } on FirebaseAuthException catch (error) {
      final message = switch (error.code) {
        'invalid-credential' || 'wrong-password' || 'user-not-found' =>
          'البريد الإلكتروني أو كلمة المرور غير صحيحة.',
        'too-many-requests' => 'محاولات كثيرة. حاول مرة أخرى بعد قليل.',
        'network-request-failed' => 'تعذر الاتصال. تحقق من اتصال الإنترنت.',
        _ => 'تعذر تسجيل الدخول. تحقق من بياناتك وحاول مرة أخرى.',
      };
      _showMessage(message);
    } on FirebaseException {
      _showMessage('تعذر تحميل صلاحيات الحساب. حاول مرة أخرى.');
    } catch (_) {
      _showMessage('حدث خطأ غير متوقع أثناء تسجيل الدخول.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    return Scaffold(
      backgroundColor: _LoginColors.background,
      body: Stack(
        children: [
          Positioned(
            top: 12,
            right: 16,
            child: TextButton.icon(
              onPressed: () => widget.onLocaleChanged(
                Locale(isEnglish ? 'ar' : 'en'),
              ),
              icon: const Icon(Icons.language_rounded, size: 18),
              label: Text(isEnglish ? 'العربية' : 'English'),
              style: TextButton.styleFrom(foregroundColor: _LoginColors.teal),
            ),
          ),
          Positioned(
            top: -110,
            left: -90,
            child: _BackgroundOrb(size: 300, color: _LoginColors.mint.withValues(alpha: .25)),
          ),
          Positioned(
            bottom: -150,
            right: -80,
            child: _BackgroundOrb(size: 360, color: _LoginColors.teal.withValues(alpha: .08)),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 820;
                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: isWide ? 36 : 20,
                    vertical: isWide ? 32 : 24,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: isWide ? 1100 : 480),
                      child: SizedBox(
                        width: double.infinity,
                        child: Card(
                          elevation: 14,
                          shadowColor: const Color(0x24132938),
                          color: Colors.white,
                          clipBehavior: Clip.antiAlias,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                          child: isWide
                              ? SizedBox(
                                  height: 620,
                                  child: Row(
                                    children: [
                                      const Expanded(flex: 5, child: _BrandPanel()),
                                      Expanded(
                                        flex: 5,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 54, vertical: 48),
                                          child: _buildLoginForm(compact: false),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
                                  child: _buildLoginForm(compact: true),
                                ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginForm({required bool compact}) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    return Form(
      key: _formKey,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (compact) ...[
            const Center(child: _LoginMark(size: 58)),
            const SizedBox(height: 20),
          ],
          Text(
            isEnglish
                ? (compact ? 'Medad Admin' : 'Welcome back')
                : (compact ? 'لوحة تحكم مداد' : 'مرحبًا بعودتك'),
            textAlign: compact ? TextAlign.center : TextAlign.start,
            style: const TextStyle(
              color: _LoginColors.ink,
              fontSize: 27,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isEnglish
                ? (compact ? 'Sign in to access the admin panel' : 'Enter your account details to continue.')
                : (compact
                    ? 'سجّل الدخول للوصول إلى لوحة الإدارة'
                    : 'أدخل بيانات حسابك للمتابعة إلى مساحة الإدارة.'),
            textAlign: compact ? TextAlign.center : TextAlign.start,
            style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 14, height: 1.6),
          ),
          SizedBox(height: compact ? 30 : 34),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.left,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.username, AutofillHints.email],
            validator: (value) {
              if (value == null || value.trim().isEmpty) return isEnglish ? 'Enter your email address.' : 'أدخل البريد الإلكتروني.';
              if (!value.contains('@')) return isEnglish ? 'Enter a valid email address.' : 'أدخل بريدًا إلكترونيًا صحيحًا.';
              return null;
            },
            decoration: _inputDecoration(
              label: isEnglish ? 'Email address' : 'البريد الإلكتروني',
              hint: 'name@example.com',
              icon: Icons.mail_outline_rounded,
            ),
            onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
          ),
          const SizedBox(height: 18),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.left,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            validator: (value) => value == null || value.isEmpty ? (isEnglish ? 'Enter your password.' : 'أدخل كلمة المرور.') : null,
            onFieldSubmitted: (_) => _login(),
            decoration: _inputDecoration(
              label: isEnglish ? 'Password' : 'كلمة المرور',
              hint: isEnglish ? 'Enter your password' : 'أدخل كلمة المرور',
              icon: Icons.lock_outline_rounded,
            ).copyWith(
              suffixIcon: IconButton(
                tooltip: isEnglish
                    ? (_obscurePassword ? 'Show password' : 'Hide password')
                    : (_obscurePassword ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور'),
                icon: Icon(
                  _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  color: Colors.blueGrey.shade400,
                  size: 20,
                ),
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
          ),
          const SizedBox(height: 28),
          SizedBox(
            height: 54,
            child: FilledButton(
              onPressed: _isLoading ? null : _login,
              style: FilledButton.styleFrom(
                backgroundColor: _LoginColors.teal,
                disabledBackgroundColor: _LoginColors.teal.withValues(alpha: .7),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                    )
                  : Text(isEnglish ? 'Sign in' : 'تسجيل الدخول', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_outline, size: 14, color: Colors.blueGrey.shade400),
              const SizedBox(width: 6),
              Text(isEnglish ? 'Secure access for administrators only' : 'دخول آمن للمسؤولين فقط', style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({required String label, required String hint, required IconData icon}) {
    const enabledBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(14)),
      borderSide: BorderSide(color: Color(0xFFE0E7EB)),
    );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, size: 20, color: Colors.blueGrey.shade400),
      filled: true,
      fillColor: const Color(0xFFFAFBFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      enabledBorder: enabledBorder,
      border: enabledBorder,
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
        borderSide: BorderSide(color: _LoginColors.teal, width: 1.6),
      ),
      errorBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
        borderSide: BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
        borderSide: BorderSide(color: Colors.redAccent, width: 1.6),
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF116D69), Color(0xFF164B59)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(top: -80, left: -80, child: _BackgroundOrb(size: 260, color: Colors.white.withValues(alpha: .05))),
          Positioned(bottom: -100, right: -70, child: _BackgroundOrb(size: 300, color: Colors.white.withValues(alpha: .05))),
          Padding(
            padding: const EdgeInsets.all(48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Row(
                  children: [
                    _LoginMark(size: 50, light: true),
                    SizedBox(width: 14),
                    Text('مداد', style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 58),
                Text(
                  isEnglish ? 'Manage your platform,\nwith clarity.' : 'إدارة منصتك،\nبكل وضوح.',
                  style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800, height: 1.35),
                ),
                const SizedBox(height: 16),
                Text(
                  isEnglish
                      ? 'Manage users, ads, and approval requests in one place.'
                      : 'تابع المستخدمين والإعلانات وطلبات الاعتماد من مكان واحد.',
                  style: TextStyle(color: Colors.white.withValues(alpha: .78), fontSize: 15, height: 1.8),
                ),
                const SizedBox(height: 34),
                _BrandFeature(icon: Icons.people_alt_outlined, label: isEnglish ? 'User management' : 'إدارة المستخدمين'),
                const SizedBox(height: 14),
                _BrandFeature(icon: Icons.campaign_outlined, label: isEnglish ? 'Ad review' : 'مراجعة الإعلانات'),
                const SizedBox(height: 14),
                _BrandFeature(icon: Icons.verified_user_outlined, label: isEnglish ? 'Account approvals' : 'اعتماد الحسابات'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandFeature extends StatelessWidget {
  const _BrandFeature({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF9EE3D7), size: 19),
        const SizedBox(width: 12),
        Text(label, style: TextStyle(color: Colors.white.withValues(alpha: .9), fontSize: 13)),
      ],
    );
  }
}

class _LoginMark extends StatelessWidget {
  const _LoginMark({required this.size, this.light = false});

  final double size;
  final bool light;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: light ? Colors.white.withValues(alpha: .14) : const Color(0xFFE6F5F2),
        borderRadius: BorderRadius.circular(size * .3),
      ),
      child: Icon(
        Icons.admin_panel_settings_rounded,
        size: size * .57,
        color: light ? Colors.white : _LoginColors.teal,
      ),
    );
  }
}

class _BackgroundOrb extends StatelessWidget {
  const _BackgroundOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}

abstract final class _LoginColors {
  static const background = Color(0xFFF3F7F8);
  static const ink = Color(0xFF1C2C37);
  static const teal = Color(0xFF138A80);
  static const mint = Color(0xFF66BFB3);
}
