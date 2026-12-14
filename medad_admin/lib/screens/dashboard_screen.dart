import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/app_appearance.dart';
import '../widgets/side_menu.dart';
import 'ads_screen.dart';
import 'settings_screen.dart';
import 'users_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.onLocaleChanged,
    required this.appearance,
    required this.onAppearanceChanged,
  });

  final ValueChanged<Locale> onLocaleChanged;
  final AppAppearance appearance;
  final ValueChanged<AppAppearance> onAppearanceChanged;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int _selectedIndex = 0;
  String _usersFilter = 'all';
  bool _isSidebarCollapsed = false;

  void _selectNavItem(int index, {String? filter}) {
    setState(() {
      _selectedIndex = index;
      if (filter != null) _usersFilter = filter;
    });
    _scaffoldKey.currentState?.closeDrawer();
  }

  @override
  Widget build(BuildContext context) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    final pages = <Widget>[
      DashboardContent(onNavigate: _selectNavItem),
      UsersScreen(initialFilter: _usersFilter),
      const AdsScreen(),
      SettingsScreen(
        locale: Localizations.localeOf(context),
        onLocaleChanged: widget.onLocaleChanged,
        appearance: widget.appearance,
        onAppearanceChanged: widget.onAppearanceChanged,
      ),
    ];
    final pageTitles = isEnglish
        ? const ['Dashboard', 'Users', 'Ads', 'Settings']
        : const ['لوحة التحكم', 'المستخدمون', 'الإعلانات', 'الإعدادات'];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;
        if (isWide) {
          return Scaffold(
            body: Row(
              children: [
                SideMenu(
                  selectedIndex: _selectedIndex,
                  onItemSelected: _selectNavItem,
                  isCollapsed: _isSidebarCollapsed,
                  onToggleCollapse: () => setState(
                    () => _isSidebarCollapsed = !_isSidebarCollapsed,
                  ),
                ),
                Expanded(child: IndexedStack(index: _selectedIndex, children: pages)),
              ],
            ),
          );
        }

        return Scaffold(
          key: _scaffoldKey,
          appBar: AppBar(
            title: Text(pageTitles[_selectedIndex]),
            centerTitle: false,
            backgroundColor: Theme.of(context).colorScheme.surface,
            foregroundColor: Theme.of(context).colorScheme.onSurface,
            surfaceTintColor: Colors.transparent,
          ),
          drawer: Drawer(
            width: 280,
            child: SafeArea(
              child: SideMenu(
                selectedIndex: _selectedIndex,
                onItemSelected: _selectNavItem,
                showCollapseButton: false,
              ),
            ),
          ),
          body: IndexedStack(index: _selectedIndex, children: pages),
        );
      },
    );
  }
}

typedef NavCallback = void Function(int index, {String? filter});

class DashboardContent extends StatelessWidget {
  const DashboardContent({super.key, required this.onNavigate});

  final NavCallback onNavigate;

