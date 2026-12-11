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

  /// Files always live in a folder named after the signed-in user's id, which is
  /// what the Storage policies check. `..` and empty segments are dropped so a file
  /// name can never climb out of that folder.
  String _getStoragePath() {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) {
      throw StateError('You must be signed in to use file storage.');
    }
    var segments = path
        .split('/')
        .where((s) => s.isNotEmpty && s != '.' && s != '..')
        .toList();
    if (segments.length > 1) segments = segments.sublist(1);
    final clean = segments
        .map((s) => s.replaceAll(RegExp(r'[^A-Za-z0-9._ -]'), '_'))
        .join('/');
    return '$uid/$clean';
  }

  Future<void> putData(Uint8List bytes, [SettableMetadata? metadata]) async {
    final bucket = _getBucket();
    final filePath = _getStoragePath();
    try {
      await _client.storage.from(bucket).uploadBinary(
        filePath,
        bytes,
        fileOptions: FileOptions(
          // Only avatars may be replaced; documents are never overwritten.
          upsert: bucket == 'profile-images',
          contentType: metadata?.contentType ?? 'image/jpeg',
        ),
      );
    } catch (e) {
      debugPrint('Error uploading to Supabase Storage: ${e.runtimeType}');
      rethrow;
    }
  }

  Future<String> getDownloadURL() async {
    final bucket = _getBucket();
    final filePath = _getStoragePath();
    try {
      if (bucket == 'profile-images') {
        return _client.storage.from(bucket).getPublicUrl(filePath);
      }
      // Documents are private: hand out a link that expires after 10 minutes.
      return await _client.storage.from(bucket).createSignedUrl(filePath, 600);
    } catch (e) {
      debugPrint('Error getting Supabase download URL: ${e.runtimeType}');
      rethrow;
    }
  }

  Future<void> delete() async {
    final bucket = _getBucket();
    final filePath = _getStoragePath();
    try {
      await _client.storage.from(bucket).remove([filePath]);
    } catch (e) {
      debugPrint('Error deleting from Supabase Storage: ${e.runtimeType}');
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
