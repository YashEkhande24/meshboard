import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'package:uuid/uuid.dart';
import '../data/models/message.dart';
import '../data/repositories/message_repository.dart';
import 'encryption_service.dart';

class MeshAnalytics {
  final int totalRelayed;
  final int duplicatesAbsorbed;
  final int syncHandshakes;
  final int activePeers;

  MeshAnalytics({
    required this.totalRelayed,
    required this.duplicatesAbsorbed,
    required this.syncHandshakes,
    required this.activePeers,
  });
}

class MeshService {
  static const String serviceId = 'com.meshboard.app';
  static const Strategy strategy = Strategy.P2P_CLUSTER;

  final MessageRepository _repository;
  final String _deviceId;

  final Set<String> _connectedEndpoints = {};
  final Map<String, String> _endpointNodeIds = {}; // endpointId -> nodeDeviceId
  final ValueNotifier<int> connectedPeersCountNotifier = ValueNotifier<int>(0);

  /// Connected peers as nodeDeviceId -> endpointId. Node ids are stable across
  /// sessions (they are the peer's persisted device UUID) whereas endpoint ids
  /// are regenerated on every Nearby connection, so all addressing/encryption
  /// must key off the node id.
  final ValueNotifier<Map<String, String>> connectedPeerNodesNotifier =
      ValueNotifier<Map<String, String>>(const {});

  bool _isRunning = false;

  int _totalRelayed = 0;
  int _duplicatesAbsorbed = 0;
  int _syncHandshakes = 0;

  final ValueNotifier<MeshAnalytics> analyticsNotifier = ValueNotifier<MeshAnalytics>(
    MeshAnalytics(totalRelayed: 0, duplicatesAbsorbed: 0, syncHandshakes: 0, activePeers: 0),
  );

  MeshService(this._repository, this._deviceId);

  Set<String> get connectedEndpoints => Set.unmodifiable(_connectedEndpoints);

  /// Stable node device ids of currently connected peers.
  Set<String> get connectedNodeIds => connectedPeerNodesNotifier.value.keys.toSet();

  String? endpointIdForNode(String nodeId) => connectedPeerNodesNotifier.value[nodeId];

  bool get isRunning => _isRunning;

  void _syncPeerState() {
    connectedPeersCountNotifier.value = _connectedEndpoints.length;

    final nodes = <String, String>{};
    for (final endpointId in _connectedEndpoints) {
      final nodeId = _endpointNodeIds[endpointId];
      if (nodeId != null && nodeId.isNotEmpty && nodeId != _deviceId) {
        nodes[nodeId] = endpointId;
      }
    }
    connectedPeerNodesNotifier.value = Map.unmodifiable(nodes);

    _updateAnalytics();
  }

  void _updateAnalytics() {
    analyticsNotifier.value = MeshAnalytics(
      totalRelayed: _totalRelayed,
      duplicatesAbsorbed: _duplicatesAbsorbed,
      syncHandshakes: _syncHandshakes,
      activePeers: _connectedEndpoints.length,
    );
  }

  Future<void> startMesh() async {
    if (WidgetsBinding.instance.runtimeType.toString().contains('TestWidgetsFlutterBinding')) {
      return;
    }
    if (_isRunning) return;
    _isRunning = true;
    try {
      // Nearby throws if advertising/discovery is already active from a
      // previous (e.g. backgrounded) session, so reset first.
      await _stopNearby();
      await _startAdvertising();
      await _startDiscovery();
    } catch (e) {
      _isRunning = false;
      debugPrint('Error starting mesh service: $e');
      rethrow;
    }
  }

  /// Restart advertising/discovery, e.g. after the app returns to foreground or
  /// permissions were granted late.
  Future<void> restartMesh() async {
    _isRunning = false;
    await startMesh();
  }

  Future<void> _stopNearby() async {
    try {
      await Nearby().stopAdvertising();
    } catch (_) {}
    try {
      await Nearby().stopDiscovery();
    } catch (_) {}
  }

  Future<void> stopMesh() async {
    _isRunning = false;
    try {
      await _stopNearby();
      await Nearby().stopAllEndpoints();
      _connectedEndpoints.clear();
      _endpointNodeIds.clear();
      _syncPeerState();
    } catch (e) {
      debugPrint('Error stopping mesh service: $e');
    }
  }

  void dispose() {
    connectedPeersCountNotifier.dispose();
    connectedPeerNodesNotifier.dispose();
    analyticsNotifier.dispose();
  }

