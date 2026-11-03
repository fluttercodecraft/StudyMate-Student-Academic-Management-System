import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

typedef DatabaseEvent = SupabaseDatabaseEvent;
typedef DataSnapshot = SupabaseDataSnapshot;
typedef DatabaseReference = SupabaseDatabaseRef;
typedef FirebaseDatabase = SupabaseDatabase;

class FieldValue {
  static dynamic serverTimestamp() => DateTime.now().toIso8601String();
}

/// Representation of a data snapshot (matches Firebase DataSnapshot API)
class SupabaseDataSnapshot {
  final dynamic _value;
  final String? _key;

  SupabaseDataSnapshot(this._value, [this._key]);

  dynamic get value => _value;
  bool get exists => _value != null;
  String? get key => _key;

  Map<String, dynamic>? data() {
    if (_value is Map) {
      return Map<String, dynamic>.from(_value as Map);
    }
    return null;
  }

  bool hasChild(String path) {
    if (_value is! Map) return false;
    return (_value as Map).containsKey(path);
  }

  SupabaseDataSnapshot child(String path) {
    if (_value is! Map) return SupabaseDataSnapshot(null, path);
    return SupabaseDataSnapshot((_value as Map)[path], path);
  }
}

/// Representation of a database event (matches Firebase DatabaseEvent API)
class SupabaseDatabaseEvent {
  final SupabaseDataSnapshot snapshot;
  SupabaseDatabaseEvent(this.snapshot);
}

/// Supabase Database Reference
class SupabaseDatabaseRef {
  final String path;
  final SupabaseClient _client = SupabaseService.client;

  SupabaseDatabaseRef(this.path);

  String? get key {
    final segments = path.split('/').where((s) => s.isNotEmpty).toList();
    return segments.isEmpty ? null : segments.last;
  }

  String get id => key ?? '';

  SupabaseDatabaseRef child(String subpath) {
    final cleanPath = path.isEmpty
        ? subpath
        : (path.endsWith('/') ? '$path$subpath' : '$path/$subpath');
    return SupabaseDatabaseRef(cleanPath);
  }

  SupabaseDatabaseRef push() {
    final newId = DateTime.now().millisecondsSinceEpoch.toString() +
        '_' +
        (1000 + (DateTime.now().microsecond % 9000)).toString();
    return child(newId);
  }

  /// Map Firebase path to Supabase table and query conditions
  Map<String, dynamic> _resolvePath() {
    final clean = path.replaceAll(RegExp(r'^/|/$'), '');
    final segments = clean.split('/');

    if (segments.isEmpty || segments[0].isEmpty) {
      return {'type': 'root'};
    }

    final collection = segments[0];

    // Table name mapping
    String table;
    switch (collection) {
      case 'users':
        table = 'profiles';
        break;
      case 'courses':
        table = 'courses';
        break;
      case 'classes':
        table = 'classes';
        break;
      case 'assignments':
        table = 'assignments';
        break;
      case 'attendance':
        table = 'attendance';
        break;
      case 'marks':
        table = 'marks';
        break;
      case 'notes':
        table = 'notes';
        break;
      case 'noteFiles':
        table = 'notes';
        break;
      case 'quizzes':
        table = 'quizzes';
        break;
      case 'quizResults':
        table = 'quiz_results';
        break;
      case 'notifications':
        table = 'notifications';
        break;
      case 'departments':
        table = 'departments';
        break;
      default:
        table = collection;
    }

    if (segments.length == 1) {
      return {
        'type': 'collection',
        'table': table,
      };
    } else if (segments.length == 2) {
      return {
        'type': 'document',
        'table': table,
        'id': segments[1],
      };
    } else if (segments.length == 3) {
      return {
        'type': 'field_or_subdoc',
        'table': table,
        'id': segments[1],
        'field': segments[2],
      };
    } else {
      return {
        'type': 'nested',
        'table': table,
        'id': segments[1],
        'subId': segments[2],
        'field': segments.sublist(3).join('/'),
      };
    }
  }

  /// Clean input payload to convert ServerValue / timestamps to valid JSON
  dynamic _cleanPayload(dynamic data) {
    if (data is Map) {
      final cleaned = <String, dynamic>{};
      data.forEach((k, v) {
        if (v is Map && v.containsKey('.sv')) {
          cleaned[k.toString()] = DateTime.now().toIso8601String();
        } else {
          cleaned[k.toString()] = _cleanPayload(v);
        }
      });
      return cleaned;
    } else if (data is List) {
      return data.map((e) => _cleanPayload(e)).toList();
    }
    return data;
  }