  @override
  Widget build(BuildContext context) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('users').snapshots(),
          builder: (context, usersSnapshot) {
            if (usersSnapshot.hasError) {
              return _DashboardMessage(
                icon: Icons.cloud_off_outlined,
                title: isEnglish ? 'Could not load users' : 'تعذر تحميل بيانات المستخدمين',
                description: isEnglish ? 'Check the database connection and permissions, then try again.' : 'تحقق من الاتصال وصلاحيات قاعدة البيانات ثم أعد المحاولة.',
              );
            }
            if (!usersSnapshot.hasData) return const _DashboardLoading();

            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance.collection('ads').snapshots(),
              builder: (context, adsSnapshot) {
                if (adsSnapshot.hasError) {
                  return _DashboardMessage(
                    icon: Icons.cloud_off_outlined,
                    title: isEnglish ? 'Could not load ads' : 'تعذر تحميل بيانات الإعلانات',
                    description: isEnglish ? 'Check the database connection and permissions, then try again.' : 'تحقق من الاتصال وصلاحيات قاعدة البيانات ثم أعد المحاولة.',
                  );
                }
                if (!adsSnapshot.hasData) return const _DashboardLoading();

                final users = usersSnapshot.data!.docs;
                final ads = adsSnapshot.data!.docs;
                final pendingUsers = users.where((doc) {
                  final data = doc.data();
                  final role = data['role'];
                  return (role == 'merchant' || role == 'delivery') &&
                      data['isApproved'] != true && data['status'] != 'rejected';
                }).toList();
                final pendingAds = ads.where((doc) {
                  final data = doc.data();
                  return data['isApproved'] != true && data['status'] != 'inactive';
                }).toList();
                final activeUsers = users.where((doc) => doc.data()['isActive'] != false).length;
                final approvedAds = ads.where((doc) => doc.data()['isApproved'] == true).length;

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final horizontalPadding = constraints.maxWidth < 600 ? 16.0 : 32.0;
                    final recentUsers = [...users]..sort((a, b) {
                        final aDate = _dateOf(a.data()) ?? DateTime(2000);
                        final bDate = _dateOf(b.data()) ?? DateTime(2000);
                        return bDate.compareTo(aDate);
                      });

                    return SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(horizontalPadding, 28, horizontalPadding, 36),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _DashboardHeader(onNavigate: onNavigate),
                          const SizedBox(height: 24),
                          _SectionHeading(
                            title: isEnglish ? 'Overview' : 'نظرة عامة',
                            subtitle: isEnglish ? 'Live summary of platform activity' : 'ملخص مباشر لحركة المنصة',
                            trailing: _LiveBadge(),
                          ),
                          const SizedBox(height: 14),
                          _MetricGrid(
                            metrics: [
                              _MetricData(
                                title: isEnglish ? 'Total users' : 'إجمالي المستخدمين',
                                value: users.length,
                                note: isEnglish ? '$activeUsers active users' : '$activeUsers مستخدم نشط',
                                icon: Icons.groups_2_outlined,
                                color: _DashboardColors.blue,
                                onTap: () => onNavigate(1),
                              ),
                              _MetricData(
                                title: isEnglish ? 'Approval requests' : 'طلبات الاعتماد',
                                value: pendingUsers.length,
                                note: isEnglish ? 'Merchants and couriers to review' : 'تجار ومندوبي توصيل',
                                icon: Icons.verified_user_outlined,
                                color: _DashboardColors.amber,
                                onTap: () => onNavigate(1, filter: 'pending'),
                              ),
                              _MetricData(
                                title: isEnglish ? 'Approved ads' : 'الإعلانات المنشورة',
                                value: approvedAds,
                                note: isEnglish ? 'Out of ${ads.length} ads' : 'من أصل ${ads.length} إعلان',
                                icon: Icons.campaign_outlined,
                                color: _DashboardColors.teal,
                                onTap: () => onNavigate(2),
                              ),
                              _MetricData(
                                title: isEnglish ? 'Ads awaiting review' : 'إعلانات بانتظار المراجعة',
                                value: pendingAds.length,
                                note: isEnglish ? 'Need action' : 'تحتاج إلى إجراء',
                                icon: Icons.pending_actions_outlined,
                                color: _DashboardColors.purple,
                                onTap: () => onNavigate(2),
                              ),
                            ],
                          ),
                          const SizedBox(height: 28),
                          _SectionHeading(
                            title: isEnglish ? 'Platform activity' : 'أداء المنصة',
                            subtitle: isEnglish ? 'User and ad activity over the last 7 days' : 'تسجيلات المستخدمين والإعلانات خلال آخر 7 أيام',
                          ),
                          const SizedBox(height: 14),
                          _ResponsivePanels(
                            children: [
                              _ActivityPanel(users: users, ads: ads),
                              _ReviewPanel(
                                pendingUsers: pendingUsers.length,
                                pendingAds: pendingAds.length,
                                onUsersTap: () => onNavigate(1, filter: 'pending'),
                                onAdsTap: () => onNavigate(2),
                              ),
                            ],
                          ),
                          const SizedBox(height: 28),
                          _SectionHeading(
                            title: isEnglish ? 'Recent users' : 'أحدث المستخدمين',
                            subtitle: isEnglish ? 'Latest accounts registered on the platform' : 'آخر الحسابات المسجلة في المنصة',
                            trailing: TextButton.icon(
                              onPressed: () => onNavigate(1),
                              icon: const Icon(Icons.arrow_back_rounded, size: 18),
                              label: Text(isEnglish ? 'View all' : 'عرض الكل'),
                            ),
                          ),
                          const SizedBox(height: 14),
                          _RecentUsers(users: recentUsers.take(6).toList()),
                        ],
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({required this.onNavigate});
  final NavCallback onNavigate;

  @override
  Widget build(BuildContext context) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 16,
      spacing: 16,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isEnglish ? 'Welcome 👋' : 'مرحبًا بك 👋', style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 14)),
            const SizedBox(height: 4),
            Text(
              isEnglish ? 'Dashboard' : 'لوحة التحكم',
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 28, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        FilledButton.icon(
          onPressed: () => onNavigate(2),
          icon: const Icon(Icons.fact_check_outlined),
          label: Text(isEnglish ? 'Review ads' : 'مراجعة الإعلانات'),
          style: FilledButton.styleFrom(
            backgroundColor: _DashboardColors.teal,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          ),
        ),
      ],
    );
  }
}

