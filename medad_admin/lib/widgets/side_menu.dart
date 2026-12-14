import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class SideMenu extends StatelessWidget {
  const SideMenu({
    super.key,
    required this.selectedIndex,
    required this.onItemSelected,
    this.isCollapsed = false,
    this.onToggleCollapse,
    this.showCollapseButton = true,
  });

  final int selectedIndex;
  final void Function(int, {String? filter}) onItemSelected;
  final bool isCollapsed;
  final VoidCallback? onToggleCollapse;
  final bool showCollapseButton;

  @override
  Widget build(BuildContext context) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeInOut,
      width: isCollapsed ? 76 : 280,
      color: const Color(0xFF172B3A),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(isCollapsed ? 10 : 22, 20, isCollapsed ? 10 : 22, 22),
            child: Row(
              mainAxisAlignment: isCollapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
              children: [
                if (!isCollapsed) ...[
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFF168C83),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(Icons.storefront_rounded, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('مداد', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(isEnglish ? 'Admin panel' : 'لوحة الإدارة', style: TextStyle(color: Color(0xFFACBAC4), fontSize: 11)),
                  ],
                ),
                ],
                if (!isCollapsed) const Spacer(),
                if (showCollapseButton)
                  IconButton(
                    tooltip: isCollapsed
                        ? (isEnglish ? 'Expand sidebar' : 'فتح القائمة الجانبية')
                        : (isEnglish ? 'Collapse sidebar' : 'طي القائمة الجانبية'),
                    onPressed: onToggleCollapse,
                    icon: Icon(
                      isCollapsed ? Icons.menu_open_rounded : Icons.menu_rounded,
                      color: const Color(0xFFB9C6CE),
                    ),
                  ),
              ],
            ),
          ),
          if (!isCollapsed) Padding(
            padding: EdgeInsets.symmetric(horizontal: 22),
            child: Text(isEnglish ? 'MAIN MENU' : 'القائمة الرئيسية', style: TextStyle(color: Color(0xFF8497A5), fontSize: 11)),
          ),
          if (!isCollapsed) const SizedBox(height: 10),
          _MenuItem(index: 0, selectedIndex: selectedIndex, icon: Icons.space_dashboard_outlined, title: isEnglish ? 'Dashboard' : 'لوحة التحكم', onTap: () => onItemSelected(0)),
          _MenuItem(index: 1, selectedIndex: selectedIndex, icon: Icons.people_alt_outlined, title: isEnglish ? 'Users' : 'المستخدمون', onTap: () => onItemSelected(1)),
          _MenuItem(index: 2, selectedIndex: selectedIndex, icon: Icons.campaign_outlined, title: isEnglish ? 'Ads' : 'الإعلانات', onTap: () => onItemSelected(2)),
          _MenuItem(index: 3, selectedIndex: selectedIndex, icon: Icons.settings_outlined, title: isEnglish ? 'Settings' : 'الإعدادات', onTap: () => onItemSelected(3)),
          const Spacer(),
          const Divider(color: Color(0xFF314552), height: 1),
          if (isCollapsed)
            IconButton(
              tooltip: isEnglish ? 'Sign out' : 'تسجيل الخروج',
              onPressed: () => FirebaseAuth.instance.signOut(),
              icon: const Icon(Icons.logout_rounded, color: Color(0xFFB9C6CE), size: 20),
            ),
          if (!isCollapsed) ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 22),
            leading: const Icon(Icons.logout_rounded, color: Color(0xFFB9C6CE), size: 20),
            title: Text(isEnglish ? 'Sign out' : 'تسجيل الخروج', style: const TextStyle(color: Color(0xFFB9C6CE), fontSize: 13)),
            onTap: () => FirebaseAuth.instance.signOut(),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({required this.index, required this.selectedIndex, required this.icon, required this.title, required this.onTap});

  final int index;
  final int selectedIndex;
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final selected = selectedIndex == index;
    return LayoutBuilder(
      builder: (context, constraints) {
        final collapsed = constraints.maxWidth < 120;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          child: Tooltip(
            message: title,
            child: ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              selected: selected,
              selectedTileColor: const Color(0xFF263F4E),
              contentPadding: EdgeInsets.symmetric(horizontal: collapsed ? 8 : 12),
              leading: Icon(icon, color: selected ? const Color(0xFF61C5B8) : const Color(0xFFB9C6CE), size: 20),
              title: collapsed
                  ? null
                  : Text(
                      title,
                      style: TextStyle(
                        color: selected ? Colors.white : const Color(0xFFB9C6CE),
                        fontSize: 13,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
              onTap: onTap,
            ),
          ),
        );
      },
    );
  }
}
