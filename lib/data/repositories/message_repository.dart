import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/message.dart';

class MessageRepository {
  static const String boxName = 'messages_box';
  final Box<Message> _box;

  MessageRepository(this._box);

  static Future<MessageRepository> init() async {
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(MessageAdapter());
    }
    final box = await Hive.openBox<Message>(boxName);
    return MessageRepository(box);
  }

  /// Adds a message if it does not already exist (idempotent for loop prevention).
  /// Returns true if added, false if it was already known.
  Future<bool> addMessage(Message message) async {
    if (hasMessage(message.messageId)) {
      return false;
    }
    await _box.put(message.messageId, message);
    return true;
  }

  /// O(1) existence check by messageId
  bool hasMessage(String messageId) {
    return _box.containsKey(messageId);
  }

  /// Returns all messages sorted by timestamp descending (newest first)
  List<Message> getAllMessages() {
    final list = _box.values.toList();
    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }

  /// Returns public board messages (excluding 1-on-1 private DMs)
  List<Message> getPublicBoardMessages({String channel = '#all'}) {
    final all = getAllMessages().where((msg) => !msg.isDirectMessage).toList();
    if (channel == '#all' || channel.isEmpty) {
      return all;
    }
    return all.where((msg) => msg.channel.toLowerCase() == channel.toLowerCase()).toList();
  }

  /// Returns private 1-on-1 Direct Messages between current device and peer device,
  /// oldest first so the DM thread reads like a chat.
  List<Message> getDirectMessagesWithPeer(String currentDeviceId, String peerDeviceId) {
    final all = _box.values.where((msg) => msg.isDirectMessage).where((msg) {
      return (msg.authorId == currentDeviceId && msg.recipientId == peerDeviceId) ||
          (msg.authorId == peerDeviceId && msg.recipientId == currentDeviceId);
    }).toList();
    all.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return all;
  }

  /// Returns set of unique node IDs with whom user has active DM threads
  Set<String> getDirectMessagePeers(String currentDeviceId) {
    final peers = <String>{};
    for (final msg in _box.values) {
      if (msg.isDirectMessage) {
        if (msg.authorId == currentDeviceId && msg.recipientId != null) {
          peers.add(msg.recipientId!);
        } else if (msg.recipientId == currentDeviceId) {
          peers.add(msg.authorId);
        }
      }
    }
    return peers;
  }

  /// Searches public board messages by query string
  List<Message> searchMessages(String query, {String channel = '#all'}) {
    final channelFiltered = getPublicBoardMessages(channel: channel);
    if (query.trim().isEmpty) {
      return channelFiltered;
    }
    final q = query.toLowerCase();
    return channelFiltered.where((msg) {
      return msg.content.toLowerCase().contains(q) ||
          msg.authorId.toLowerCase().contains(q) ||
          msg.channel.toLowerCase().contains(q);
    }).toList();
  }

  /// Purges messages older than maxAge duration (TTL management)
  Future<int> purgeExpiredMessages(Duration maxAge) async {
    final cutoff = DateTime.now().subtract(maxAge).millisecondsSinceEpoch;
    final expiredKeys = <String>[];

    for (final entry in _box.toMap().entries) {
      if (entry.value.timestamp < cutoff) {
        expiredKeys.add(entry.key.toString());
      }
    }

    await _box.deleteAll(expiredKeys);
    return expiredKeys.length;
  }

  /// Returns set of all known message IDs for sync handshake
  Set<String> getMessageIds() {
    return _box.keys.cast<String>().toSet();
  }

  /// Gets messages matching a list of message IDs
  List<Message> getMessagesByIds(List<String> ids) {
    final result = <Message>[];
    for (final id in ids) {
      final msg = _box.get(id);
      if (msg != null) {
        result.add(msg);
      }
    }
    return result;
  }

  /// Total stored message count
  int get count => _box.length;

  /// Clears all stored messages
  Future<void> clearAll() async {
    await _box.clear();
  }

  /// Listenable stream for UI updates whenever box changes
  ValueListenable<Box<Message>> get listenable => _box.listenable();
}
