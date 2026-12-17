
import 'package:flutter/material.dart';
import 'package:firebase_storage/firebase_storage.dart';

/// شاشة اختبار Firebase Storage
class FirebaseStorageTest extends StatefulWidget {
  const FirebaseStorageTest({super.key});

  @override
  State<FirebaseStorageTest> createState() => _FirebaseStorageTestState();
}

class _FirebaseStorageTestState extends State<FirebaseStorageTest> {
  String _status = 'جاري تجهيز اختبار Firebase Storage...';
  String _details = '';

  bool _isTesting = false;
  bool _isSuccess = false;

  @override
  void initState() {
    super.initState();

    // Firebase تمت تهيئته مسبقاً في main.dart
    _testStorage();
  }

  Future<void> _testStorage() async {
    if (_isTesting) return;

    setState(() {
      _isTesting = true;
      _isSuccess = false;
      _status = '1️⃣ الاتصال بـ Firebase Storage...';
      _details = '';
    });

    Reference? testRef;
    bool uploaded = false;

    try {
      // استخدام Firebase المهيأ مسبقاً في main.dart
      final storage = FirebaseStorage.instance;

      // الحصول على اسم Storage Bucket
      final bucket = storage.bucket;

      if (mounted) {
        setState(() {
          _status = '2️⃣ تم الاتصال بـ Firebase Storage';
          _details = 'Bucket: $bucket';
        });
      }

      await Future.delayed(const Duration(milliseconds: 700));

      // إنشاء ملف اختباري باسم فريد
      final fileName =
          'connection_${DateTime.now().millisecondsSinceEpoch}.txt';

      testRef = storage.ref('test/$fileName');

      if (mounted) {
        setState(() {
          _status = '3️⃣ محاولة رفع ملف اختباري...';
        });
      }

      // رفع الملف
      await testRef.putString(
        'Firebase Storage is working! ${DateTime.now()}',
        format: PutStringFormat.raw,
        metadata: SettableMetadata(
          contentType: 'text/plain',
        ),
      );

      uploaded = true;

      if (mounted) {
        setState(() {
          _status = '4️⃣ تم رفع الملف بنجاح';
        });
      }

      await Future.delayed(const Duration(milliseconds: 500));

      // اختبار إمكانية الحصول على رابط التنزيل
      if (mounted) {
        setState(() {
          _status = '5️⃣ اختبار رابط تنزيل الملف...';
        });
      }

      await testRef.getDownloadURL();

      // حذف الملف الاختباري بعد اكتمال الاختبار
      bool cleanupSuccessful = true;

      try {
        await testRef.delete();
        uploaded = false;
      } catch (e) {
        cleanupSuccessful = false;
      }

      if (!mounted) return;

      setState(() {
        _isSuccess = true;
        _status = '✅ Firebase Storage يعمل بنجاح!';
        _details = '''
Bucket: $bucket

Upload: SUCCESS
Download URL: SUCCESS

Test file cleanup: ${cleanupSuccessful ? 'SUCCESS' : 'FAILED'}

تم اختبار الاتصال والرفع وإنشاء رابط التنزيل بنجاح.
${cleanupSuccessful ? 'تم حذف الملف الاختباري.' : 'تعذر حذف الملف الاختباري تلقائياً.'}
''';
      });

    } catch (e) {
      // محاولة حذف الملف إذا فشل الاختبار بعد رفعه
      if (uploaded && testRef != null) {
        try {
          await testRef.delete();
        } catch (_) {
          // تجاهل خطأ التنظيف
        }
      }

      if (!mounted) return;

      setState(() {
        _isSuccess = false;
        _status = '❌ فشل اختبار Firebase Storage';

        _details = '''
الخطأ:
$e

تحقق من:
1. تفعيل Firebase Storage في Firebase Console.
2. صحة اسم Storage Bucket.
3. إعدادات Storage Security Rules.
4. اتصال الإنترنت.
5. صلاحيات App Check إذا كانت مفروضة على Storage.
''';
      });

    } finally {
      if (mounted) {
        setState(() {
          _isTesting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color statusColor = _isSuccess
        ? Colors.green
        : _isTesting
            ? Colors.blue
            : Colors.red;

    return Scaffold(
      appBar: AppBar(
        title: const Text('اختبار Firebase Storage'),
        backgroundColor: statusColor,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),

      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _isSuccess
                    ? Icons.check_circle
                    : _isTesting
                        ? Icons.cloud_sync
                        : Icons.error,
                size: 85,
                color: statusColor,
              ),

              const SizedBox(height: 24),

              Text(
                _status,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),

              if (_isTesting) ...[
                const SizedBox(height: 20),
                const CircularProgressIndicator(),
              ],

              if (_details.isNotEmpty) ...[
                const SizedBox(height: 24),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.4),
                    ),
                  ),
                  child: SelectableText(
                    _details,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.7,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isTesting ? null : _testStorage,
                  icon: const Icon(Icons.refresh),
                  label: const Text('إعادة الاختبار'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      vertical: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