  Future<void> _startAdvertising() async {
    await Nearby().startAdvertising(
      _deviceId,
      strategy,
      serviceId: serviceId,
      onConnectionInitiated: _onConnectionInitiated,
      onConnectionResult: _onConnectionResult,
      onDisconnected: _onDisconnected,
    );
  }

  Future<void> _startDiscovery() async {
    await Nearby().startDiscovery(
      _deviceId,
      strategy,
      serviceId: serviceId,
      onEndpointFound: (String endpointId, String name, String serviceId) async {
        debugPrint('Endpoint found: $endpointId ($name)');
        _endpointNodeIds[endpointId] = name;

        if (name == _deviceId) return;
        if (_connectedEndpoints.contains(endpointId)) return;

        // Both peers advertise *and* discover, so both would call
        // requestConnection at the same time and Nearby rejects the crossing
        // requests. Deterministically let only the lower node id initiate; the
        // other side accepts via onConnectionInitiated.
        if (_deviceId.compareTo(name) > 0) {
          debugPrint('Waiting for $name to initiate the connection');
          return;
        }

        try {
          await Nearby().requestConnection(
            _deviceId,
            endpointId,
            onConnectionInitiated: _onConnectionInitiated,
            onConnectionResult: _onConnectionResult,
            onDisconnected: _onDisconnected,
          );
        } catch (e) {
          debugPrint('Error requesting connection to $endpointId: $e');
        }
      },
      onEndpointLost: (String? endpointId) {
        debugPrint('Endpoint lost: $endpointId');
        if (endpointId == null) return;
        if (_connectedEndpoints.contains(endpointId)) return;
        _endpointNodeIds.remove(endpointId);
      },
    );
  }

  void _onConnectionInitiated(String endpointId, ConnectionInfo info) async {
    debugPrint('Connection initiated with $endpointId (${info.endpointName})');
    _endpointNodeIds[endpointId] = info.endpointName;
    try {
      await Nearby().acceptConnection(
        endpointId,
        onPayLoadRecieved: (String endId, Payload payload) {
          _onPayloadReceived(endId, payload);
        },
      );
    } catch (e) {
      debugPrint('Error accepting connection from $endpointId: $e');
    }
  }

  void _onConnectionResult(String endpointId, Status status) {
    debugPrint('Connection result with $endpointId: ${status.name}');
    if (status == Status.CONNECTED) {
      _connectedEndpoints.add(endpointId);
      _syncPeerState();
      _sendSyncRequest(endpointId);
    } else {
      _connectedEndpoints.remove(endpointId);
      _endpointNodeIds.remove(endpointId);
      _syncPeerState();
    }
  }

  void _onDisconnected(String endpointId) {
    debugPrint('Disconnected from $endpointId');
    _connectedEndpoints.remove(endpointId);
    _endpointNodeIds.remove(endpointId);
    _syncPeerState();
  }

  // --- Epidemic Routing Payload Handler ---

  void _onPayloadReceived(String endpointId, Payload payload) {
    if (payload.type == PayloadType.BYTES && payload.bytes != null) {
      try {
        final jsonString = utf8.decode(payload.bytes!);
        final data = jsonDecode(jsonString) as Map<String, dynamic>;
        final type = data['type'] as String?;

        switch (type) {
          case 'sync_request':
            _syncHandshakes++;
            _updateAnalytics();
            _handleSyncRequest(endpointId, data);
            break;
          case 'sync_response':
            _handleSyncResponse(data);
            break;
          case 'new_message':
            _handleNewMessage(endpointId, data);
            break;
          default:
            debugPrint('Unknown payload type: $type');
        }
      } catch (e) {
        debugPrint('Error processing payload from $endpointId: $e');
      }
    }
  }

  void _sendSyncRequest(String endpointId) {
    final knownIds = _repository.getMessageIds().toList();
    final payloadMap = {
      'type': 'sync_request',
      'knownIds': knownIds,
    };
    _sendJsonPayload(endpointId, payloadMap);
  }

