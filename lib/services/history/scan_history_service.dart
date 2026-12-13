import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/neuroguard_constants.dart';
import '../../models/scan_record.dart';

/// Persists analyzed MRI summaries locally using `shared_preferences`.
class ScanHistoryService {
  const ScanHistoryService();

  Future<List<ScanRecord>> loadRecords() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(NeuroGuardConstants.historyStorageKey);
    if (raw == null || raw.isEmpty) return <ScanRecord>[];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final records = <ScanRecord>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          records.add(ScanRecord.fromJson(item));
        }
      }
      records.sort((a, b) => b.analyzedAt.compareTo(a.analyzedAt));
      return records;
    } catch (_) {
      return <ScanRecord>[];
    }
  }

  /// Inserts or replaces a record at the front of local history.
  /// Automatically trims oldest items when exceeding `maxSavedScans` or storage quota.
  Future<List<ScanRecord>> saveRecord(ScanRecord record) async {
    final existing = await loadRecords();
    final updated = <ScanRecord>[
      record,
      ...existing.where((r) => r.id != record.id),
    ];

    if (updated.length > NeuroGuardConstants.maxSavedScans) {
      updated.removeRange(NeuroGuardConstants.maxSavedScans, updated.length);
    }

    await _persistWithQuotaTrim(updated);
    return updated;
  }

  Future<List<ScanRecord>> deleteRecord(String id) async {
    final existing = await loadRecords();
    final updated = existing.where((r) => r.id != id).toList();
    await _persistWithQuotaTrim(updated);
    return updated;
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(NeuroGuardConstants.historyStorageKey);
  }

  Future<void> _persistWithQuotaTrim(List<ScanRecord> records) async {
    final prefs = await SharedPreferences.getInstance();
    final working = List<ScanRecord>.from(records);

    while (working.isNotEmpty) {
      try {
        final encoded = jsonEncode(working.map((r) => r.toJson()).toList());
        await prefs.setString(NeuroGuardConstants.historyStorageKey, encoded);
        return;
      } catch (_) {
        // Evict the oldest saved scan if browser localStorage quota is hit.
        working.removeLast();
      }
    }
    await prefs.remove(NeuroGuardConstants.historyStorageKey);
  }
}
