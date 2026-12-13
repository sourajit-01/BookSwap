import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Read state is local to the signed-in account on this installation. It is
/// deliberately not a delivery/read receipt visible to the other participant.
class ChatSeenState extends ChangeNotifier {
  ChatSeenState({required this.read, required this.write});

  static final _prefs = SharedPreferencesAsync();
  static final instance =
      ChatSeenState(read: _prefs.getInt, write: _prefs.setInt);
  final Future<int?> Function(String key) read;
  final Future<void> Function(String key, int value) write;
  final _seen = <String, DateTime>{};
  final _loaded = <String>{};
  final _loads = <String, Future<void>>{};

  String _key(String uid, String conversationId) =>
      'bookswap.chat.seen.v1.$uid.$conversationId';

  DateTime? lastSeen(String uid, String conversationId) =>
      _seen[_key(uid, conversationId)];

  Future<void> load(String uid, String conversationId) {
    final key = _key(uid, conversationId);
    if (_loaded.contains(key)) return Future<void>.value();
    return _loads.putIfAbsent(key, () async {
      try {
        final previous = await read(key);
        if (previous != null) {
          final local = DateTime.fromMillisecondsSinceEpoch(
            previous,
            isUtc: true,
          );
          final current = _seen[key];
          if (current == null || local.isAfter(current)) _seen[key] = local;
        }
      } catch (_) {
        // Read indicators still work for the open session without local disk.
      } finally {
        _loaded.add(key);
        _loads.remove(key);
        notifyListeners();
      }
    });
  }

  bool isUnread({
    required String uid,
    required String conversationId,
    required String senderUid,
    required DateTime? sentAt,
  }) {
    final key = _key(uid, conversationId);
    if (!_loaded.contains(key) ||
        senderUid.isEmpty ||
        senderUid == uid ||
        sentAt == null) {
      return false;
    }
    final seen = _seen[key];
    return seen == null || sentAt.isAfter(seen);
  }

  Future<void> markSeen(
    String uid,
    String conversationId,
    DateTime sentAt,
  ) async {
    await load(uid, conversationId);
    final key = _key(uid, conversationId);
    final seen = _seen[key];
    if (seen != null && !sentAt.isAfter(seen)) return;
    _seen[key] = sentAt;
    notifyListeners();
    try {
      await write(key, sentAt.millisecondsSinceEpoch);
    } catch (_) {
      // Session-level state remains valid if the platform cache is unavailable.
    }
  }
}

bool chatMatches(String query, List<String> fields) {
  final words = query
      .trim()
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty);
  final haystack = fields.join(' ').toLowerCase();
  return words.every(haystack.contains);
}
