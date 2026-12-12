import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Local-only memory store, adapted for the existing Flutter application.
class LocalMemoryStore {
  static const _storageKey = 'jarvis.local_memory.v1';
  static const _maxEntries = 100;
  static const _maxTextLength = 500;

  Future<void> remember(String text) async {
    final clean = _sanitize(text);
    if (clean.isEmpty) throw ArgumentError('Memory text is empty or sensitive.');
    final prefs = await SharedPreferences.getInstance();
    final entries = _readEntries(prefs);
    if (entries.any((entry) =>
        (entry['text'] as String).toLowerCase() == clean.toLowerCase())) return;
    entries.add({'text': clean, 'createdAt': DateTime.now().toUtc().toIso8601String()});
    final bounded = entries.length > _maxEntries
        ? entries.sublist(entries.length - _maxEntries) : entries;
    await prefs.setString(_storageKey, jsonEncode(bounded));
  }

  Future<List<String>> search(String query, {int limit = 5}) async {
    final terms = _terms(query);
    if (terms.isEmpty) return const [];
    final entries = _readEntries(await SharedPreferences.getInstance());
    final scored = <({int score, int index, String text})>[];
    for (var i = 0; i < entries.length; i++) {
      final text = entries[i]['text'] as String? ?? '';
      final haystack = text.toLowerCase();
      final score = terms.where(haystack.contains).length;
      if (score > 0) scored.add((score: score, index: i, text: text));
    }
    scored.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : b.index.compareTo(a.index);
    });
    return scored.take(limit).map((item) => item.text).toList();
  }

  Future<void> forgetAll() async {
    await (await SharedPreferences.getInstance()).remove(_storageKey);
  }

  List<Map<String, dynamic>> _readEntries(SharedPreferences prefs) {
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded.whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .where((item) => item['text'] is String).toList();
    } on FormatException {
      return [];
    }
  }

  List<String> _terms(String value) => value.toLowerCase()
      .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
      .where((word) => word.length >= 3).toSet().toList();

  String _sanitize(String value) {
    final clean = value.replaceAll(RegExp(r'[<>\[\]{}]'), ' ')
        .replaceAll(RegExp(r'[\x00-\x1F]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.isEmpty) return '';
    final sensitive = RegExp(
      r'(password|passcode|парол|рамз|otp|pin-код|пин-код|verification code|коди тасдиқ)',
      caseSensitive: false,
    );
    if (sensitive.hasMatch(clean)) return '';
    return clean.length > _maxTextLength ? clean.substring(0, _maxTextLength) : clean;
  }
}
