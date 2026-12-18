import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/providers.dart';

class ComposerBar extends ConsumerStatefulWidget {
  final Function(String) onSendMessage;

  const ComposerBar({super.key, required this.onSendMessage});

  @override
  ConsumerState<ComposerBar> createState() => _ComposerBarState();
}

class _ComposerBarState extends ConsumerState<ComposerBar> {
  final TextEditingController _controller = TextEditingController();
  bool _canSend = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final isNotEmpty = _controller.text.trim().isNotEmpty;
      if (isNotEmpty != _canSend) {
        setState(() {
          _canSend = isNotEmpty;
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleSend() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    _controller.clear();

    // Check for BitChat slash commands
    if (text.startsWith('/')) {
      await _handleSlashCommand(text);
      return;
    }

    widget.onSendMessage(text);
  }

  Future<void> _handleSlashCommand(String text) async {
    final parts = text.split(' ');
    final command = parts[0].toLowerCase();

    switch (command) {
      case '/nick':
        if (parts.length > 1) {
          final newNick = parts.sublist(1).join(' ').trim();
          final identityService = ref.read(identityServiceProvider);
          await identityService.setUserAlias(newNick);
          ref.read(userAliasProvider.notifier).setAlias(newNick);
          _showToast('Node Alias updated to "$newNick"');
        } else {
          _showToast('Usage: /nick <new_alias>');
        }
        break;

      case '/w':
      case '/whisper':
      case '/dm':
        if (parts.length > 2) {
          final recipientId = parts[1];
          final dmText = parts.sublist(2).join(' ').trim();
          final meshService = ref.read(meshServiceProvider);
          await meshService.postDirectMessage(dmText, recipientId);
          _showToast('Encrypted DM sent to Node-${recipientId.substring(0, 6)}');
        } else {
          _showToast('Usage: /dm <node_id> <message>');
        }
        break;

      case '/ping':
        widget.onSendMessage('📡 Mesh PING broadcast at ${DateTime.now().toIso8601String()}');
        _showToast('Broadcasted Mesh Ping');
        break;

      case '/clear':
        ref.read(searchQueryProvider.notifier).setQuery('');
        _showToast('Screen view cleared');
        break;

      case '/help':
      default:
        _showHelpDialog();
        break;
    }
  }

  void _showToast(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: const Color(0xFF6366F1),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: Row(
          children: const [
            Icon(Icons.terminal_rounded, color: Color(0xFF818CF8)),
            SizedBox(width: 8),
            Text('BitChat Slash Commands', style: TextStyle(color: Colors.white, fontSize: 16)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            _CmdHelp(cmd: '/nick <name>', desc: 'Set custom Node handle alias'),
            _CmdHelp(cmd: '/dm <node_id> <msg>', desc: 'Send private E2EE Direct Message'),
            _CmdHelp(cmd: '/ping', desc: 'Broadcast mesh ping handshake packet'),
            _CmdHelp(cmd: '/clear', desc: 'Reset current search filter view'),
            _CmdHelp(cmd: '/help', desc: 'Show BitChat slash command guide'),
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

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 12,
        bottom: MediaQuery.of(context).padding.bottom + 12,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFF111827),
        border: Border(
          top: BorderSide(color: Color(0xFF1F2937), width: 1),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1F2937),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFF374151)),
              ),
              child: TextField(
                controller: _controller,
                maxLength: 500,
                maxLines: 4,
                minLines: 1,
                style: const TextStyle(color: Colors.white, fontSize: 15),
                decoration: const InputDecoration(
                  hintText: 'Broadcast message (or type /help for BitChat cmds)...',
                  hintStyle: TextStyle(color: Color(0xFF6B7280), fontSize: 14),
                  contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  border: InputBorder.none,
                  counterText: '',
                ),
                onSubmitted: (_) => _handleSend(),
              ),
            ),
          ),
          const SizedBox(width: 10),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              gradient: _canSend
                  ? const LinearGradient(
                      colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
                    )
                  : null,
              color: _canSend ? null : const Color(0xFF374151),
              shape: BoxShape.circle,
              boxShadow: _canSend
                  ? [
                      BoxShadow(
                        color: const Color(0xFF6366F1).withValues(alpha: 0.5),
                        blurRadius: 10,
                        spreadRadius: 1,
                      )
                    ]
                  : [],
            ),
            child: IconButton(
              onPressed: _canSend ? _handleSend : null,
              icon: Icon(
                Icons.send_rounded,
                color: _canSend ? Colors.white : const Color(0xFF9CA3AF),
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CmdHelp extends StatelessWidget {
  final String cmd;
  final String desc;

  const _CmdHelp({required this.cmd, required this.desc});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(cmd, style: const TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold, fontFamily: 'monospace', fontSize: 12)),
          const SizedBox(width: 8),
          Expanded(child: Text(desc, style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12))),
        ],
      ),
    );
  }
}
