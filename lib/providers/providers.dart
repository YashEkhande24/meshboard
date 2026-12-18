import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/message.dart';
import '../data/repositories/message_repository.dart';
import '../services/identity_service.dart';
import '../services/mesh_service.dart';

final messageRepositoryProvider = Provider<MessageRepository>((ref) {
  throw UnimplementedError('Initialize messageRepositoryProvider in ProviderScope overrides');
});

final identityServiceProvider = Provider<IdentityService>((ref) {
  throw UnimplementedError('Initialize identityServiceProvider in ProviderScope overrides');
});

final deviceIdProvider = Provider<String>((ref) {
  final identityService = ref.watch(identityServiceProvider);
  return identityService.getOrCreateDeviceId();
});

class UserAliasNotifier extends Notifier<String> {
  @override
  String build() {
    final identityService = ref.watch(identityServiceProvider);
    return identityService.getUserAlias();
  }

  void setAlias(String alias) => state = alias;
}

final userAliasProvider = NotifierProvider<UserAliasNotifier, String>(UserAliasNotifier.new);

class ThemeModeNotifier extends Notifier<String> {
  @override
  String build() {
    final identityService = ref.watch(identityServiceProvider);
    return identityService.getThemeMode();
  }

  void setTheme(String mode) => state = mode;
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, String>(ThemeModeNotifier.new);

class SelectedChannelNotifier extends Notifier<String> {
  @override
  String build() => '#board-a';

  void setChannel(String channel) => state = channel;
}

final selectedChannelProvider = NotifierProvider<SelectedChannelNotifier, String>(SelectedChannelNotifier.new);

class SelectedDmPeerNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setPeer(String? peerId) => state = peerId;
}

final selectedDmPeerProvider = NotifierProvider<SelectedDmPeerNotifier, String?>(SelectedDmPeerNotifier.new);

class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String query) => state = query;
}

final searchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(SearchQueryNotifier.new);

final meshServiceProvider = Provider<MeshService>((ref) {
  final repository = ref.watch(messageRepositoryProvider);
  final deviceId = ref.watch(deviceIdProvider);
  final service = MeshService(repository, deviceId);
  ref.onDispose(service.dispose);
  return service;
});

/// Connected peers as stable nodeDeviceId -> transient endpointId.
final connectedPeerNodesProvider = StreamProvider.autoDispose<Map<String, String>>((ref) {
  final meshService = ref.watch(meshServiceProvider);
  return meshService.connectedPeerNodesNotifier.toStream();
});

/// Peers that have an existing DM thread stored locally.
final dmPeersProvider = StreamProvider.autoDispose<List<String>>((ref) {
  final repo = ref.watch(messageRepositoryProvider);
  final deviceId = ref.watch(deviceIdProvider);

  final controller = StreamController<List<String>>.broadcast();

  void update() {
    if (!controller.isClosed) {
      controller.add(repo.getDirectMessagePeers(deviceId).toList());
    }
  }

  update();

  final listenable = repo.listenable;
  listenable.addListener(update);

  ref.onDispose(() {
    listenable.removeListener(update);
    controller.close();
  });

  return controller.stream;
});

/// Number of messages currently held in local storage.
final storedMessageCountProvider = StreamProvider.autoDispose<int>((ref) {
  final repo = ref.watch(messageRepositoryProvider);

  final controller = StreamController<int>.broadcast();

  void update() {
    if (!controller.isClosed) {
      controller.add(repo.count);
    }
  }

  update();

  final listenable = repo.listenable;
  listenable.addListener(update);

  ref.onDispose(() {
    listenable.removeListener(update);
    controller.close();
  });

  return controller.stream;
});

final connectedPeersProvider = StreamProvider.autoDispose<int>((ref) {
  final meshService = ref.watch(meshServiceProvider);
  return meshService.connectedPeersCountNotifier.toStream();
});

final meshAnalyticsProvider = StreamProvider.autoDispose<MeshAnalytics>((ref) {
  final meshService = ref.watch(meshServiceProvider);
  return meshService.analyticsNotifier.toStream();
});

final messagesStreamProvider = StreamProvider.autoDispose<List<Message>>((ref) {
  final repo = ref.watch(messageRepositoryProvider);
  final selectedChannel = ref.watch(selectedChannelProvider);
  final searchQuery = ref.watch(searchQueryProvider);

  final controller = StreamController<List<Message>>.broadcast();

  void updateMessages() {
    if (!controller.isClosed) {
      final messages = repo.searchMessages(searchQuery, channel: selectedChannel);
      controller.add(messages);
    }
  }

  updateMessages();

  final listenable = repo.listenable;
  listenable.addListener(updateMessages);

  ref.onDispose(() {
    listenable.removeListener(updateMessages);
    controller.close();
  });

  return controller.stream;
});

final dmMessagesStreamProvider = StreamProvider.autoDispose<List<Message>>((ref) {
  final repo = ref.watch(messageRepositoryProvider);
  final deviceId = ref.watch(deviceIdProvider);
  final peerId = ref.watch(selectedDmPeerProvider);

  final controller = StreamController<List<Message>>.broadcast();

  void updateDMs() {
    if (!controller.isClosed) {
      if (peerId == null || peerId.isEmpty) {
        controller.add([]);
      } else {
        final messages = repo.getDirectMessagesWithPeer(deviceId, peerId);
        controller.add(messages);
      }
    }
  }

  updateDMs();

  final listenable = repo.listenable;
  listenable.addListener(updateDMs);

  ref.onDispose(() {
    listenable.removeListener(updateDMs);
    controller.close();
  });

  return controller.stream;
});

extension ValueListenableStream<T> on ValueListenable<T> {
  Stream<T> toStream() {
    late StreamController<T> controller;
    void listener() {
      if (!controller.isClosed) {
        controller.add(value);
      }
    }

    controller = StreamController<T>.broadcast(
      onListen: () {
        controller.add(value);
        addListener(listener);
      },
      onCancel: () {
        removeListener(listener);
      },
    );

    return controller.stream;
  }
}
