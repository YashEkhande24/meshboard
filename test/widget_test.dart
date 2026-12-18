import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:meshboard/data/models/message.dart';
import 'package:meshboard/data/repositories/message_repository.dart';
import 'package:meshboard/services/identity_service.dart';
import 'package:meshboard/services/mesh_service.dart';
import 'package:meshboard/services/permission_service.dart';
import 'package:meshboard/presentation/main_navigation_screen.dart';
import 'package:meshboard/providers/providers.dart';

class FakeMessageRepository implements MessageRepository {
  @override
  ValueListenable<Box<Message>> get listenable => throw UnimplementedError();

  @override
  Future<bool> addMessage(Message message) async => true;

  @override
  List<Message> getAllMessages() => [];

  @override
  List<Message> getPublicBoardMessages({String channel = '#all'}) => [];

  @override
  List<Message> getDirectMessagesWithPeer(String currentDeviceId, String peerDeviceId) => [];

  @override
  Set<String> getDirectMessagePeers(String currentDeviceId) => {};

  @override
  List<Message> searchMessages(String query, {String channel = '#all'}) => [];

  @override
  Future<int> purgeExpiredMessages(Duration maxAge) async => 0;

  @override
  int get count => 0;

  @override
  Future<void> clearAll() async {}

  @override
  Set<String> getMessageIds() => {};

  @override
  List<Message> getMessagesByIds(Iterable<String> ids) => [];

  @override
  bool hasMessage(String messageId) => false;
}

class FakeIdentityService implements IdentityService {
  @override
  ValueListenable<Box> get listenable => throw UnimplementedError();

  @override
  String getOrCreateDeviceId() => 'test-device-id';

  @override
  String getUserAlias() => 'Node-TEST';

  @override
  Future<void> setUserAlias(String alias) async {}

  @override
  int getAutoExpiryHours() => 0;

  @override
  Future<void> setAutoExpiryHours(int hours) async {}

  @override
  String getThemeMode() => 'slate';

  @override
  Future<void> setThemeMode(String mode) async {}

  @override
  String? getChannelPassphrase(String channel) => null;

  @override
  Future<void> setChannelPassphrase(String channel, String passphrase) async {}
}

class MockMeshService extends MeshService {
  MockMeshService(super.repository, super.deviceId);

  @override
  Future<void> startMesh() async {}

  @override
  Future<void> stopMesh() async {}
}

void main() {
  late FakeMessageRepository fakeRepository;
  late FakeIdentityService fakeIdentityService;

  setUp(() {
    PermissionService.isTestMode = true;
    fakeRepository = FakeMessageRepository();
    fakeIdentityService = FakeIdentityService();
  });

  testWidgets('MainNavigationScreen renders bottom navigation and tabs correctly', (WidgetTester tester) async {
    final mockMeshService = MockMeshService(fakeRepository, 'test-device-id');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          messageRepositoryProvider.overrideWithValue(fakeRepository),
          identityServiceProvider.overrideWithValue(fakeIdentityService),
          meshServiceProvider.overrideWithValue(mockMeshService),
          messagesStreamProvider.overrideWith((ref) => Stream.value([])),
          connectedPeersProvider.overrideWith((ref) => Stream.value(0)),
          meshAnalyticsProvider.overrideWith(
            (ref) => Stream.value(
              MeshAnalytics(totalRelayed: 0, duplicatesAbsorbed: 0, syncHandshakes: 0, activePeers: 0),
            ),
          ),
        ],
        child: const MaterialApp(
          home: MainNavigationScreen(),
        ),
      ),
    );

    await tester.pump();
    await tester.pump();

    // Verify navigation tabs
    expect(find.text('Boards (A-Z)'), findsOneWidget);
    expect(find.text('Peer Radar'), findsOneWidget);
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