class _MetricData {
  const _MetricData({
    required this.title,
    required this.value,
    required this.note,
    required this.icon,
    required this.color,
    required this.onTap,
  });
  final String title;
  final int value;
  final String note;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.metrics});
  final List<_MetricData> metrics;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1100 ? 4 : constraints.maxWidth >= 620 ? 2 : 1;
        const spacing = 14.0;
        final width = (constraints.maxWidth - (spacing * (columns - 1))) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: metrics.map((metric) => SizedBox(width: width, child: _MetricCard(metric: metric))).toList(),
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.metric});
  final _MetricData metric;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: metric.onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          constraints: const BoxConstraints(minHeight: 138),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE8EDF2)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: metric.color.withValues(alpha: .1), borderRadius: BorderRadius.circular(14)),
                child: Icon(metric.icon, color: metric.color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(metric.title, style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 13)),
                    const SizedBox(height: 6),
                    Text('${metric.value}', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
                    Text(metric.note, style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 11)),
                  ],
                ),
              ),
              Icon(Icons.chevron_left_rounded, color: Colors.blueGrey.shade300),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.subtitle, this.trailing});
  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface)),
              const SizedBox(height: 3),
              Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade500)),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _LiveBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: const Color(0xFFE8F6F3), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 7, color: _DashboardColors.teal),
          SizedBox(width: 6),
          Text(isEnglish ? 'LIVE' : 'مباشر', style: const TextStyle(color: _DashboardColors.teal, fontSize: 11, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _ResponsivePanels extends StatelessWidget {
  const _ResponsivePanels({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 760) {
          return Column(children: [for (final child in children) ...[child, const SizedBox(height: 14)]]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: children[0]),
            const SizedBox(width: 14),
            Expanded(flex: 2, child: children[1]),
          ],
        );
      },
    );
  }
}

class _ActivityPanel extends StatelessWidget {
  const _ActivityPanel({required this.users, required this.ads});
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> users;
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> ads;

  @override
  Widget build(BuildContext context) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    final userCounts = _weeklyCounts(users.map((doc) => doc.data()));
    final adCounts = _weeklyCounts(ads.map((doc) => doc.data()));
    final maxCount = [...userCounts, ...adCounts].fold<int>(0, (max, value) => value > max ? value : max);

    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Legend(color: _DashboardColors.blue, label: isEnglish ? 'Users' : 'مستخدمون'),
              const SizedBox(width: 16),
              _Legend(color: _DashboardColors.teal, label: isEnglish ? 'Ads' : 'إعلانات'),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 210,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: (maxCount + 2).toDouble(),
                gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (_) => FlLine(color: const Color(0xFFEFF2F5), strokeWidth: 1)),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 26, getTitlesWidget: (value, meta) => Text(value.toInt().toString(), style: const TextStyle(fontSize: 10, color: Colors.blueGrey)))),
                  bottomTitles: AxisTitles(sideTitles: SideTitles(
                    showTitles: true,
                    interval: 1,
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index < 0 || index > 6) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(_weekdayLabel(index, isEnglish), style: const TextStyle(fontSize: 10, color: Colors.blueGrey)),
                      );
                    },
                  )),
                ),
                lineTouchData: const LineTouchData(enabled: false),
                lineBarsData: [
                  _line(userCounts, _DashboardColors.blue),
                  _line(adCounts, _DashboardColors.teal),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  LineChartBarData _line(List<int> values, Color color) => LineChartBarData(
        spots: [for (var i = 0; i < values.length; i++) FlSpot(i.toDouble(), values[i].toDouble())],
        isCurved: true,
        color: color,
        barWidth: 3,
        dotData: const FlDotData(show: false),
        belowBarData: BarAreaData(show: true, color: color.withValues(alpha: .08)),
      );
}

class _ReviewPanel extends StatelessWidget {
  const _ReviewPanel({required this.pendingUsers, required this.pendingAds, required this.onUsersTap, required this.onAdsTap});
  final int pendingUsers;
  final int pendingAds;
  final VoidCallback onUsersTap;
  final VoidCallback onAdsTap;

  @override
  Widget build(BuildContext context) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(isEnglish ? 'Review queue' : 'قائمة المراجعة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface)),
          const SizedBox(height: 8),
          Text(isEnglish ? 'Items waiting for your decision' : 'عناصر تنتظر قرارك', style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 12)),
          const SizedBox(height: 12),
          _ReviewItem(icon: Icons.storefront_outlined, label: isEnglish ? 'Merchant and courier approvals' : 'اعتماد التجار والمندوبين', count: pendingUsers, onTap: onUsersTap),
          const Divider(height: 1),
          _ReviewItem(icon: Icons.campaign_outlined, label: isEnglish ? 'New ads' : 'إعلانات جديدة', count: pendingAds, onTap: onAdsTap),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: pendingUsers > 0 ? onUsersTap : onAdsTap,
            icon: const Icon(Icons.arrow_back_rounded, size: 17),
            label: Text(isEnglish ? 'Open review queue' : 'فتح قائمة المراجعة'),
          ),
        ],
      ),
    );
  }
}

