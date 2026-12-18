import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:meshboard/data/models/message.dart';
import 'package:meshboard/data/repositories/message_repository.dart';

void main() {
  late Directory tempDir;
  late MessageRepository repository;

  setUp(() async {
    await Hive.close();
    tempDir = await Directory.systemTemp.createTemp('hive_test');
    Hive.init(tempDir.path);
    repository = await MessageRepository.init();
  });

  tearDown(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  test('addMessage stores message idempotently', () async {
    final msg = Message(
      messageId: 'msg-1',
      authorId: 'author-1',
      content: 'Hello Mesh',
      timestamp: 1000,
    );

    final addedFirst = await repository.addMessage(msg);
    expect(addedFirst, isTrue);
    expect(repository.hasMessage('msg-1'), isTrue);

    // Duplicate add should return false
    final addedSecond = await repository.addMessage(msg);
    expect(addedSecond, isFalse);
  });

  test('getAllMessages returns messages sorted newest first', () async {
    final msg1 = Message(
      messageId: 'msg-1',
      authorId: 'author-1',
      content: 'Older message',
      timestamp: 1000,
    );

    final msg2 = Message(
      messageId: 'msg-2',
      authorId: 'author-2',
      content: 'Newer message',
      timestamp: 2000,
    );

    await repository.addMessage(msg1);
    await repository.addMessage(msg2);

    final all = repository.getAllMessages();
    expect(all.length, equals(2));
    expect(all.first.messageId, equals('msg-2'));
    expect(all.last.messageId, equals('msg-1'));
  });

  test('getMessageIds and getMessagesByIds set operations work correctly', () async {
    final msg1 = Message(messageId: 'id-1', authorId: 'a', content: '1', timestamp: 100);
    final msg2 = Message(messageId: 'id-2', authorId: 'b', content: '2', timestamp: 200);

    await repository.addMessage(msg1);
    await repository.addMessage(msg2);

    final ids = repository.getMessageIds();
    expect(ids, equals({'id-1', 'id-2'}));

    final fetched = repository.getMessagesByIds(['id-2']);
    expect(fetched.length, equals(1));
    expect(fetched.first.messageId, equals('id-2'));
  });
}
