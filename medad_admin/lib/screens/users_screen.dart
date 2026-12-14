import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UsersScreen extends StatefulWidget {
  final String initialFilter;

  const UsersScreen({super.key, this.initialFilter = 'all'});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  late String _selectedFilter;
  late final Stream<QuerySnapshot> _usersStream;

  @override
  void initState() {
    super.initState();
    _selectedFilter = widget.initialFilter;
    _usersStream = FirebaseFirestore.instance
        .collection('users')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  @override
  void didUpdateWidget(UsersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialFilter != widget.initialFilter) {
      setState(() => _selectedFilter = widget.initialFilter);
    }
  }

  // ✅ دالة الموافقة على مستخدم
  Future<void> _approveUser(String userId, String userType) async {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'isApproved': true,
        'status': 'active',
        'approvedAt': FieldValue.serverTimestamp(),
      });

      debugPrint('📢 Approving user: $userId as $userType');

      // إنشاء إشعار للمستخدم (نستخدم customer_notifications كإشعار نظام)
      await FirebaseFirestore.instance.collection('customer_notifications').add({
        'customerId': userId,
        'type': 'system',
        'title': 'تمت الموافقة على حسابك ✅',
        'message': 'تمت الموافقة على حسابك كـ ${userType == 'merchant' ? 'تاجر' : 'مندوب'}. يمكنك الآن استخدام جميع المزايا.',
        'isRead': false,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
      });

      debugPrint('✅ Approval notification created for user: $userId');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text(isEnglish
                    ? '${userType == 'merchant' ? 'Merchant' : 'Courier'} approved successfully.'
                    : 'تمت الموافقة على ${userType == 'merchant' ? 'التاجر' : 'المندوب'} بنجاح'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint('❌ Error approving user: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEnglish ? 'Error: ${e.toString()}' : 'حدث خطأ: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // ✅ دالة رفض المستخدم (تعطيل الحساب)
  Future<void> _rejectUser(String userId, String userType) async {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isEnglish ? 'Reject request' : 'رفض الطلب'),
        content: Text(
          isEnglish
              ? 'Are you sure you want to reject this ${userType == 'merchant' ? 'merchant' : 'courier'} request? The account will be disabled.'
              : 'هل أنت متأكد من رفض ${userType == 'merchant' ? 'طلب التاجر' : 'طلب المندوب'}؟ سيتم تعطيل الحساب.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(isEnglish ? 'Cancel' : 'إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(isEnglish ? 'Reject' : 'رفض', style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'status': 'rejected',
        'isApproved': false,
        'rejectedAt': FieldValue.serverTimestamp(),
      });

      debugPrint('📢 Rejecting user: $userId as $userType');

      // إنشاء إشعار للمستخدم
      await FirebaseFirestore.instance.collection('customer_notifications').add({
        'customerId': userId,
        'type': 'system',
        'title': 'لم يتم قبول طلبك ❌',
        'message': 'لم يتم قبول طلبك كـ ${userType == 'merchant' ? 'تاجر' : 'مندوب'}. يرجى التواصل مع الدعم الفني.',
        'isRead': false,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
      });

      debugPrint('✅ Rejection notification created for user: $userId');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEnglish
                ? '${userType == 'merchant' ? 'Merchant' : 'Courier'} request rejected.'
                : 'تم رفض طلب ${userType == 'merchant' ? 'التاجر' : 'المندوب'}'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      debugPrint('❌ Error rejecting user: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEnglish ? 'Error: ${e.toString()}' : 'حدث خطأ: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // ✅ دالة تعطيل/تفعيل المستخدم
  Future<void> _toggleUserStatus(String userId, bool currentStatus) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'isActive': !currentStatus,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(currentStatus ? 'تم تعطيل المستخدم' : 'تم تفعيل المستخدم'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ: ${e.toString()}'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isEnglish ? 'User management' : 'إدارة المستخدمين',
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          // ✅ شريط الفلترة
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(12),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Text(isEnglish ? 'Filter:' : 'فلترة:', style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(width: 8),
                  _buildFilterChip(isEnglish ? 'All' : 'الكل', 'all'),
                  const SizedBox(width: 4),
                  _buildFilterChip(isEnglish ? 'Pending approval' : 'بانتظار الموافقة', 'pending'),
                  const SizedBox(width: 4),
                  _buildFilterChip(isEnglish ? 'Merchants' : 'التجار', 'merchants'),
                  const SizedBox(width: 4),
                  _buildFilterChip(isEnglish ? 'Couriers' : 'المندوبين', 'delivery'),
                  const SizedBox(width: 4),
                  _buildFilterChip(isEnglish ? 'Customers' : 'العملاء', 'customers'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // ✅ جدول المستخدمين
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _usersStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('خطأ: ${snapshot.error}'));
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                var users = snapshot.data!.docs.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  return {'id': doc.id, ...data};
                }).toList();
                final allUsers = users;

                // تطبيق الفلتر
                users = users.where((user) {
                  switch (_selectedFilter) {
                    case 'pending':
                      return _needsApproval(user);
                    case 'merchants':
                      return user['role'] == 'merchant';
                    case 'delivery':
                      return user['role'] == 'delivery';
                    case 'customers':
                      return user['role'] == 'customer';
                    default:
                      return true;
                  }
                }).toList();

                if (users.isEmpty) {
                  return Column(
                    children: [
                      _buildUserTypeCards(allUsers),
                      Expanded(
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.people_outline, size: 64, color: Colors.grey[400]),
                              const SizedBox(height: 16),
                              Text(
                                _selectedFilter == 'pending'
                              ? (isEnglish ? 'No users awaiting approval' : 'لا يوجد مستخدمين بانتظار الموافقة')
                              : (isEnglish ? 'No users to display' : 'لا يوجد مستخدمين'),
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                }

                return ListView.builder(
                  itemCount: users.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) return _buildUserTypeCards(allUsers);

                    final user = users[index - 1];
                    final role = user['role'];
                    final isApproved = user['isApproved'] ?? false;
                    final isActive = user['isActive'] ?? true;
                    final needsApproval =
                        (role == 'merchant' || role == 'delivery') && !isApproved;
                    final isRejected = user['status'] == 'rejected';

                    Color roleColor;
                    IconData roleIcon;
                    String roleText;

                    switch (role) {
                      case 'merchant':
                        roleText = isEnglish ? 'Merchant' : 'تاجر';
                        roleColor = Colors.green;
                        roleIcon = Icons.store;
                        break;
                      case 'delivery':
                        roleText = isEnglish ? 'Courier' : 'مندوب';
                        roleColor = Colors.orange;
                        roleIcon = Icons.delivery_dining;
                        break;
                      default:
                        roleText = isEnglish ? 'Customer' : 'عميل';
                        roleColor = Colors.blue;
                        roleIcon = Icons.person;
                    }

                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: roleColor.withOpacity(0.2),
                          child: Icon(roleIcon, color: roleColor),
                        ),
                        title: Text(user['name'] ?? (isEnglish ? 'Incomplete profile' : 'غير مكتمل')),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user['phone'] ?? ''),
                            Text(
                              roleText,
                              style: TextStyle(fontSize: 12, color: roleColor),
                            ),
                            if (needsApproval)
                              Text(
                                isEnglish ? 'Awaiting approval' : 'بانتظار الموافقة',
                                style: TextStyle(color: Colors.orange, fontSize: 12),
                              ),
                            if (isRejected)
                              Text(
                                isEnglish ? 'Rejected' : 'تم الرفض',
                                style: TextStyle(color: Colors.red, fontSize: 12),
                              ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // ✅ أزرار الموافقة والرفض للتجار والمندوبين
                            if (needsApproval) ...[
                              IconButton(
                                icon: const Icon(Icons.check_circle, color: Colors.green),
                                onPressed: () => _approveUser(user['id'], role),
                                tooltip: isEnglish ? 'Approve' : 'موافقة',
                              ),
                              IconButton(
                                icon: const Icon(Icons.cancel, color: Colors.red),
                                onPressed: () => _rejectUser(user['id'], role),
                                tooltip: isEnglish ? 'Reject' : 'رفض',
                              ),
                            ],
                            // زر تعطيل/تفعيل للجميع
                            if (!needsApproval)
                              IconButton(
                                icon: Icon(
                                  isActive ? Icons.block : Icons.play_circle,
                                  color: isActive ? Colors.orange : Colors.green,
                                ),
                                onPressed: () => _toggleUserStatus(user['id'], isActive),
                                tooltip: isEnglish
                                    ? (isActive ? 'Deactivate' : 'Activate')
                                    : (isActive ? 'تعطيل' : 'تفعيل'),
                              ),
                          ],
                        ),
                        onTap: () => _showUserDetails(user),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  bool _needsApproval(Map<String, dynamic> user) {
    final role = user['role'];
    return (role == 'merchant' || role == 'delivery') &&
        user['isApproved'] != true && user['status'] != 'rejected';
  }

  Widget _buildUserTypeCards(List<Map<String, dynamic>> users) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    final summaries = [
      _UserTypeSummary(
        title: isEnglish ? 'Customers' : 'العملاء',
        subtitle: isEnglish ? 'Customer accounts' : 'حسابات العملاء',
        filter: 'customers',
        count: users.where((user) => user['role'] == 'customer').length,
        icon: Icons.person_outline_rounded,
        color: const Color(0xFF4778C7),
      ),
      _UserTypeSummary(
        title: isEnglish ? 'Merchants' : 'التجار',
        subtitle: isEnglish ? 'Merchant accounts' : 'حسابات المتاجر',
        filter: 'merchants',
        count: users.where((user) => user['role'] == 'merchant').length,
        icon: Icons.storefront_outlined,
        color: const Color(0xFF168C83),
      ),
      _UserTypeSummary(
        title: isEnglish ? 'Delivery couriers' : 'مندوبو التوصيل',
        subtitle: isEnglish ? 'Courier accounts' : 'حسابات التوصيل',
        filter: 'delivery',
        count: users.where((user) => user['role'] == 'delivery').length,
        icon: Icons.delivery_dining_outlined,
        color: const Color(0xFFD88A1B),
      ),
      _UserTypeSummary(
        title: isEnglish ? 'Awaiting approval' : 'بانتظار الاعتماد',
        subtitle: isEnglish ? 'Merchants and couriers' : 'تجار ومندوبون',
        filter: 'pending',
        count: users.where(_needsApproval).length,
        icon: Icons.pending_actions_outlined,
        color: const Color(0xFF8061C7),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 1100
              ? 4
              : constraints.maxWidth >= 560
                  ? 2
                  : 1;
          const spacing = 12.0;
          final cardWidth =
              (constraints.maxWidth - spacing * (columns - 1)) / columns;

          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [
              for (final summary in summaries)
                SizedBox(
                  width: cardWidth,
                  child: _UserTypeCard(
                    summary: summary,
                    selected: _selectedFilter == summary.filter,
                    onTap: () => setState(() => _selectedFilter = summary.filter),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  void _showUserDetails(Map<String, dynamic> user) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(user['name'] ?? (isEnglish ? 'User details' : 'بيانات المستخدم')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detailRow(isEnglish ? 'Role' : 'الدور', user['role'] ?? ''),
            _detailRow(isEnglish ? 'Phone' : 'الهاتف', user['phone'] ?? ''),
            if (user['email'] != null && user['email'].toString().isNotEmpty)
              _detailRow(isEnglish ? 'Email' : 'البريد الإلكتروني', user['email']),
            _detailRow(
              'الحالة',
              user['isApproved'] == true ? 'مقبول' : 'بانتظار الموافقة',
            ),
            if (user['status'] != null && user['status'].toString().isNotEmpty)
              _detailRow('الحالة التفصيلية', user['status']),
            if (user['createdAt'] != null)
              _detailRow(
                'تاريخ التسجيل',
                _formatDate(user['createdAt']),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(Localizations.localeOf(context).languageCode == 'en' ? 'Close' : 'إغلاق'),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return '';
    try {
      final date = (timestamp as dynamic).toDate();
      return '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';
    } catch (_) {
      return '';
    }
  }

  Widget _buildFilterChip(String label, String value) {
    return FilterChip(
      label: Text(label),
      selected: _selectedFilter == value,
      onSelected: (selected) {
        setState(() => _selectedFilter = value);
      },
      selectedColor: Colors.teal.shade100,
      checkmarkColor: Colors.teal,
    );
  }
}

class _UserTypeSummary {
  const _UserTypeSummary({
    required this.title,
    required this.subtitle,
    required this.filter,
    required this.count,
    required this.icon,
    required this.color,
  });

  final String title;
  final String subtitle;
  final String filter;
  final int count;
  final IconData icon;
  final Color color;
}

class _UserTypeCard extends StatelessWidget {
  const _UserTypeCard({
    required this.summary,
    required this.selected,
    required this.onTap,
  });

  final _UserTypeSummary summary;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          constraints: const BoxConstraints(minHeight: 102),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? summary.color : const Color(0xFFE5EBEF),
              width: selected ? 1.6 : 1,
            ),
              color: selected
                  ? summary.color.withValues(alpha: .06)
                  : Theme.of(context).colorScheme.surface,
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: summary.color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(summary.icon, color: summary.color, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      summary.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      summary.subtitle,
                      style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade500),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${summary.count}',
                style: TextStyle(
                  color: summary.color,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
