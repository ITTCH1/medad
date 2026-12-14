import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/image_downloader.dart';

class AdsScreen extends StatefulWidget {
  const AdsScreen({super.key});

  @override
  State<AdsScreen> createState() => _AdsScreenState();
}

class _AdsScreenState extends State<AdsScreen> {
  String _selectedFilter = 'all';
  final Set<String> _selectedAdIds = {};
  bool _isDeletingSelected = false;
  late final Stream<QuerySnapshot> _adsStream;

  @override
  void initState() {
    super.initState();
    _adsStream = FirebaseFirestore.instance
        .collection('ads')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  void _toggleAdSelection(String adId, bool selected) {
    setState(() {
      if (selected) {
        _selectedAdIds.add(adId);
      } else {
        _selectedAdIds.remove(adId);
      }
    });
  }

  void _toggleSelectAll(List<Map<String, dynamic>> ads, bool selected) {
    setState(() {
      if (selected) {
        _selectedAdIds.addAll(ads.map((ad) => ad['id'] as String));
      } else {
        _selectedAdIds.removeAll(ads.map((ad) => ad['id'] as String));
      }
    });
  }

  Future<void> _deleteSelectedAds() async {
    final adIds = _selectedAdIds.toList();
    if (adIds.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف الإعلانات المحددة؟'),
        content: Text('سيتم حذف ${adIds.length} إعلانًا نهائيًا. لا يمكن التراجع عن هذا الإجراء.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isDeletingSelected = true);
    var deletedCount = 0;
    try {
      final collection = FirebaseFirestore.instance.collection('ads');
      for (var start = 0; start < adIds.length; start += 450) {
        final end = (start + 450 < adIds.length) ? start + 450 : adIds.length;
        final batch = FirebaseFirestore.instance.batch();
        for (final adId in adIds.sublist(start, end)) {
          batch.delete(collection.doc(adId));
        }
        await batch.commit();
        deletedCount += end - start;
      }
      if (mounted) {
        setState(() {
          _selectedAdIds.clear();
          _isDeletingSelected = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم حذف $deletedCount إعلانًا')),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _selectedAdIds.removeAll(adIds.take(deletedCount));
          _isDeletingSelected = false;
        });
        final message = deletedCount == 0
            ? 'تعذر حذف الإعلانات: $error'
            : 'حُذف $deletedCount إعلانًا، وتعذر حذف البقية: $error';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: Colors.red),
        );
      }
    }
  }

  // ✅ الموافقة على إعلان
  Future<void> _approveAd(String adId) async {
    try {
      // جلب بيانات الإعلان أولاً
      final adDoc = await FirebaseFirestore.instance.collection('ads').doc(adId).get();
      final adData = adDoc.data() as Map<String, dynamic>?;
      final merchantId = adData?['userId'] ?? '';
      final adCategory = adData?['category'] ?? '';
      final adTitle = adData?['title'] ?? '';

      // تحديث حالة الإعلان
      await FirebaseFirestore.instance.collection('ads').doc(adId).update({
        'isApproved': true,
        'approvedAt': FieldValue.serverTimestamp(),
      });

      // إنشاء إشعار للتاجر
      if (merchantId.isNotEmpty) {
        await FirebaseFirestore.instance.collection('merchant_notifications').add({
          'merchantId': merchantId,
          'type': 'ad_approved',
          'title': 'تمت الموافقة على إعلانك ✅',
          'message': 'تمت الموافقة على إعلانك وهو متاح الآن للمشاهدة.',
          'adId': adId,
          'isRead': false,
          'createdAt': DateTime.now().toUtc().toIso8601String(),
        });
      }

      // إشعار العملاء المهتمين بهذه الفئة
      String resultMessage = '';
      if (adCategory.isNotEmpty) {
        final allUsers = await FirebaseFirestore.instance
            .collection('users')
            .get();
        
        int totalUsers = allUsers.docs.length;
        List<String> userInfos = [];
        for (final userDoc in allUsers.docs) {
          final userData = userDoc.data();
          final favCats = userData['favoriteCategories'] as List<dynamic>?;
          userInfos.add('${userDoc.id.substring(0, 8)} (${userData['role']}): ${favCats?.join(', ') ?? 'لا شيء'}');
        }

        final interestedUsers = await FirebaseFirestore.instance
            .collection('users')
            .where('favoriteCategories', arrayContains: adCategory)
            .get();

        int notificationCount = 0;
        for (final userDoc in interestedUsers.docs) {
          final customerId = userDoc.id;
          if (customerId == merchantId) continue;

          await FirebaseFirestore.instance.collection('customer_notifications').add({
            'customerId': customerId,
            'type': 'new_ad_category',
            'title': 'إعلان جديد في فئة $adCategory 🎉',
            'message': 'تم إضافة إعلان جديد "$adTitle" في الفئة التي تتابعها.',
            'adId': adId,
            'category': adCategory,
            'isRead': false,
            'createdAt': DateTime.now().toUtc().toIso8601String(),
          });
          notificationCount++;
        }

        resultMessage = '\n\n📊 نتائج إشعارات العملاء:\n'
            '• الفئة: $adCategory\n'
            '• إجمالي المستخدمين: $totalUsers\n'
            '• المهتمين بـ "$adCategory": ${interestedUsers.docs.length}\n'
            '• الإشعارات المُنشأة: $notificationCount\n'
            '\n👥 تفاصيل المستخدمين:\n${userInfos.join('\n')}';
      } else {
        resultMessage = '\n\n⚠️ الإعلان بدون فئة - لم يتم إرسال إشعارات';
      }

      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('✅ تمت الموافقة'),
            content: SingleChildScrollView(
              child: SelectableText(
                'تمت الموافقة على الإعلان بنجاح.$resultMessage',
                style: const TextStyle(fontSize: 13),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('حسناً'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('حدث خطأ: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // ✅ رفض إعلان
  Future<void> _rejectAd(String adId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('رفض الإعلان'),
        content: const Text('هل أنت متأكد من رفض هذا الإعلان؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('رفض', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      // جلب بيانات الإعلان أولاً
      final adDoc = await FirebaseFirestore.instance.collection('ads').doc(adId).get();
      final adData = adDoc.data() as Map<String, dynamic>?;
      final merchantId = adData?['userId'] ?? '';
      debugPrint('📢 Rejecting ad, Merchant ID: $merchantId');

      // تحديث حالة الإعلان
      await FirebaseFirestore.instance.collection('ads').doc(adId).update({
        'isApproved': false,
        'status': 'inactive',
        'rejectedAt': FieldValue.serverTimestamp(),
      });

      // إنشاء إشعار للتاجر
      if (merchantId.isNotEmpty) {
        await FirebaseFirestore.instance.collection('merchant_notifications').add({
          'merchantId': merchantId,
          'type': 'ad_rejected',
          'title': 'لم يتم قبول إعلانك ❌',
          'message': 'لم يتم قبول إعلانك. يرجى مراجعة شروط النشر.',
          'adId': adId,
          'isRead': false,
          'createdAt': DateTime.now().toUtc().toIso8601String(),
        });
        debugPrint('✅ Rejection notification created for merchant: $merchantId');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم رفض الإعلان'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      debugPrint('❌ Error rejecting ad: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('حدث خطأ: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // ✅ حذف إعلان
  Future<void> _deleteAd(String adId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف الإعلان'),
        content: const Text('هل أنت متأكد من حذف هذا الإعلان؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await FirebaseFirestore.instance.collection('ads').doc(adId).delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حذف الإعلان')),
        );
      }
    }
  }

  // ✅ عرض تفاصيل الإعلان
  void _showAdDetails(Map<String, dynamic> ad) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    final images = (ad['images'] as List<dynamic>? ?? [])
        .whereType<String>()
        .where((url) => url.trim().isNotEmpty)
        .toList();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        constraints: const BoxConstraints(maxWidth: 640),
        title: Text(ad['title'] ?? (isEnglish ? 'Untitled ad' : 'بدون عنوان')),
        content: SizedBox(
          width: (MediaQuery.sizeOf(context).width * .8).clamp(0.0, 540.0).toDouble(),
          child: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (images.isNotEmpty) ...[
                _AdImageGallery(
                  images: images,
                  adId: ad['id']?.toString() ?? 'ad',
                ),
                const SizedBox(height: 16),
              ],
              _detailRow(isEnglish ? 'Category' : 'الفئة', ad['category'] ?? ''),
              _detailRow(isEnglish ? 'Price' : 'السعر', '${ad['price'] ?? 0} ${isEnglish ? 'SAR' : 'ريال'}'),
              _detailRow(isEnglish ? 'Location' : 'الموقع', ad['location'] ?? ''),
              _detailRow(isEnglish ? 'Phone' : 'الهاتف', ad['phone'] ?? ''),
              _detailRow(isEnglish ? 'Status' : 'الحالة', ad['isApproved'] == true ? (isEnglish ? 'Approved' : 'موافق عليه') : (isEnglish ? 'Pending approval' : 'بانتظار الموافقة')),
              const SizedBox(height: 8),
              Text(
                isEnglish ? 'Description:' : 'الوصف:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(ad['description'] ?? ''),
            ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(isEnglish ? 'Close' : 'إغلاق'),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(value),
        ],
      ),
    );
  }

  Widget _buildSelectionToolbar(List<Map<String, dynamic>> ads) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    final allSelected = ads.isNotEmpty &&
        ads.every((ad) => _selectedAdIds.contains(ad['id']));

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 8,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Checkbox(
                value: allSelected,
                onChanged: _isDeletingSelected
                    ? null
                    : (selected) => _toggleSelectAll(ads, selected ?? false),
              ),
              Text(isEnglish ? 'Select all results' : 'تحديد الكل في النتائج'),
              const SizedBox(width: 6),
              Text('(${ads.length})', style: TextStyle(color: Colors.grey[600])),
            ],
          ),
          if (_selectedAdIds.isNotEmpty)
            FilledButton.icon(
              onPressed: _isDeletingSelected ? null : _deleteSelectedAds,
              icon: _isDeletingSelected
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.delete_outline),
              label: Text(isEnglish ? 'Delete selected (${_selectedAdIds.length})' : 'حذف المحدد (${_selectedAdIds.length})'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red.shade700,
                foregroundColor: Colors.white,
              ),
            ),
        ],
      ),
    );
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
            isEnglish ? 'Ad management' : 'إدارة الإعلانات',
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
                  _buildFilterChip(isEnglish ? 'Approved' : 'الموافق عليها', 'approved'),
                  const SizedBox(width: 4),
                  _buildFilterChip(isEnglish ? 'Rejected' : 'المرفوضة', 'rejected'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // ✅ قائمة الإعلانات
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _adsStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text(isEnglish ? 'Error: ${snapshot.error}' : 'خطأ: ${snapshot.error}'));
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                var ads = snapshot.data!.docs.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  return {'id': doc.id, ...data};
                }).toList();
                final allAds = ads;

                // تطبيق الفلتر
                ads = ads.where((ad) {
                  switch (_selectedFilter) {
                    case 'pending':
                      return _isPending(ad);
                    case 'approved':
                      return _isApproved(ad);
                    case 'rejected':
                      return _isRejected(ad);
                    default:
                      return true;
                  }
                }).toList();

                if (ads.isEmpty) {
                  return Column(
                    children: [
                      _buildAdStatusCards(allAds),
                      Expanded(
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.image_not_supported, size: 64, color: Colors.grey[400]),
                              const SizedBox(height: 16),
                              Text(
                          _selectedFilter == 'pending'
                              ? (isEnglish ? 'No ads awaiting approval' : 'لا توجد إعلانات بانتظار الموافقة')
                              : (isEnglish ? 'No ads to display' : 'لا توجد إعلانات'),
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
                  itemCount: ads.length + 2,
                  itemBuilder: (context, index) {
                    if (index == 0) return _buildAdStatusCards(allAds);
                    if (index == 1) return _buildSelectionToolbar(ads);

                    final ad = ads[index - 2];
                    final isApproved = _isApproved(ad);
                    final isPending = _isPending(ad);
                    final isRejected = _isRejected(ad);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: ad['images'] != null && ad['images'].isNotEmpty
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  ad['images'][0],
                                  width: 60,
                                  height: 60,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported, size: 60),
                                ),
                              )
                            : Container(
                                width: 60,
                                height: 60,
                                color: Colors.grey[300],
                                child: const Icon(Icons.image, color: Colors.grey),
                              ),
                        title: Text(ad['title'] ?? (isEnglish ? 'Untitled ad' : 'بدون عنوان')),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${ad['price'] ?? 0} ${isEnglish ? 'SAR' : 'ريال'} | ${ad['category'] ?? ''}'),
                            if (isPending)
                              Text(
                                isEnglish ? 'Pending approval' : 'بانتظار الموافقة',
                                style: TextStyle(color: Colors.orange, fontSize: 12),
                              ),
                            if (isRejected)
                              Text(
                                isEnglish ? 'Rejected' : 'تم الرفض',
                                style: TextStyle(color: Colors.red, fontSize: 12),
                              ),
                            if (isApproved)
                              Text(
                                isEnglish ? 'Approved' : 'موافق عليه',
                                style: TextStyle(color: Colors.green, fontSize: 12),
                              ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Checkbox(
                              value: _selectedAdIds.contains(ad['id']),
                              onChanged: _isDeletingSelected
                                  ? null
                                  : (selected) => _toggleAdSelection(
                                        ad['id'],
                                        selected ?? false,
                                      ),
                            ),
                            // أزرار الموافقة والرفض
                            if (isPending) ...[
                              IconButton(
                                icon: const Icon(Icons.check_circle, color: Colors.green),
                                onPressed: () => _approveAd(ad['id']),
                                tooltip: isEnglish ? 'Approve' : 'موافقة',
                              ),
                              IconButton(
                                icon: const Icon(Icons.cancel, color: Colors.red),
                                onPressed: () => _rejectAd(ad['id']),
                                tooltip: isEnglish ? 'Reject' : 'رفض',
                              ),
                            ],
                            // زر إعادة الموافقة (للمرفوض)
                            if (isRejected) ...[
                              IconButton(
                                icon: const Icon(Icons.check_circle_outline, color: Colors.orange),
                                onPressed: () => _approveAd(ad['id']),
                                tooltip: isEnglish ? 'Approve again' : 'إعادة الموافقة',
                              ),
                            ],
                            // زر الحذف
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _deleteAd(ad['id']),
                              tooltip: isEnglish ? 'Delete' : 'حذف',
                            ),
                          ],
                        ),
                        onTap: () => _showAdDetails(ad),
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

  bool _isApproved(Map<String, dynamic> ad) => ad['isApproved'] == true;

  bool _isRejected(Map<String, dynamic> ad) =>
      ad['status'] == 'inactive' && !_isApproved(ad);

  bool _isPending(Map<String, dynamic> ad) =>
      !_isApproved(ad) && !_isRejected(ad);

  Widget _buildAdStatusCards(List<Map<String, dynamic>> ads) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    final summaries = [
      _AdStatusSummary(
        title: isEnglish ? 'All ads' : 'كل الإعلانات',
        subtitle: isEnglish ? 'All ads in the system' : 'جميع الإعلانات المسجلة',
        filter: 'all',
        count: ads.length,
        icon: Icons.campaign_outlined,
        color: const Color(0xFF4778C7),
      ),
      _AdStatusSummary(
        title: isEnglish ? 'Pending approval' : 'بانتظار الموافقة',
        subtitle: isEnglish ? 'Ads that need review' : 'إعلانات تحتاج إلى مراجعة',
        filter: 'pending',
        count: ads.where(_isPending).length,
        icon: Icons.pending_actions_outlined,
        color: const Color(0xFFD88A1B),
      ),
      _AdStatusSummary(
        title: isEnglish ? 'Approved' : 'موافق عليها',
        subtitle: isEnglish ? 'Published ads' : 'إعلانات منشورة',
        filter: 'approved',
        count: ads.where(_isApproved).length,
        icon: Icons.check_circle_outline_rounded,
        color: const Color(0xFF168C83),
      ),
      _AdStatusSummary(
        title: isEnglish ? 'Rejected' : 'مرفوضة',
        subtitle: isEnglish ? 'Unapproved ads' : 'إعلانات غير معتمدة',
        filter: 'rejected',
        count: ads.where(_isRejected).length,
        icon: Icons.block_outlined,
        color: const Color(0xFFC34D54),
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
                  child: _AdStatusCard(
                    summary: summary,
                    selected: _selectedFilter == summary.filter,
                    onTap: () => setState(() {
                      _selectedFilter = summary.filter;
                      _selectedAdIds.clear();
                    }),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    return FilterChip(
      label: Text(label),
      selected: _selectedFilter == value,
      onSelected: (selected) {
        setState(() {
          _selectedFilter = value;
          _selectedAdIds.clear();
        });
      },
      selectedColor: Colors.teal.shade100,
      checkmarkColor: Colors.teal,
    );
  }
}

class _AdStatusSummary {
  const _AdStatusSummary({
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

class _AdStatusCard extends StatelessWidget {
  const _AdStatusCard({
    required this.summary,
    required this.selected,
    required this.onTap,
  });

  final _AdStatusSummary summary;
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.blueGrey.shade500,
                      ),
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

class _AdImageGallery extends StatefulWidget {
  const _AdImageGallery({required this.images, required this.adId});

  final List<String> images;
  final String adId;

  @override
  State<_AdImageGallery> createState() => _AdImageGalleryState();
}

class _AdImageGalleryState extends State<_AdImageGallery> {
  late final PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _downloadCurrentImage() async {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    final imageUrl = widget.images[_currentIndex];
    final path = Uri.tryParse(imageUrl)?.path ?? '';
    final pathExtension = path.contains('.') ? path.split('.').last : 'jpg';
    final extension = RegExp(r'^[a-zA-Z0-9]{2,5}$').hasMatch(pathExtension)
        ? pathExtension
        : 'jpg';

    try {
      await downloadImage(
        imageUrl,
        filename: '${widget.adId}-image-${_currentIndex + 1}.$extension',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isEnglish ? 'Image download started.' : 'بدأ تنزيل الصورة')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isEnglish ? 'Could not download the image. Check access permissions.' : 'تعذر تنزيل الصورة. تحقق من صلاحية الوصول إليها.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: double.infinity,
            height: 280,
            child: PageView.builder(
              controller: _pageController,
              itemCount: widget.images.length,
              onPageChanged: (index) => setState(() => _currentIndex = index),
              itemBuilder: (context, index) => Container(
                color: Colors.grey.shade100,
                alignment: Alignment.center,
                child: Image.network(
                  widget.images[index],
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.broken_image_outlined,
                    size: 48,
                    color: Colors.grey,
                  ),
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return const Center(child: CircularProgressIndicator());
                  },
                ),
              ),
            ),
          ),
        ),
        if (widget.images.length > 1) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 68,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: widget.images.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) => InkWell(
                onTap: () => _pageController.animateToPage(
                  index,
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                ),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: index == _currentIndex
                          ? Colors.teal
                          : Colors.grey.shade300,
                      width: index == _currentIndex ? 2 : 1,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: Image.network(
                      widget.images[index],
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.broken_image_outlined,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: isEnglish ? 'Previous image' : 'الصورة السابقة',
                  onPressed: _currentIndex > 0
                      ? () => _pageController.previousPage(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOut,
                          )
                      : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text('${_currentIndex + 1} / ${widget.images.length}'),
                IconButton(
                  tooltip: isEnglish ? 'Next image' : 'الصورة التالية',
                  onPressed: _currentIndex < widget.images.length - 1
                      ? () => _pageController.nextPage(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOut,
                          )
                      : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _downloadCurrentImage,
            icon: const Icon(Icons.download_outlined),
            label: Text(isEnglish ? 'Download image' : 'تحميل الصورة'),
          ),
        ),
      ],
    );
  }
}
