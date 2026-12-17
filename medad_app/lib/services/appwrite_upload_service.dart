import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class AppwriteUploadService {
  Future<String> uploadImage(
    File image, {
    required String purpose,
    String? recordId,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('يجب تسجيل الدخول أولاً');
    }

    final functionUrl = dotenv.env['APPWRITE_UPLOAD_FUNCTION_URL']?.trim();

    if (functionUrl == null || functionUrl.isEmpty) {
      throw Exception('رابط Appwrite Function غير مضبوط');
    }

    if (!await image.exists()) {
      throw Exception('ملف الصورة غير موجود');
    }

    final fileSize = await image.length();

    if (fileSize <= 0 || fileSize > 5 * 1024 * 1024) {
      throw Exception('حجم الصورة يجب ألا يتجاوز 5MB');
    }

    if (purpose != 'ad' && purpose != 'profile') {
      throw Exception('نوع رفع الصور غير صحيح');
    }

    if (purpose == 'ad' && (recordId == null || recordId.isEmpty)) {
      throw Exception('معرّف الإعلان مطلوب');
    }

    // الحصول على Firebase ID Token دون طباعته أو كشفه.
    final token = await user.getIdToken(true);

    if (token == null || token.isEmpty) {
      throw Exception('تعذر الحصول على Firebase ID Token');
    }

    final request = http.MultipartRequest('POST', Uri.parse(functionUrl));

    request.headers['x-firebase-id-token'] = token;
    request.fields['purpose'] = purpose;

    if (recordId != null) {
      request.fields['recordId'] = recordId;
    }

    request.files.add(await http.MultipartFile.fromPath('file', image.path));

    final streamedResponse = await request.send().timeout(
      const Duration(seconds: 50),
    );

    final response = await http.Response.fromStream(
      streamedResponse,
    ).timeout(const Duration(seconds: 10));

    Map<String, dynamic> data = {};

    try {
      final decoded = jsonDecode(response.body);

      if (decoded is Map) {
        data = Map<String, dynamic>.from(decoded);
      }
    } catch (_) {
      // Invalid response JSON.
    }

    if (response.statusCode != 201 || data['ok'] != true) {
      throw Exception(
        'Appwrite upload failed '
        '(${response.statusCode}): '
        '${data['message'] ?? response.body}',
      );
    }

    final imageUrl = data['url']?.toString();

    if (imageUrl == null || imageUrl.isEmpty) {
      throw Exception('لم يرجع Appwrite رابط الصورة');
    }

    return imageUrl;
  }
}
