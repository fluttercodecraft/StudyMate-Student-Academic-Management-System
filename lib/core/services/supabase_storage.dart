import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

typedef Reference = SupabaseStorageRef;

class SettableMetadata {
  final String? contentType;
  SettableMetadata({this.contentType});
}

class SupabaseStorageRef {
  final String path;
  final SupabaseClient _client = SupabaseService.client;

  SupabaseStorageRef(this.path);

  SupabaseStorageRef child(String subpath) {
    final clean = path.isEmpty
        ? subpath
        : (path.endsWith('/') ? '$path$subpath' : '$path/$subpath');
    return SupabaseStorageRef(clean);
  }

  String _getBucket() {
    if (path.contains('assignment')) return 'assignment-files';
    if (path.contains('material') || path.contains('note')) return 'study-materials';
    return 'profile-images';
  }

  String _getStoragePath() {
    final segments = path.split('/').where((s) => s.isNotEmpty).toList();
    if (segments.length > 1) {
      return segments.sublist(1).join('/');
    }
    return segments.join('/');
  }

  Future<void> putData(Uint8List bytes, [SettableMetadata? metadata]) async {
    final bucket = _getBucket();
    final filePath = _getStoragePath();
    try {
      await _client.storage.from(bucket).uploadBinary(
        filePath,
        bytes,
        fileOptions: FileOptions(
          upsert: true,
          contentType: metadata?.contentType ?? 'image/jpeg',
        ),
      );
    } catch (e) {
      debugPrint('Error uploading to Supabase Storage: $e');
      rethrow;
    }
  }

  Future<String> getDownloadURL() async {
    final bucket = _getBucket();
    final filePath = _getStoragePath();
    try {
      // All StudyMate buckets are private. Use a short-lived authenticated
      // URL so downloads continue to respect Storage RLS policies.
      return await _client.storage.from(bucket).createSignedUrl(filePath, 3600);
    } catch (e) {
      debugPrint('Error getting Supabase download URL: $e');
      rethrow;
    }
  }

  Future<void> delete() async {
    final bucket = _getBucket();
    final filePath = _getStoragePath();
    try {
      await _client.storage.from(bucket).remove([filePath]);
    } catch (e) {
      debugPrint('Error deleting from Supabase Storage: $e');
    }
  }
}

class SupabaseStorageCompat {
  SupabaseStorageCompat._();
  static final SupabaseStorageCompat instance = SupabaseStorageCompat._();

  SupabaseStorageRef ref([String path = '']) {
    return SupabaseStorageRef(path);
  }
}
