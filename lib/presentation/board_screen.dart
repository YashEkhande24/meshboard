import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/providers.dart';
import '../services/permission_service.dart';
import 'widgets/channel_selector.dart';
import 'widgets/composer_bar.dart';
import 'widgets/message_card.dart';
import 'widgets/status_indicator.dart';

class BoardScreen extends ConsumerStatefulWidget {
  const BoardScreen({super.key});

  @override
  ConsumerState<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends ConsumerState<BoardScreen> with WidgetsBindingObserver {
  MeshReadiness? _readiness;
  bool _isSearching = false;
  bool _isInitializing = false;
  final TextEditingController _searchController = TextEditingController();

  bool get _isMeshBlocked => _readiness != null && !_readiness!.isReady;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeMesh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Nearby advertising/discovery is dropped by the platform while the app is
    // backgrounded, and the user may have toggled GPS/Bluetooth meanwhile.
    if (state == AppLifecycleState.resumed) {
      _initializeMesh(restart: true);
    }
  }

  Future<void> _initializeMesh({bool restart = false}) async {
    if (_isInitializing) return;
    _isInitializing = true;
    try {
      final readiness = await PermissionService.ensureReady();
      if (!mounted) return;
      setState(() {
        _readiness = readiness;
      });

      if (!readiness.isReady) return;

      final meshService = ref.read(meshServiceProvider);
      try {
        if (restart) {
          await meshService.restartMesh();
        } else {
          await meshService.startMesh();
        }
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not start mesh: $e'),
            backgroundColor: const Color(0xFF7F1D1D),
          ),
        );
      }
    } finally {
      _isInitializing = false;
    }
  }

  void _showPassphraseDialog(BuildContext context, String channel) {
    final identityService = ref.read(identityServiceProvider);
    final currentPassphrase = identityService.getChannelPassphrase(channel) ?? '';
    final controller = TextEditingController(text: currentPassphrase);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: Row(
          children: [
            const Icon(Icons.key_rounded, color: Color(0xFF10B981)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Set Key for ${channel.toUpperCase()}',
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Set a secret passphrase for this board. Messages will be encrypted with AES-256 E2EE using this key.',
              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              obscureText: true,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Enter secret passphrase...',
                hintStyle: const TextStyle(color: Color(0xFF64748B)),
                filled: true,
                fillColor: const Color(0xFF0F172A),
                contentPadding: const EdgeInsets.all(12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFF334155)),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981)),
            onPressed: () async {
              await identityService.setChannelPassphrase(channel, controller.text);
              if (context.mounted) {
                Navigator.pop(context);
                setState(() {});
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('E2EE Key updated for ${channel.toUpperCase()}!'),
                    backgroundColor: const Color(0xFF10B981),
                  ),
                );
              }
            },
            child: const Text('Save Key', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final deviceId = ref.watch(deviceIdProvider);
    final peerCountAsync = ref.watch(connectedPeersProvider);
    final messagesAsync = ref.watch(messagesStreamProvider);
    final activeChannel = ref.watch(selectedChannelProvider);

    final peerCount = peerCountAsync.value ?? 0;
    final boardTitle = activeChannel == '#all'
        ? 'All Boards Feed'
        : activeChannel.toUpperCase().replaceAll('#BOARD-', 'Board ');

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        titleSpacing: 16,
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: 'Search messages...',
                  hintStyle: TextStyle(color: Color(0xFF64748B)),
                  border: InputBorder.none,
                ),
                onChanged: (val) {
                  ref.read(searchQueryProvider.notifier).setQuery(val);
                },
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.hub_rounded,
                        color: Color(0xFF6366F1),
                        size: 24,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        boardTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const Spacer(),
                      StatusIndicator(peerCount: peerCount),
                    ],
                  ),
                ],
              ),
        actions: [
          if (activeChannel != '#all')
            IconButton(
              icon: const Icon(Icons.key_rounded, color: Color(0xFF10B981)),
              tooltip: 'Board E2EE Key',
              onPressed: () => _showPassphraseDialog(context, activeChannel),
            ),
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search_rounded, color: Colors.white),
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _isSearching = false;
                  _searchController.clear();
                  ref.read(searchQueryProvider.notifier).setQuery('');
                } else {
                  _isSearching = true;
                }
              });
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            color: const Color(0xFF334155),
            height: 1,
          ),
        ),
      ),
      body: Column(
        children: [
          if (_isMeshBlocked)
            Container(
              color: const Color(0xFF7F1D1D),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: Colors.amberAccent, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _readiness!.message,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _initializeMesh(restart: true),
                    child: const Text('Retry', style: TextStyle(color: Color(0xFF818CF8), fontWeight: FontWeight.bold)),
                  ),
                  TextButton(
                    onPressed: PermissionService.openSettings,
                    child: const Text('Settings', style: TextStyle(color: Color(0xFF818CF8), fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          const ChannelSelector(),
          Expanded(
            child: messagesAsync.when(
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
                              color: const Color(0xFF1E293B),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF6366F1).withValues(alpha: 0.15),
                                  blurRadius: 20,
                                  spreadRadius: 5,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.wifi_tethering_rounded,
                              size: 48,
                              color: Color(0xFF6366F1),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'No messages in $boardTitle',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Post a message below to broadcast encrypted (AES-256 E2EE) to $boardTitle across any nearby mesh nodes!',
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
                  reverse: false,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    return MessageCard(
                      message: message,
                      currentDeviceId: deviceId,
                    );
                  },
                );
              },
              loading: () => const Center(
                child: CircularProgressIndicator(
                  color: Color(0xFF6366F1),
                ),
              ),
              error: (err, stack) => Center(
                child: Text(
                  'Error loading board: $err',
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),
            ),
          ),
          ComposerBar(
            onSendMessage: (text) async {
              final targetChannel = activeChannel == '#all' ? '#board-a' : activeChannel;
              final passphrase = ref.read(identityServiceProvider).getChannelPassphrase(targetChannel);
              final meshService = ref.read(meshServiceProvider);
              await meshService.postLocalMessage(text, channel: targetChannel, passphrase: passphrase);
            },
          ),
        ],
      ),
    );
  }
}
