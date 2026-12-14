import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/app_appearance.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.locale,
    required this.onLocaleChanged,
    required this.appearance,
    required this.onAppearanceChanged,
  });

  final Locale locale;
  final ValueChanged<Locale> onLocaleChanged;
  final AppAppearance appearance;
  final ValueChanged<AppAppearance> onAppearanceChanged;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isSendingReset = false;

  bool get _isEnglish => widget.locale.languageCode == 'en';

  static const _accentColors = <Color>[
    Color(0xFF168C83),
    Color(0xFF4778C7),
    Color(0xFFD88A1B),
    Color(0xFF8061C7),
    Color(0xFFD45A78),
  ];
  static const _backgroundColors = <Color>[
    Color(0xFFF5F8FA),
    Color(0xFFFFFFFF),
    Color(0xFF172B3A),
    Color(0xFF111318),
  ];
  static const _foregroundColors = <Color>[
    Color(0xFF193243),
    Color(0xFF344054),
    Color(0xFFEAF0F4),
    Color(0xFFFFFFFF),
  ];

  static const _themePresets = <String, Color>{
    'Medad': Color(0xFF168C83),
    'Ocean': Color(0xFF4778C7),
    'Forest': Color(0xFF43865A),
    'Violet': Color(0xFF8061C7),
  };

  void _updateAppearance(AppAppearance appearance) {
    widget.onAppearanceChanged(appearance);
  }

  Widget _buildAppearanceSection() {
    final appearance = widget.appearance;
    final selectedPreset = _themePresets.containsKey(appearance.themePreset)
        ? appearance.themePreset
        : 'Custom';

    return _SettingsSection(
      title: _isEnglish ? 'Appearance' : 'المظهر',
      subtitle: _isEnglish
          ? 'Choose the colors and visual style of the app.'
          : 'اختر وضع الألوان والتنسيق المرئي للتطبيق.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _isEnglish ? 'Color mode' : 'وضع الألوان',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            _isEnglish
                ? 'Use light or dark colors, or follow your system setting.'
                : 'استخدم الوضع الفاتح أو الداكن أو اتبع إعداد الجهاز.',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _themeModeChip(ThemeMode.light, _isEnglish ? 'Light' : 'فاتح'),
              _themeModeChip(ThemeMode.dark, _isEnglish ? 'Dark' : 'داكن'),
              _themeModeChip(ThemeMode.system, _isEnglish ? 'System' : 'تلقائي'),
            ],
          ),
          const Divider(height: 28),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isEnglish ? 'Theme preset' : 'القالب',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      _isEnglish
                          ? 'Start with a preset, then adjust its colors.'
                          : 'اختر قالبًا ثم خصص ألوانه.',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              DropdownButton<String>(
                value: selectedPreset,
                items: [
                  for (final preset in _themePresets.entries)
                    DropdownMenuItem(
                      value: preset.key,
                      child: Text(preset.key),
                    ),
                  DropdownMenuItem(
                    value: 'Custom',
                    child: Text(_isEnglish ? 'Custom' : 'مخصص'),
                  ),
                ],
                onChanged: (preset) {
                  if (preset == null) return;
                  if (preset == 'Custom') {
                    _updateAppearance(appearance.copyWith(themePreset: preset));
                    return;
                  }
                  _updateAppearance(
                    appearance.copyWith(
                      themePreset: preset,
                      accentColor: _themePresets[preset],
                    ),
                  );
                },
              ),
            ],
          ),
          const Divider(height: 28),
          Text(
            _isEnglish ? 'Accent color' : 'لون التمييز',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          Text(
            _isEnglish
                ? 'Used for highlights and selected controls.'
                : 'يستخدم للتحديد والأزرار النشطة.',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12),
          ),
          const SizedBox(height: 12),
          _colorSwatches(
            colors: _accentColors,
            selected: appearance.accentColor,
            onSelected: (color) => _updateAppearance(
              appearance.copyWith(accentColor: color, themePreset: 'Custom'),
            ),
          ),
          const Divider(height: 28),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: EdgeInsets.zero,
            title: Text(_isEnglish ? 'Advanced colors' : 'ألوان متقدمة'),
            subtitle: Text(
              _isEnglish
                  ? 'Set the app background and main text color.'
                  : 'خصص خلفية التطبيق ولون النص الأساسي.',
            ),
            children: [
              _buildColorSetting(
                title: _isEnglish ? 'Background' : 'الخلفية',
                description: _isEnglish
                    ? 'Color behind the app content.'
                    : 'اللون خلف محتوى التطبيق.',
                colors: _backgroundColors,
                selected: appearance.backgroundColor ??
                    Theme.of(context).scaffoldBackgroundColor,
                defaultColor: Theme.of(context).scaffoldBackgroundColor,
                onSelected: (color) => _updateAppearance(
                  appearance.copyWith(backgroundColor: color),
                ),
                onReset: () => _updateAppearance(
                  appearance.copyWith(resetBackgroundColor: true),
                ),
              ),
              const SizedBox(height: 12),
              _buildColorSetting(
                title: _isEnglish ? 'Foreground' : 'لون النص',
                description: _isEnglish
                    ? 'Main text color.'
                    : 'لون النص الأساسي.',
                colors: _foregroundColors,
                selected: appearance.foregroundColor ??
                    Theme.of(context).colorScheme.onSurface,
                defaultColor: Theme.of(context).colorScheme.onSurface,
                onSelected: (color) => _updateAppearance(
                  appearance.copyWith(foregroundColor: color),
                ),
                onReset: () => _updateAppearance(
                  appearance.copyWith(resetForegroundColor: true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _themeModeChip(ThemeMode mode, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: widget.appearance.themeMode == mode,
      onSelected: (selected) {
        if (selected) {
          _updateAppearance(widget.appearance.copyWith(themeMode: mode));
        }
      },
    );
  }

  Widget _buildColorSetting({
    required String title,
    required String description,
    required List<Color> colors,
    required Color? selected,
    required Color defaultColor,
    required ValueChanged<Color> onSelected,
    required VoidCallback onReset,
  }) {
    final effectiveColor = selected ?? defaultColor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(
                    description,
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12),
                  ),
                ],
              ),
            ),
            Text(_hexColor(effectiveColor)),
            IconButton(
              tooltip: _isEnglish ? 'Reset' : 'إعادة الضبط',
              onPressed: onReset,
              icon: const Icon(Icons.restart_alt_rounded),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _colorSwatches(
          colors: colors,
          selected: selected,
          onSelected: onSelected,
        ),
      ],
    );
  }

  Widget _colorSwatches({
    required List<Color> colors,
    required Color? selected,
    required ValueChanged<Color> onSelected,
  }) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final color in colors)
          Tooltip(
            message: _hexColor(color),
            child: InkWell(
              onTap: () => onSelected(color),
              customBorder: const CircleBorder(),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected == color
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.outlineVariant,
                    width: selected == color ? 3 : 1,
                  ),
                ),
                child: selected == color
                    ? Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: color.computeLuminance() > .5
                            ? Colors.black
                            : Colors.white,
                      )
                    : null,
              ),
            ),
          ),
      ],
    );
  }

  String _hexColor(Color color) =>
      '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';

  Future<void> _sendPasswordReset() async {
    final email = FirebaseAuth.instance.currentUser?.email;
    if (email == null || email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEnglish
                ? 'There is no email address linked to this account.'
                : 'لا يوجد بريد إلكتروني مرتبط بالحساب.',
          ),
        ),
      );
      return;
    }

    setState(() => _isSendingReset = true);
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEnglish
                ? 'Password reset link sent to $email.'
                : 'أرسلنا رابط إعادة تعيين كلمة المرور إلى $email',
          ),
        ),
      );
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      final message = error.code == 'too-many-requests'
          ? (_isEnglish ? 'Please try again shortly.' : 'حاول مجددًا بعد قليل.')
          : (_isEnglish
              ? 'Could not send the reset link. Check your connection and try again.'
              : 'تعذر إرسال رابط إعادة التعيين. تحقق من الاتصال وحاول مجددًا.');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red.shade700),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEnglish
                ? 'An unexpected error occurred. Please try again.'
                : 'حدث خطأ غير متوقع. حاول مجددًا.',
          ),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSendingReset = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email?.trim();
    final displayName = user?.displayName?.trim();
    final accountName = displayName?.isNotEmpty == true
        ? displayName!
        : (_isEnglish ? 'System administrator' : 'مشرف النظام');

    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth < 600 ? 16.0 : 32.0;
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                28,
                horizontalPadding,
                36,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isEnglish ? 'Settings' : 'الإعدادات',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _isEnglish
                            ? 'Manage your administrator account and sign-in security.'
                            : 'إدارة حساب المشرف وأمان تسجيل الدخول.',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _buildAppearanceSection(),
                      const SizedBox(height: 18),
                      _SettingsSection(
                        title: _isEnglish ? 'Administrator account' : 'حساب المشرف',
                        subtitle: _isEnglish
                            ? 'Details for the account currently signed in'
                            : 'بيانات الحساب المستخدم حاليًا',
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 28,
                              backgroundColor: const Color(0xFFE5F4F1),
                              child: const Icon(
                                Icons.admin_panel_settings_outlined,
                                color: Color(0xFF168C83),
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    accountName,
                                    style: TextStyle(
                                      color: Theme.of(context).colorScheme.onSurface,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    email?.isNotEmpty == true
                                        ? email!
                                        : (_isEnglish ? 'No email address' : 'لا يوجد بريد إلكتروني'),
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(
                                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                _isEnglish ? 'Admin' : 'مشرف',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      _SettingsSection(
                        title: _isEnglish ? 'Security' : 'الأمان',
                        subtitle: _isEnglish
                            ? 'Keep your account secure'
                            : 'حافظ على أمان حسابك',
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0ECFA),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.lock_reset_outlined,
                              color: Color(0xFF8061C7),
                            ),
                          ),
                          title: Text(
                            _isEnglish ? 'Reset password' : 'إعادة تعيين كلمة المرور',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            _isEnglish
                                ? 'Send a reset link to the account email address.'
                                : 'إرسال رابط إعادة التعيين إلى بريد الحساب.',
                          ),
                          trailing: _isSendingReset
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.chevron_left_rounded),
                          onTap: _isSendingReset ? null : _sendPasswordReset,
                        ),
                      ),
                      const SizedBox(height: 18),
                      _SettingsSection(
                        title: _isEnglish ? 'Language' : 'اللغة',
                        subtitle: _isEnglish
                            ? 'Dashboard display settings'
                            : 'إعدادات عرض لوحة التحكم',
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            Icons.translate_rounded,
                            color: Color(0xFF4778C7),
                          ),
                          title: Text(
                            _isEnglish ? 'Interface language' : 'لغة الواجهة',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(_isEnglish ? 'English' : 'العربية'),
                          trailing: DropdownButton<Locale>(
                            value: widget.locale,
                            underline: const SizedBox.shrink(),
                            items: const [
                              DropdownMenuItem(
                                value: Locale('ar'),
                                child: Text('العربية'),
                              ),
                              DropdownMenuItem(
                                value: Locale('en'),
                                child: Text('English'),
                              ),
                            ],
                            onChanged: (locale) {
                              if (locale != null) widget.onLocaleChanged(locale);
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 12),
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}