class _ReviewItem extends StatelessWidget {
  const _ReviewItem({required this.icon, required this.label, required this.count, required this.onTap});
  final IconData icon;
  final String label;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          children: [
            Icon(icon, color: _DashboardColors.teal, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(label, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface))),
            Container(
              constraints: const BoxConstraints(minWidth: 28),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: count == 0 ? const Color(0xFFF1F4F6) : const Color(0xFFFFF3DD), borderRadius: BorderRadius.circular(20)),
              child: Text('$count', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700, color: count == 0 ? Colors.blueGrey : _DashboardColors.amber, fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentUsers extends StatelessWidget {
  const _RecentUsers({required this.users});
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> users;

  @override
  Widget build(BuildContext context) {
    if (users.isEmpty) {
      final isEnglish = Localizations.localeOf(context).languageCode == 'en';
      return _Panel(child: Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(isEnglish ? 'No users yet' : 'لا يوجد مستخدمون بعد'))));
    }
    return _Panel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < users.length; i++) ...[
            _UserRow(data: users[i].data()),
            if (i != users.length - 1) const Divider(height: 1, indent: 18, endIndent: 18),
          ],
        ],
      ),
    );
  }
}

class _UserRow extends StatelessWidget {
  const _UserRow({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    final role = data['role'] as String? ?? 'customer';
    final name = data['name'] as String? ?? 'مستخدم جديد';
    final phone = data['phone'] as String? ?? '—';
    final roleName = isEnglish
        ? switch (role) {
            'merchant' => 'Merchant',
            'delivery' => 'Courier',
            _ => 'Customer',
          }
        : switch (role) {
            'merchant' => 'تاجر',
            'delivery' => 'مندوب توصيل',
            _ => 'عميل',
          };
    final color = switch (role) {
      'merchant' => _DashboardColors.teal,
      'delivery' => _DashboardColors.amber,
      _ => _DashboardColors.blue,
    };
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 3),
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: .1),
        child: Icon(role == 'merchant' ? Icons.storefront_outlined : role == 'delivery' ? Icons.delivery_dining : Icons.person_outline, color: color, size: 20),
      ),
      title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      subtitle: Text(phone, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(color: color.withValues(alpha: .1), borderRadius: BorderRadius.circular(16)),
        child: Text(roleName, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurface)),
        ],
      );
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.padding = const EdgeInsets.all(18)});
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE8EDF2)),
        ),
        child: child,
      );
}

class _DashboardLoading extends StatelessWidget {
  const _DashboardLoading();
  @override
  Widget build(BuildContext context) => const Center(child: CircularProgressIndicator(color: _DashboardColors.teal));
}

class _DashboardMessage extends StatelessWidget {
  const _DashboardMessage({required this.icon, required this.title, required this.description});
  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 42, color: Colors.blueGrey.shade300),
              const SizedBox(height: 14),
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(description, textAlign: TextAlign.center, style: TextStyle(color: Colors.blueGrey.shade500)),
            ],
          ),
        ),
      );
}

List<int> _weeklyCounts(Iterable<Map<String, dynamic>> documents) {
  final today = DateTime.now();
  final start = DateTime(today.year, today.month, today.day).subtract(const Duration(days: 6));
  final counts = List<int>.filled(7, 0);
  for (final data in documents) {
    final createdAt = _dateOf(data);
    if (createdAt == null) continue;
    final day = DateTime(createdAt.year, createdAt.month, createdAt.day);
    final index = day.difference(start).inDays;
    if (index >= 0 && index < 7) counts[index]++;
  }
  return counts;
}

DateTime? _dateOf(Map<String, dynamic> data) {
  final value = data['createdAt'];
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}

String _weekdayLabel(int index, bool isEnglish) {
  final day = DateTime.now().subtract(Duration(days: 6 - index)).weekday;
  return isEnglish
      ? const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][day - 1]
      : const ['اثن', 'ثلا', 'أرب', 'خمي', 'جمع', 'سبت', 'أحد'][day - 1];
}

abstract final class _DashboardColors {
  static const teal = Color(0xFF168C83);
  static const blue = Color(0xFF4778C7);
  static const amber = Color(0xFFD88A1B);
  static const purple = Color(0xFF8061C7);
}
