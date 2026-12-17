
import 'package:appwrite/appwrite.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppwriteService {
  static Client? _client;

  static Client get client {
    if (_client != null) {
      return _client!;
    }

    final endpoint = dotenv.env['APPWRITE_ENDPOINT']?.trim();
    final projectId = dotenv.env['APPWRITE_PROJECT_ID']?.trim();

    if (endpoint == null || endpoint.isEmpty) {
      throw StateError('APPWRITE_ENDPOINT is missing');
    }

    if (projectId == null || projectId.isEmpty) {
      throw StateError('APPWRITE_PROJECT_ID is missing');
    }

    final uri = Uri.tryParse(endpoint);

    if (uri == null ||
        !uri.hasAuthority ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      throw StateError('APPWRITE_ENDPOINT is invalid');
    }

    if (!uri.path.endsWith('/v1')) {
      throw StateError(
        'APPWRITE_ENDPOINT must include /v1',
      );
    }

    _client = Client()
        .setEndpoint(endpoint)
        .setProject(projectId);

    return _client!;
  }

  static Future<String> ping() async {
    try {
      return await client.ping();
    } on AppwriteException catch (e) {
      throw Exception(
        'Appwrite connection failed: '
        'HTTP ${e.code}, '
        'Type: ${e.type}, '
        'Message: ${e.message}\n'
        'Check APPWRITE_ENDPOINT and APPWRITE_PROJECT_ID.',
      );
    }
  }
}
