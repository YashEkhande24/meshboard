import 'package:hive/hive.dart';

@HiveType(typeId: 0)
class Message extends HiveObject {
  @HiveField(0)
  final String messageId;

  @HiveField(1)
  final String authorId;

  @HiveField(2)
  final String content;

  @HiveField(3)
  final int timestamp;

  @HiveField(4)
  final String channel;

  @HiveField(5)
  final bool isEncrypted;

  @HiveField(6)
  final String? recipientId;

  @HiveField(7)
  final int hops;

  Message({
    required this.messageId,
    required this.authorId,
    required this.content,
    required this.timestamp,
    this.channel = '#board-a',
    this.isEncrypted = true,
    this.recipientId,
    this.hops = 0,
  });

  bool get isDirectMessage => recipientId != null && recipientId!.isNotEmpty;

  Message copyWithIncrementedHops() {
    return Message(
      messageId: messageId,
      authorId: authorId,
      content: content,
      timestamp: timestamp,
      channel: channel,
      isEncrypted: isEncrypted,
      recipientId: recipientId,
      hops: hops + 1,
    );
  }

  Map<String, dynamic> toJson() => {
        'messageId': messageId,
        'authorId': authorId,
        'content': content,
        'timestamp': timestamp,
        'channel': channel,
        'isEncrypted': isEncrypted,
        'recipientId': recipientId,
        'hops': hops,
      };

  factory Message.fromJson(Map<String, dynamic> json) => Message(
        messageId: json['messageId'] as String,
        authorId: json['authorId'] as String,
        content: json['content'] as String,
        timestamp: json['timestamp'] as int,
        channel: (json['channel'] as String?) ?? '#board-a',
        isEncrypted: (json['isEncrypted'] as bool?) ?? true,
        recipientId: json['recipientId'] as String?,
        hops: (json['hops'] as int?) ?? 0,
      );
}

class MessageAdapter extends TypeAdapter<Message> {
  @override
  final int typeId = 0;

  @override
  Message read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Message(
      messageId: fields[0] as String,
      authorId: fields[1] as String,
      content: fields[2] as String,
      timestamp: fields[3] as int,
      channel: (fields[4] as String?) ?? '#board-a',
      isEncrypted: (fields[5] as bool?) ?? true,
      recipientId: fields[6] as String?,
      hops: (fields[7] as int?) ?? 0,
    );
  }

  @override
  void write(BinaryWriter writer, Message obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.messageId)
      ..writeByte(1)
      ..write(obj.authorId)
      ..writeByte(2)
      ..write(obj.content)
      ..writeByte(3)
      ..write(obj.timestamp)
      ..writeByte(4)
      ..write(obj.channel)
      ..writeByte(5)
      ..write(obj.isEncrypted)
      ..writeByte(6)
      ..write(obj.recipientId)
      ..writeByte(7)
      ..write(obj.hops);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MessageAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
