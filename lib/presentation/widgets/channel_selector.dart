import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/providers.dart';

class ChannelSelector extends ConsumerWidget {
  const ChannelSelector({super.key});

  static final List<String> channels = [
    '#all',
    for (int i = 0; i < 26; i++) '#board-${String.fromCharCode(97 + i)}',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeChannel = ref.watch(selectedChannelProvider);

    return Container(
      height: 48,
      color: const Color(0xFF0F172A),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.grid_view_rounded, color: Color(0xFF818CF8), size: 20),
            tooltip: 'All 26 Boards (A-Z)',
            onPressed: () => _showBoardPicker(context, ref),
          ),
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 16),
              itemCount: channels.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final ch = channels[index];
                final isSelected = activeChannel.toLowerCase() == ch.toLowerCase();
                final displayName = ch == '#all' ? 'All Boards' : ch.toUpperCase().replaceAll('#BOARD-', 'Board ');

                return ChoiceChip(
                  label: Text(displayName),
                  selected: isSelected,
                  onSelected: (selected) {
                    if (selected) {
                      ref.read(selectedChannelProvider.notifier).setChannel(ch);
                    }
                  },
                  selectedColor: const Color(0xFF6366F1),
                  backgroundColor: const Color(0xFF1E293B),
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : const Color(0xFF94A3B8),
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    fontSize: 13,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                  visualDensity: VisualDensity.compact,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: isSelected ? const Color(0xFF818CF8) : const Color(0xFF334155),
                      width: 1,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showBoardPicker(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E293B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        String filterText = '';
        return StatefulBuilder(
          builder: (context, setState) {
            final filtered = channels.where((c) {
              if (filterText.isEmpty) return true;
              return c.toLowerCase().contains(filterText.toLowerCase());
            }).toList();

            return Container(
              padding: const EdgeInsets.all(20),
              height: MediaQuery.of(context).size.height * 0.65,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.forum_rounded, color: Color(0xFF6366F1)),
                      const SizedBox(width: 10),
                      const Text(
                        'Select Message Board (A to Z)',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.grey),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Filter boards (e.g. Board K)...',
                      hintStyle: const TextStyle(color: Color(0xFF64748B)),
                      prefixIcon: const Icon(Icons.search, color: Color(0xFF818CF8)),
                      filled: true,
                      fillColor: const Color(0xFF0F172A),
                      contentPadding: const EdgeInsets.all(12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onChanged: (val) {
                      setState(() {
                        filterText = val;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: GridView.builder(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        childAspectRatio: 2.2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                      ),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final ch = filtered[index];
                        final active = ref.read(selectedChannelProvider) == ch;
                        final name = ch == '#all' ? 'All Boards' : ch.toUpperCase().replaceAll('#BOARD-', 'Board ');

                        return InkWell(
                          onTap: () {
                            ref.read(selectedChannelProvider.notifier).setChannel(ch);
                            Navigator.pop(context);
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: active ? const Color(0xFF6366F1) : const Color(0xFF0F172A),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: active ? const Color(0xFF818CF8) : const Color(0xFF334155),
                              ),
                            ),
                            child: Text(
                              name,
                              style: TextStyle(
                                color: active ? Colors.white : const Color(0xFFCBD5E1),
                                fontWeight: active ? FontWeight.bold : FontWeight.w500,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
