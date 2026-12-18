import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repositories/message_repository.dart';
import '../providers/providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late TextEditingController _aliasController;

  @override
  void initState() {
    super.initState();
    final currentAlias = ref.read(userAliasProvider);
    _aliasController = TextEditingController(text: currentAlias);
  }

  @override
  void dispose() {
    _aliasController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final identityService = ref.watch(identityServiceProvider);
    final repo = ref.watch(messageRepositoryProvider);
    final deviceId = ref.watch(deviceIdProvider);
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        title: Row(
          children: const [
            Icon(Icons.settings_rounded, color: Color(0xFF6366F1)),
            SizedBox(width: 10),
            Text(
              'Settings & Preference',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 19),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFF334155), height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User Identity Section
            const Text(
              'Node Identity',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF334155)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Custom Node Alias / Handle',
                    style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _aliasController,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: 'e.g. Node-Alpha',
                            hintStyle: const TextStyle(color: Color(0xFF64748B)),
                            filled: true,
                            fillColor: const Color(0xFF0F172A),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: Color(0xFF334155)),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6366F1),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                        onPressed: () async {
                          final newAlias = _aliasController.text.trim();
                          if (newAlias.isNotEmpty) {
                            await identityService.setUserAlias(newAlias);
                            ref.read(userAliasProvider.notifier).setAlias(newAlias);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Node Alias updated!'),
                                  backgroundColor: Color(0xFF10B981),
                                ),
                              );
                            }
                          }
                        },
                        child: const Text('Save'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Device Hardware Identifier',
                    style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    deviceId,
                    style: const TextStyle(color: Color(0xFF818CF8), fontSize: 12, fontFamily: 'monospace'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            // Message Lifecycle & Auto-Expiry Section
            const Text(
              'Message Retention & Lifecycle',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF334155)),
              ),
              child: Column(
                children: [
                  _buildRadioOption(
                    title: 'Keep Indefinitely (Default)',
                    subtitle: 'Store all messages permanently for epidemic mesh relaying',
                    value: 0,
                    groupValue: identityService.getAutoExpiryHours(),
                    onChanged: (val) async {
                      await identityService.setAutoExpiryHours(val!);
                      setState(() {});
                    },
                  ),
                  const Divider(color: Color(0xFF334155)),
                  _buildRadioOption(
                    title: '24 Hours Auto-Expiry',
                    subtitle: 'Automatically remove messages older than 1 day',
                    value: 24,
                    groupValue: identityService.getAutoExpiryHours(),
                    onChanged: (val) async {
                      await identityService.setAutoExpiryHours(val!);
                      setState(() {});
                    },
                  ),
                  const Divider(color: Color(0xFF334155)),
                  _buildRadioOption(
                    title: '7 Days Retention',
                    subtitle: 'Keep messages for up to 1 week',
                    value: 168,
                    groupValue: identityService.getAutoExpiryHours(),
                    onChanged: (val) async {
                      await identityService.setAutoExpiryHours(val!);
                      setState(() {});
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            // Appearance Theme Section
            const Text(
              'Appearance',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF334155)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.palette_rounded, color: Color(0xFF818CF8)),
                      SizedBox(width: 12),
                      Text(
                        'Color Palette',
                        style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                  DropdownButton<String>(
                    value: themeMode,
                    dropdownColor: const Color(0xFF1E293B),
                    style: const TextStyle(color: Colors.white),
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(value: 'slate', child: Text('Dark Slate')),
                      DropdownMenuItem(value: 'midnight', child: Text('Midnight OLED')),
                    ],
                    onChanged: (val) async {
                      if (val != null) {
                        await identityService.setThemeMode(val);
                        ref.read(themeModeProvider.notifier).setTheme(val);
                      }
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            // Danger Zone Section
            const Text(
              'Danger Zone',
              style: TextStyle(color: Color(0xFFF87171), fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF450A0A),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF7F1D1D)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.delete_forever_rounded, color: Color(0xFFF87171)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Clear All Local Data',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Wipe all stored messages from local database.',
                          style: TextStyle(color: Color(0xFFFCA5A5), fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFFCA5A5),
                      side: const BorderSide(color: Color(0xFFF87171)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () => _confirmClearData(context, repo),
                    child: const Text('Wipe All'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildRadioOption({
    required String title,
    required String subtitle,
    required int value,
    required int groupValue,
    required ValueChanged<int?> onChanged,
  }) {
    final isSelected = value == groupValue;
    return InkWell(
      onTap: () => onChanged(value),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10.0, horizontal: 8.0),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              color: isSelected ? const Color(0xFF6366F1) : const Color(0xFF64748B),
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmClearData(BuildContext context, MessageRepository repo) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text('Clear All Local Messages?', style: TextStyle(color: Colors.white)),
        content: const Text(
          'This will permanently delete all stored offline messages from your device. You can receive new messages when connected to nearby mesh peers.',
          style: TextStyle(color: Color(0xFF94A3B8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            onPressed: () async {
              await repo.clearAll();
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('All local messages cleared.'),
                    backgroundColor: Color(0xFFEF4444),
                  ),
                );
              }
            },
            child: const Text('Wipe All Data', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
