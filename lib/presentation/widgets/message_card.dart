import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../data/models/message.dart';
import '../../providers/providers.dart';
import '../../services/encryption_service.dart';

class MessageCard extends ConsumerWidget {
  final Message message;
  final String currentDeviceId;

  const MessageCard({
    super.key,
    required this.message,
    required this.currentDeviceId,
  });

  bool get isSelf => message.authorId == currentDeviceId;

  String _formatTimestamp(int timestampMs) {
    final now = DateTime.now();
    final messageTime = DateTime.fromMillisecondsSinceEpoch(timestampMs);
    final difference = now.difference(messageTime);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return DateFormat('MMM d, h:mm a').format(messageTime);
    }
  }

  Color _getAuthorColor(String authorId) {
    if (isSelf) return const Color(0xFF6366F1);
    final hash = authorId.hashCode.abs();
    final colors = [
      const Color(0xFF10B981),
      const Color(0xFFEC4899),
      const Color(0xFF8B5CF6),
      const Color(0xFFF59E0B),
      const Color(0xFF06B6D4),
      const Color(0xFF3B82F6),
    ];
    return colors[hash % colors.length];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final identityService = ref.watch(identityServiceProvider);

    String decryptedContent;
    if (message.isDirectMessage) {
      final peerId = isSelf ? message.recipientId! : message.authorId;
      decryptedContent = EncryptionService.decryptDM(message.content, currentDeviceId, peerId);
    } else {
      final passphrase = identityService.getChannelPassphrase(message.channel);
      decryptedContent = EncryptionService.decrypt(
        message.content,
        message.channel,
        passphrase: passphrase,
      );
    }

    final authorColor = _getAuthorColor(message.authorId);
    final shortAuthorId = message.authorId.length > 8
        ? message.authorId.substring(0, 8)
        : message.authorId;

    final channelName = message.isDirectMessage
        ? 'DIRECT MESSAGE'
        : message.channel.toUpperCase().replaceAll('#BOARD-', 'BOARD ');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
      child: Align(
        alignment: isSelf ? Alignment.centerRight : Alignment.centerLeft,
        child: GestureDetector(
          onLongPress: () => _showMessageDetails(context, decryptedContent),
          child: Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.84,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isSelf
                    ? [const Color(0xFF312E81), const Color(0xFF1E1B4B)]
                    : message.isDirectMessage
                        ? [const Color(0xFF064E3B), const Color(0xFF022C22)] // Emerald dark gradient for DMs
                        : [const Color(0xFF1F2937), const Color(0xFF111827)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(isSelf ? 16 : 4),
                bottomRight: Radius.circular(isSelf ? 4 : 16),
              ),
              border: Border.all(
                color: isSelf
                    ? const Color(0xFF6366F1).withValues(alpha: 0.4)
                    : message.isDirectMessage
                        ? const Color(0xFF10B981).withValues(alpha: 0.5)
                        : const Color(0xFF374151),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.all(14.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 10,
                      backgroundColor: authorColor.withValues(alpha: 0.2),
                      child: Text(
                        isSelf ? 'Y' : shortAuthorId[0].toUpperCase(),
                        style: TextStyle(
                          color: authorColor,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isSelf ? 'You (Local)' : 'Node-$shortAuthorId',
                      style: TextStyle(
                        color: isSelf ? const Color(0xFFA5B4FC) : authorColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: message.isDirectMessage ? const Color(0xFF065F46) : const Color(0xFF334155),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            message.isDirectMessage ? Icons.lock_person_rounded : Icons.lock_rounded,
                            color: message.isDirectMessage ? const Color(0xFF34D399) : const Color(0xFF10B981),
                            size: 10,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            channelName,
                            style: const TextStyle(
                              color: Color(0xFFCBD5E1),
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${message.hops} hop${message.hops == 1 ? '' : 's'}',
                        style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _formatTimestamp(message.timestamp),
                      style: const TextStyle(
                        color: Color(0xFF9CA3AF),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SelectableText(
                  decryptedContent,
                  style: TextStyle(
                    color: decryptedContent.startsWith('[🔒') ? const Color(0xFFFCA5A5) : const Color(0xFFF9FAFB),
                    fontSize: 15,
                    height: 1.4,
                    letterSpacing: 0.1,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.copy_rounded, color: Color(0xFF64748B), size: 15),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      tooltip: 'Copy Message',
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: decryptedContent));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Message copied to clipboard!'),
                            duration: Duration(seconds: 2),
                            backgroundColor: Color(0xFF6366F1),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showMessageDetails(BuildContext context, String plaintext) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: Row(
          children: [
            Icon(
              message.isDirectMessage ? Icons.lock_person_rounded : Icons.security_rounded,
              color: message.isDirectMessage ? const Color(0xFF34D399) : const Color(0xFF10B981),
            ),
            const SizedBox(width: 8),
            Text(
              message.isDirectMessage ? 'Pairwise 1-on-1 DM Packet' : 'E2EE Packet Metadata',
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildMetaRow('Message ID', message.messageId),
            _buildMetaRow('Author Node', message.authorId),
            if (message.isDirectMessage) _buildMetaRow('Recipient Node', message.recipientId ?? 'Unknown'),
            _buildMetaRow('Channel Type', message.isDirectMessage ? 'Private 1-on-1 Direct Message' : message.channel.toUpperCase()),
            _buildMetaRow('Mesh Distance', '${message.hops} hop relays'),
            _buildMetaRow('Encryption', message.isDirectMessage ? 'AES-256 Pairwise E2EE' : 'AES-256 Public E2EE'),
            _buildMetaRow(
              'Timestamp',
              DateFormat('yyyy-MM-dd HH:mm:ss').format(
                DateTime.fromMillisecondsSinceEpoch(message.timestamp),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close', style: TextStyle(color: Color(0xFF818CF8))),
          ),
        ],
      ),
    );
  }

  Widget _buildMetaRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          SelectableText(
            value,
            style: const TextStyle(color: Colors.white, fontSize: 13, fontFamily: 'monospace'),
          ),
        ],
      ),
    );
  }
}
