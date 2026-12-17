import 'dart:io';
import 'appwrite_upload_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/ad_model.dart';

class AdService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // إضافة إعلان
  Future<String> addAd(AdModel ad) async {
    final docRef = await _firestore.collection('ads').add(ad.toJson());

    return docRef.id;
  }

  // رفع الصور إلى Cloudinary
  Future<List<String>> uploadImages(List<File> images, String adId) async {
    final uploader = AppwriteUploadService();
    final urls = <String>[];

    for (final image in images) {
      final url = await uploader.uploadImage(
        image,
        purpose: 'ad',
        recordId: adId,
      );

      urls.add(url);
    }

    return urls;
  }

  // الحصول على جميع الإعلانات النشطة والموافق عليها
  Stream<List<AdModel>> getAllAds() {
    return _firestore
        .collection('ads')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => AdModel.fromJson(doc.data(), doc.id))
              .where((ad) => ad.status == 'active' && ad.isApproved)
              .toList();
        });
  }

  // الحصول على إعلانات المستخدم
  Future<List<AdModel>> getUserAds(String userId) async {
    final snapshot = await _firestore
        .collection('ads')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => AdModel.fromJson(doc.data(), doc.id))
        .toList();
  }

  // الحصول على إعلان واحد
  Future<AdModel?> getAd(String adId) async {
    final doc = await _firestore.collection('ads').doc(adId).get();

    if (!doc.exists || doc.data() == null) {
      return null;
    }

    return AdModel.fromJson(doc.data()!, doc.id);
  }

  // تحديث إعلان
  Future<void> updateAd(String adId, Map<String, dynamic> data) async {
    await _firestore.collection('ads').doc(adId).update(data);
  }

  // حذف إعلان
  Future<void> deleteAd(String adId) async {
    await _firestore.collection('ads').doc(adId).delete();
  }

  // البحث عن الإعلانات
  Stream<List<AdModel>> searchAds(String keyword) {
    return _firestore
        .collection('ads')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => AdModel.fromJson(doc.data(), doc.id))
              .where((ad) => ad.status == 'active' && ad.isApproved)
              .where(
                (ad) =>
                    ad.title.contains(keyword) ||
                    ad.description.contains(keyword),
              )
              .toList();
        });
  }
}