  /// Fetch data snapshot once
  Future<SupabaseDataSnapshot> get() async {
    final resolved = _resolvePath();
    final type = resolved['type'];

    try {
      if (type == 'collection') {
        final String table = resolved['table'];
        final List<dynamic> rows = await _client.from(table).select();
        final map = <String, dynamic>{};
        for (final row in rows) {
          if (row is Map) {
            final id = (row['id'] ??
                    row['courseId'] ??
                    row['sessionId'] ??
                    row['sheetId'] ??
                    row['quizId'])
                ?.toString();
            if (id != null) {
              map[id] = Map<String, dynamic>.from(row);
            }
          }
        }
        return SupabaseDataSnapshot(map.isEmpty ? null : map, key);
      } else if (type == 'document') {
        final String table = resolved['table'];
        final String docId = resolved['id'];

        var query = _client.from(table).select();
        dynamic result;

        if (table == 'attendance') {
          final rows = await _client
              .from(table)
              .select()
              .or('id.eq.$docId,sessionId.eq.$docId,session_id.eq.$docId');
          result = rows.isNotEmpty ? rows.first : null;
        } else if (table == 'marks') {
          final rows = await _client
              .from(table)
              .select()
              .or('id.eq.$docId,sheetId.eq.$docId,sheet_id.eq.$docId');
          result = rows.isNotEmpty ? rows.first : null;
        } else {
          final rows = await _client.from(table).select().eq('id', docId);
          result = rows.isNotEmpty ? rows.first : null;
        }

        if (result != null && result is Map) {
          return SupabaseDataSnapshot(Map<String, dynamic>.from(result), docId);
        }
        return SupabaseDataSnapshot(null, docId);
      } else if (type == 'field_or_subdoc') {
        final String table = resolved['table'];
        final String docId = resolved['id'];
        final String field = resolved['field'];

        final rows = await _client.from(table).select().eq('id', docId);
        if (rows.isNotEmpty && rows.first is Map) {
          final val = (rows.first as Map)[field];
          return SupabaseDataSnapshot(val, field);
        }
        return SupabaseDataSnapshot(null, field);
      } else if (type == 'nested') {
        final String table = resolved['table'];
        final String quizId = resolved['id'];
        final String uid = resolved['subId'];

        final rows = await _client
            .from(table)
            .select()
            .eq('quizId', quizId)
            .eq('studentId', uid);
        if (rows.isNotEmpty) {
          return SupabaseDataSnapshot(Map<String, dynamic>.from(rows.first), uid);
        }
        return SupabaseDataSnapshot(null, uid);
      }
    } catch (e) {
      debugPrint('SupabaseDatabaseRef.get error on path "$path": $e');
    }

    return SupabaseDataSnapshot(null, key);
  }

  /// Set document or value
  Future<void> set(dynamic value) async {
    final resolved = _resolvePath();
    final type = resolved['type'];
    final cleaned = _cleanPayload(value);

    try {
      if (type == 'document') {
        final String table = resolved['table'];
        final String docId = resolved['id'];

        if (cleaned is Map<String, dynamic>) {
          final payload = Map<String, dynamic>.from(cleaned);
          payload['id'] = docId;
          await _client.from(table).upsert(payload);
        }
      } else if (type == 'field_or_subdoc') {
        final String table = resolved['table'];
        final String docId = resolved['id'];
        final String field = resolved['field'];

        await _client.from(table).update({
          field: cleaned,
          'updatedAt': DateTime.now().toIso8601String(),
        }).eq('id', docId);
      } else if (type == 'nested') {
        final String table = resolved['table'];
        final String qId = resolved['id'];
        final String uid = resolved['subId'];

        if (cleaned is Map<String, dynamic>) {
          final payload = Map<String, dynamic>.from(cleaned);
          payload['id'] = '${qId}_$uid';
          payload['quizId'] = qId;
          payload['studentId'] = uid;
          await _client.from(table).upsert(payload);
        }
      }
    } catch (e) {
      debugPrint('SupabaseDatabaseRef.set error on path "$path": $e');
      rethrow;
    }
  }

