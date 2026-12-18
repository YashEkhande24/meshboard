import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/providers.dart';
import 'widgets/composer_bar.dart';
import 'widgets/message_card.dart';

class DmScreen extends ConsumerWidget {
  final String peerId;

  const DmScreen({super.key, required this.peerId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dmMessagesAsync = ref.watch(dmMessagesStreamProvider);
    final currentDeviceId = ref.watch(deviceIdProvider);
    final shortPeerId = peerId.length > 8 ? peerId.substring(0, 8) : peerId;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        titleSpacing: 0,
        title: Row(
          children: [
            const CircleAvatar(
              radius: 16,
              backgroundColor: Color(0xFF059669),
              child: Icon(Icons.person_rounded, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Node-$shortPeerId',
                  style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const Text(
                  '🔒 Pairwise AES-256 E2EE Direct Chat',
                  style: TextStyle(color: Color(0xFF34D399), fontSize: 11, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFF334155), height: 1),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: dmMessagesAsync.when(
              data: (messages) {
                if (messages.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: const Color(0xFF064E3B),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF10B981).withValues(alpha: 0.2),
                                  blurRadius: 20,
                                  spreadRadius: 5,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.lock_person_rounded,
                              size: 48,
                              color: Color(0xFF34D399),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Private E2EE Direct Chat',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Messages sent here are encrypted specifically for Node-$shortPeerId. Intermediate mesh nodes cannot decrypt or read your conversation.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 14,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    return MessageCard(
                      message: message,
                      currentDeviceId: currentDeviceId,
                    );
                  },
                );
              },
              loading: () => const Center(
                child: CircularProgressIndicator(color: Color(0xFF10B981)),
              ),
              error: (err, stack) => Center(
                child: Text('Error loading DMs: $err', style: const TextStyle(color: Colors.redAccent)),
              ),
            ),
          ),
          ComposerBar(
            onSendMessage: (text) async {
              final meshService = ref.read(meshServiceProvider);
              await meshService.postDirectMessage(text, peerId);
            },
          ),
        ],
      ),
    );
  }
}
