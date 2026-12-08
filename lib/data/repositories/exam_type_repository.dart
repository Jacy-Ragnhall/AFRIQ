import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/exam_type.dart';

/// Reads and writes the editable examination types.
///
/// Offline-first like the past-paper bank: the list is cached on the device
/// after each fetch, so pickers and labels work with no connection. Writes are
/// admin-only (enforced by row-level security).
class ExamTypeRepository {
  ExamTypeRepository(this._client);

  final SupabaseClient _client;

  static const String _cacheKey = 'exam_types_cache';

  /// Fetches the list from the server, refreshing the cache and the sync
  /// [ExamTypeRegistry]. Falls back to the cache, then the built-ins, offline.
  Future<List<ExamType>> fetch() async {
    try {
      final rows = await _client.from('exam_types').select().order('sort_order');
      final types = rows
          .map((r) => ExamType.fromRow(Map<String, dynamic>.from(r)))
          .whereType<ExamType>()
          .toList();
      if (types.isNotEmpty) {
        ExamTypeRegistry.replaceAll(types);
        await _writeCache(types);
      }
      return types;
    } catch (_) {
      final cached = await loadCache();
      return cached.isNotEmpty ? cached : ExamType.builtIns;
    }
  }

  /// Creates or updates a type. The wire is the primary key, so an existing wire
  /// is edited in place.
  Future<void> upsert(ExamType type) async {
    await _client.from('exam_types').upsert({
      'wire': type.wire,
      'label': type.label.trim(),
      'short_label': type.shortLabel.trim(),
      'sort_order': type.sortOrder,
      'active': type.active,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  /// Toggles a type's visibility (its `active` flag) without touching its
  /// label or ordering — the light-touch alternative to a full [upsert].
  Future<void> setActive(String wire, {required bool active}) async {
    await _client.from('exam_types').update({
      'active': active,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('wire', wire);
  }

  /// Persists the list as JSON under [_cacheKey] for the offline fallback.
  Future<void> _writeCache(List<ExamType> types) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _cacheKey,
      jsonEncode(types.map((t) => t.toJson()).toList()),
    );
  }

  /// Reads the cached list (used offline and to seed the registry at startup).
  static Future<List<ExamType>> loadCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null) return const [];
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      return list.map(ExamType.fromRow).whereType<ExamType>().toList();
    } catch (_) {
      return const [];
    }
  }

  /// Seeds the sync registry from the on-device cache, so labels resolve on the
  /// first frame even before the network fetch returns. Called once at startup.
  static Future<void> initRegistry() async {
    final cached = await loadCache();
    if (cached.isNotEmpty) ExamTypeRegistry.replaceAll(cached);
  }
}