  /// Update document fields or multi-path updates
  Future<void> update(Map<String, dynamic> value) async {
    final resolved = _resolvePath();
    final type = resolved['type'];
    final cleaned = _cleanPayload(value) as Map<String, dynamic>;

    try {
      if (type == 'root') {
        for (final entry in cleaned.entries) {
          final subRef = SupabaseDatabaseRef(entry.key);
          if (entry.value == null) {
            await subRef.remove();
          } else if (entry.value is Map) {
            await subRef.update(Map<String, dynamic>.from(entry.value as Map));
          } else {
            await subRef.set(entry.value);
          }
        }
        return;
      }

      if (type == 'document') {
        final String table = resolved['table'];
        final String docId = resolved['id'];

        await _client.from(table).update({
          ...cleaned,
          'updatedAt': DateTime.now().toIso8601String(),
        }).eq('id', docId);
      } else if (type == 'collection') {
        final String table = resolved['table'];
        final docId = cleaned['id']?.toString();
        if (docId != null) {
          await _client.from(table).upsert({
            ...cleaned,
            'updatedAt': DateTime.now().toIso8601String(),
          });
        }
      }
    } catch (e) {
      debugPrint('SupabaseDatabaseRef.update error on path "$path": $e');
      rethrow;
    }
  }

  /// Remove document
  Future<void> remove() async {
    final resolved = _resolvePath();
    final type = resolved['type'];

    try {
      if (type == 'document') {
        final String table = resolved['table'];
        final String docId = resolved['id'];

        if (table == 'attendance') {
          await _client
              .from(table)
              .delete()
              .or('id.eq.$docId,sessionId.eq.$docId,session_id.eq.$docId');
        } else if (table == 'marks') {
          await _client
              .from(table)
              .delete()
              .or('id.eq.$docId,sheetId.eq.$docId,sheet_id.eq.$docId');
        } else {
          await _client.from(table).delete().eq('id', docId);
        }
      } else if (type == 'nested') {
        final String table = resolved['table'];
        final String qId = resolved['id'];
        await _client.from(table).delete().eq('quizId', qId);
      }
    } catch (e) {
      debugPrint('SupabaseDatabaseRef.remove error on path "$path": $e');
      rethrow;
    }
  }

  /// Real-time stream of changes (matches Firebase .onValue)
  Stream<SupabaseDatabaseEvent> get onValue {
    final resolved = _resolvePath();
    final type = resolved['type'];
    final controller = StreamController<SupabaseDatabaseEvent>.broadcast();

    // Initial query
    get().then((initial) {
      if (!controller.isClosed) {
        controller.add(SupabaseDatabaseEvent(initial));
      }
    }).catchError((e) {
      debugPrint('Error getting initial data for onValue ($path): $e');
    });

    // Realtime subscription via Supabase stream
    StreamSubscription? sub;
    try {
      final String? table = resolved['table'];
      if (table != null) {
        final stream = _client.from(table).stream(primaryKey: ['id']);
        sub = stream.listen((rows) {
          if (controller.isClosed) return;

          if (type == 'collection') {
            final map = <String, dynamic>{};
            for (final row in rows) {
              final id = (row['id'] ??
                      row['courseId'] ??
                      row['sessionId'] ??
                      row['sheetId'] ??
                      row['quizId'])
                  ?.toString();
              if (id != null) {
                map[id] = Map<String, dynamic>.from(row);
              }
            }
            controller.add(
              SupabaseDatabaseEvent(
                SupabaseDataSnapshot(map.isEmpty ? null : map, key),
              ),
            );
          } else if (type == 'document') {
            final docId = resolved['id'];
            final match = rows.firstWhere(
              (r) =>
                  r['id']?.toString() == docId ||
                  r['sessionId']?.toString() == docId ||
                  r['sheetId']?.toString() == docId,
              orElse: () => null,
            );
            controller.add(
              SupabaseDatabaseEvent(
                SupabaseDataSnapshot(
                  match != null ? Map<String, dynamic>.from(match) : null,
                  docId,
                ),
              ),
            );
          }
        }, onError: (err) {
          debugPrint('Realtime stream error on $table: $err');
        });
      }
    } catch (e) {
      debugPrint('Failed to attach realtime stream on "$path": $e');
    }

    controller.onCancel = () {
      sub?.cancel();
    };

    return controller.stream;
  }
}

/// Compatibility class replacing FirebaseDatabase
class SupabaseDatabase {
  SupabaseDatabase._();
  static final SupabaseDatabase instance = SupabaseDatabase._();

  SupabaseDatabaseRef ref([String path = '']) {
    return SupabaseDatabaseRef(path);
  }
}

/// ServerValue helper
class ServerValue {
  static const Map<String, String> timestamp = {'.sv': 'timestamp'};
}
