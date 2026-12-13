import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class SideMenu extends StatelessWidget {
  const SideMenu({
    super.key,
    required this.selectedIndex,
    required this.onItemSelected,
  });

  final int selectedIndex;
  final void Function(int, {String? filter}) onItemSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 280,
      color: const Color(0xFF172B3A),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
            child: Row(
              children: [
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
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('مداد', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                    SizedBox(height: 2),
                    Text('لوحة الإدارة', style: TextStyle(color: Color(0xFFACBAC4), fontSize: 11)),
                  ],
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 22),
            child: Text('القائمة الرئيسية', style: TextStyle(color: Color(0xFF8497A5), fontSize: 11)),
          ),
          const SizedBox(height: 10),
          _MenuItem(index: 0, selectedIndex: selectedIndex, icon: Icons.space_dashboard_outlined, title: 'لوحة التحكم', onTap: () => onItemSelected(0)),
          _MenuItem(index: 1, selectedIndex: selectedIndex, icon: Icons.people_alt_outlined, title: 'المستخدمون', onTap: () => onItemSelected(1)),
          _MenuItem(index: 2, selectedIndex: selectedIndex, icon: Icons.campaign_outlined, title: 'الإعلانات', onTap: () => onItemSelected(2)),
          const Spacer(),
          const Divider(color: Color(0xFF314552), height: 1),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 22),
            leading: const Icon(Icons.logout_rounded, color: Color(0xFFB9C6CE), size: 20),
            title: const Text('تسجيل الخروج', style: TextStyle(color: Color(0xFFB9C6CE), fontSize: 13)),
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        selected: selected,
        selectedTileColor: const Color(0xFF263F4E),
        leading: Icon(icon, color: selected ? const Color(0xFF61C5B8) : const Color(0xFFB9C6CE), size: 20),
        title: Text(
          title,
          style: TextStyle(
            color: selected ? Colors.white : const Color(0xFFB9C6CE),
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}