  void _handleSyncRequest(String endpointId, Map<String, dynamic> data) {
    final peerKnownIdsList = (data['knownIds'] as List?)?.cast<String>() ?? [];
    final peerKnownIds = peerKnownIdsList.toSet();

    final myIds = _repository.getMessageIds();
    final missingIdsForPeer = myIds.difference(peerKnownIds);

    if (missingIdsForPeer.isEmpty) return;

    final missingMessages = _repository.getMessagesByIds(missingIdsForPeer.toList());

    const batchSize = 50;
    for (var i = 0; i < missingMessages.length; i += batchSize) {
      final end = (i + batchSize < missingMessages.length) ? i + batchSize : missingMessages.length;
      final batch = missingMessages.sublist(i, end);

      final payloadMap = {
        'type': 'sync_response',
        'messages': batch.map((m) => m.toJson()).toList(),
      };
      _sendJsonPayload(endpointId, payloadMap);
    }
  }

  void _handleSyncResponse(Map<String, dynamic> data) async {
    final rawMessages = data['messages'] as List?;
    if (rawMessages == null) return;

    for (final item in rawMessages) {
      final jsonMap = item as Map<String, dynamic>;
      final msg = Message.fromJson(jsonMap);

      if (!_repository.hasMessage(msg.messageId)) {
        await _repository.addMessage(msg);
        _totalRelayed++;
      } else {
        _duplicatesAbsorbed++;
      }
    }
    _updateAnalytics();
  }

  void _handleNewMessage(String fromEndpointId, Map<String, dynamic> data) async {
    final msgJson = data['message'] as Map<String, dynamic>?;
    if (msgJson == null) return;

    var msg = Message.fromJson(msgJson);
    if (!_repository.hasMessage(msg.messageId)) {
      // Increment hop count for store-and-forward relay tracing
      msg = msg.copyWithIncrementedHops();
      await _repository.addMessage(msg);
      _totalRelayed++;
      _updateAnalytics();

      final updatedData = {
        'type': 'new_message',
        'message': msg.toJson(),
      };

      // Store and forward: relay payload to all connected peers except sender
      _broadcastJsonPayload(updatedData, excludeEndpointId: fromEndpointId);
    } else {
      _duplicatesAbsorbed++;
      _updateAnalytics();
    }
  }

  /// Broadcast a newly created public board message
  Future<void> postLocalMessage(String content, {String channel = '#board-a', String? passphrase}) async {
    final encryptedContent = EncryptionService.encrypt(content, channel, passphrase: passphrase);

    final messageId = const Uuid().v4();
    final msg = Message(
      messageId: messageId,
      authorId: _deviceId,
      content: encryptedContent,
      timestamp: DateTime.now().millisecondsSinceEpoch,
      channel: channel,
      isEncrypted: true,
      hops: 0,
    );

    await _repository.addMessage(msg);

    final payloadMap = {
      'type': 'new_message',
      'message': msg.toJson(),
    };
    _broadcastJsonPayload(payloadMap);
  }

  /// Broadcast a 1-on-1 private Direct Message (DM) to recipient
  Future<void> postDirectMessage(String content, String recipientId) async {
    final encryptedContent = EncryptionService.encryptDM(content, _deviceId, recipientId);

    final messageId = const Uuid().v4();
    final msg = Message(
      messageId: messageId,
      authorId: _deviceId,
      content: encryptedContent,
      timestamp: DateTime.now().millisecondsSinceEpoch,
      channel: '#dm',
      isEncrypted: true,
      recipientId: recipientId,
      hops: 0,
    );

    await _repository.addMessage(msg);

    final payloadMap = {
      'type': 'new_message',
      'message': msg.toJson(),
    };
    _broadcastJsonPayload(payloadMap);
  }

  void _sendJsonPayload(String endpointId, Map<String, dynamic> payloadMap) {
    try {
      final jsonString = jsonEncode(payloadMap);
      final bytes = Uint8List.fromList(utf8.encode(jsonString));
      Nearby().sendBytesPayload(endpointId, bytes);
    } catch (e) {
      debugPrint('Error sending payload to $endpointId: $e');
    }
  }

  void _broadcastJsonPayload(Map<String, dynamic> payloadMap, {String? excludeEndpointId}) {
    final jsonString = jsonEncode(payloadMap);
    final bytes = Uint8List.fromList(utf8.encode(jsonString));

    // Snapshot: a failing send can trigger onDisconnected synchronously, which
    // mutates _connectedEndpoints while we iterate it.
    for (final endpointId in _connectedEndpoints.toList()) {
      if (endpointId != excludeEndpointId) {
        try {
          Nearby().sendBytesPayload(endpointId, bytes);
        } catch (e) {
          debugPrint('Error broadcasting payload to $endpointId: $e');
        }
      }
    }
  }
}
