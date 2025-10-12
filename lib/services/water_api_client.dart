import 'dart:convert';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Client to fetch water-level time series from PAGASA Flood Forecasting API.
class WaterApiClient {
  final Uri base;
  final http.Client _client;

  WaterApiClient({
    String baseUrl =
        'https://pasig-marikina-tullahanffws.pagasa.dost.gov.ph',
    http.Client? client,
  })  : base = Uri.parse(baseUrl),
        _client = client ?? http.Client();

  Uri get detailListUri => base.resolve('/water/detail_list.do');

  /// Fetch detail_list for a specific station code (obscd) and timestamp ymdhm.
  /// [ymdhm] must be in YYYYMMDDHHmm format.
  /// Returns a JSON array of objects with fields including `timestr` and `wl`.
  Future<List<Map<String, dynamic>>> fetchDetail(
      String obscd, String ymdhm) async {
    debugPrint('📡 WaterApiClient: Fetching detail_list for obscd=$obscd, ymdhm=$ymdhm');
    debugPrint('📡 WaterApiClient: POST ${detailListUri}');

    try {
      final response = await _client.post(detailListUri,
          headers: {
            'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
            'X-Requested-With': 'XMLHttpRequest',
            'isajax': 'true',
          },
          body: {
            'obscd': obscd,
            'ymdhm': ymdhm,
          }).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          debugPrint('⏱️ WaterApiClient: Request timed out after 30 seconds');
          throw TimeoutException('Request timed out after 30 seconds');
        },
      );

      debugPrint('📡 WaterApiClient: Response status: ${response.statusCode}');

      if (response.statusCode != 200) {
        final errorMsg = 'detail_list returned ${response.statusCode}: ${response.body}';
        debugPrint('❌ WaterApiClient: $errorMsg');
        throw http.ClientException(errorMsg);
      }

      final decoded = json.decode(response.body);
      if (decoded is List) {
        debugPrint('✅ WaterApiClient: Successfully decoded ${decoded.length} items');
        return List<Map<String, dynamic>>.from(
            decoded.map((e) => Map<String, dynamic>.from(e)));
      }
      throw const FormatException('Unexpected JSON structure from detail_list');
    } catch (e) {
      debugPrint('❌ WaterApiClient: Exception during fetchDetail: $e');
      rethrow;
    }
  }

  /// Helper to format [DateTime] to ymdhm (YYYYMMDDHHmm).
  static String formatYmdhm(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.year.toString().padLeft(4, '0')}${two(dt.month)}${two(dt.day)}${two(dt.hour)}${two(dt.minute)}';
  }

  /// Fetch the most recent [count] samples for [obscd].
  /// The API returns many entries for a given timestamp; we request the current
  /// hour and then keep only the latest [count] readings sorted ascending.
  /// This uses the device's current time, and does not employ a strict PHT.
  Future<List<Map<String, dynamic>>> fetchRecent(String obscd, int count) async {
    // Align to the most recent completed 10-minute slot before "now".
    final now = DateTime.now().subtract(const Duration(minutes: 10));
    final latest = DateTime(now.year, now.month, now.day, now.hour,
        (now.minute ~/ 10) * 10);
    final ymdhm = formatYmdhm(latest);

    final list = await fetchDetail(obscd, ymdhm);
    list.sort(
        (a, b) => a['timestr'].toString().compareTo(b['timestr'].toString()));

    final filtered = list.where((item) {
      final timestr = item['timestr']?.toString();
      if (timestr == null) return false;
      try {
        final dt = DateTime.parse(timestr.replaceFirst(' ', 'T'));
        return !dt.isAfter(latest);
      } catch (_) {
        return false;
      }
    }).toList();

    return filtered.length > count
        ? filtered.sublist(filtered.length - count)
        : filtered;
  }

  /// Fetch points for a station across a range [start, end] inclusive.
  /// The server returns timestamped samples around the provided [ymdhm].
  /// We call [fetchDetail] stepping backwards by [stepMinutes] and aggregate
  /// the merged samples into buckets aligned to that same interval using the
  /// latest sample within each bucket.
  Future<List<Map<String, dynamic>>> fetchRange(
    String obscd,
    DateTime start,
    DateTime end, {
    int stepMinutes = 60,
  }) async {
    if (!start.isBefore(end) && !start.isAtSameMomentAs(end)) {
      throw ArgumentError('start must be <= end');
    }

    final seen = <String>{};
    final merged = <Map<String, dynamic>>[];

    DateTime cursor = end.toUtc();
    final startUtc = start.toUtc();

    // iterate from end backwards to start to keep most-recent-first
    while (!cursor.isBefore(startUtc)) {
      final ymdhm = formatYmdhm(cursor);
      try {
        final list = await fetchDetail(obscd, ymdhm);
        for (final item in list) {
          final timestr = item['timestr']?.toString();
          if (timestr == null) continue;
          if (seen.add(timestr)) {
            merged.add(item);
          }
        }
      } catch (_) {
        // ignore individual errors
      }

      cursor = cursor.subtract(Duration(minutes: stepMinutes));
      // safety guard: avoid infinite loops
      if (merged.length > 10000) break;
    }

    // sort ascending by timestr
    merged.sort((a, b) => a['timestr'].toString().compareTo(b['timestr'].toString()));

    final Map<String, Map<String, dynamic>> buckets = {};
    for (final item in merged) {
      final timestr = item['timestr']?.toString();
      if (timestr == null) continue;
      DateTime? dt;
      try {
        dt = DateTime.parse(timestr.replaceFirst(' ', 'T'));
      } catch (_) {
        continue;
      }
      final bucket = DateTime.utc(
          dt.year, dt.month, dt.day, dt.hour, dt.minute - dt.minute % stepMinutes);
      final key = bucket.toIso8601String();
      if (!buckets.containsKey(key)) {
        buckets[key] = item;
      } else {
        final existing = buckets[key]!['timestr']?.toString() ?? '';
        if (timestr.compareTo(existing) > 0) {
          buckets[key] = item;
        }
      }
    }

    final startBucket = DateTime.utc(startUtc.year, startUtc.month, startUtc.day,
        startUtc.hour, startUtc.minute - startUtc.minute % stepMinutes);
    final endUtc = end.toUtc();
    final endBucket = DateTime.utc(endUtc.year, endUtc.month, endUtc.day,
        endUtc.hour, endUtc.minute - endUtc.minute % stepMinutes);

    final result = buckets.entries.where((entry) {
      final bucket = DateTime.parse(entry.key);
      return !bucket.isBefore(startBucket) && !bucket.isAfter(endBucket);
    }).toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return result.map((e) => e.value).toList();
  }

  void close() => _client.close();
}
