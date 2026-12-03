import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import '../models/ad_model.dart';

class AdService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // إضافة إعلان
  Future<String> addAd(AdModel ad) async {
    DocumentReference docRef = await _firestore.collection('ads').add(ad.toJson());
    return docRef.id;
  }

  // رفع الصور
  Future<List<String>> uploadImages(List<File> images, String adId) async {
    List<String> urls = [];
    for (int i = 0; i < images.length; i++) {
      String fileName = 'ads/$adId/${DateTime.now().millisecondsSinceEpoch + i}_$i.jpg';
      Reference ref = _storage.ref().child(fileName);

      try {
        final bytes = await images[i].readAsBytes();
        final metadata = SettableMetadata(contentType: 'image/jpeg');
        final uploadTask = ref.putData(bytes, metadata);

        // انتظار الرفع والتحقق من نجاحه
        final snapshot = await uploadTask;
        final url = await snapshot.ref.getDownloadURL();
        urls.add(url);
      } catch (e) {
        // تسجيل الخطأ ورفع الاستثناء بعلامة واضحة
        debugPrint('❌ فشل رفع الصورة: $e');
        throw Exception('فشل رفع الصورة: ${e.toString()}');
      }
    }
    return urls;
  }

  // الحصول على جميع الإعلانات النشطة والموافق عليها فقط
  Stream<List<AdModel>> getAllAds() {
    return _firestore
        .collection('ads')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => AdModel.fromJson(doc.data() as Map<String, dynamic>, doc.id))
          .where((ad) => ad.status == 'active' && ad.isApproved)
          .toList();
    });
  }

  // الحصول على إعلانات المستخدم
  Future<List<AdModel>> getUserAds(String userId) async {
    QuerySnapshot snapshot = await _firestore
        .collection('ads')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => AdModel.fromJson(doc.data() as Map<String, dynamic>, doc.id))
        .toList();
  }

  // الحصول على إعلان واحد
  Future<AdModel?> getAd(String adId) async {
    DocumentSnapshot doc = await _firestore.collection('ads').doc(adId).get();
    if (doc.exists) {
      return AdModel.fromJson(doc.data() as Map<String, dynamic>, doc.id);
    }
    return null;
  }

  // تحديث إعلان
  Future<void> updateAd(String adId, Map<String, dynamic> data) async {
    await _firestore.collection('ads').doc(adId).update(data);
  }

  // حذف إعلان
  Future<void> deleteAd(String adId) async {
    await _firestore.collection('ads').doc(adId).delete();
  }

  // البحث عن إعلانات الموافقة عليها فقط
  Stream<List<AdModel>> searchAds(String keyword) {
    // Firestore لا يدعم البحث النصي الكامل مباشرة
    // حل بسيط: البحث في العنوان
    return _firestore
        .collection('ads')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => AdModel.fromJson(doc.data() as Map<String, dynamic>, doc.id))
          .where((ad) => ad.status == 'active' && ad.isApproved)
          .where((ad) => ad.title.contains(keyword) || ad.description.contains(keyword))
          .toList();
    });
  }
}