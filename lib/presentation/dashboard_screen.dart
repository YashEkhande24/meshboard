import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analyticsAsync = ref.watch(meshAnalyticsProvider);
    final deviceId = ref.watch(deviceIdProvider);
    final userAlias = ref.watch(userAliasProvider);

    final analytics = analyticsAsync.value;

    final activePeers = analytics?.activePeers ?? 0;
    final totalRelayed = analytics?.totalRelayed ?? 0;
    final duplicatesAbsorbed = analytics?.duplicatesAbsorbed ?? 0;
    final syncHandshakes = analytics?.syncHandshakes ?? 0;

    final totalStored = ref.watch(storedMessageCountProvider).value ?? 0;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        title: Row(
          children: const [
            Icon(Icons.analytics_rounded, color: Color(0xFF6366F1)),
            SizedBox(width: 10),
            Text(
              'Mesh Dashboard',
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
            // Node Header Banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF334155)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: const Color(0xFF6366F1).withValues(alpha: 0.2),
                    child: const Icon(Icons.wifi_tethering_rounded, color: Color(0xFF818CF8), size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userAlias,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'ID: $deviceId',
                          style: const TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 12,
                            fontFamily: 'monospace',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),
            const Text(
              'P2P Epidemic Metrics',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            // Metrics Grid
            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.45,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildStatCard(
                  title: 'Connected Peers',
                  value: '$activePeers',
                  icon: Icons.people_alt_rounded,
                  color: activePeers > 0 ? const Color(0xFF10B981) : const Color(0xFF6B7280),
                  subtitle: activePeers > 0 ? 'Active Mesh Cluster' : 'Scanning...',
                ),
                _buildStatCard(
                  title: 'Total Messages',
                  value: '$totalStored',
                  icon: Icons.forum_rounded,
                  color: const Color(0xFF6366F1),
                  subtitle: 'Stored in Local Hive',
                ),
                _buildStatCard(
                  title: 'Relayed Packets',
                  value: '$totalRelayed',
                  icon: Icons.alt_route_rounded,
                  color: const Color(0xFFF59E0B),
                  subtitle: 'Store & Forward Relays',
                ),
                _buildStatCard(
                  title: 'Loop Prevention',
                  value: '$duplicatesAbsorbed',
                  icon: Icons.shield_rounded,
                  color: const Color(0xFFEC4899),
                  subtitle: 'Duplicates Absorbed',
                ),
              ],
            ),

            const SizedBox(height: 24),
            const Text(
              'Network Health & Protocol Info',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF334155)),
              ),
              child: Column(
                children: [
                  _buildDetailRow(
                    icon: Icons.network_check_rounded,
                    label: 'Sync Handshakes Processed',
                    value: '$syncHandshakes',
                  ),
                  const Divider(color: Color(0xFF334155), height: 24),
                  _buildDetailRow(
                    icon: Icons.bluetooth_searching_rounded,
                    label: 'P2P Cluster Advertising',
                    value: 'Active (BLE / Wi-Fi)',
                  ),
                  const Divider(color: Color(0xFF334155), height: 24),
                  _buildDetailRow(
                    icon: Icons.storage_rounded,
                    label: 'Deduplication Engine',
                    value: 'O(1) Hash Map',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            // Storage Management Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF334155)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.cleaning_services_rounded, color: Color(0xFFF87171)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Storage Purge',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Clean expired or old message logs.',
                          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    ),
                    onPressed: () async {
                      final count = await ref
                          .read(messageRepositoryProvider)
                          .purgeExpiredMessages(const Duration(days: 7));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Purged $count messages older than 7 days.'),
                            backgroundColor: const Color(0xFF10B981),
                          ),
                        );
                      }
                    },
                    child: const Text('Purge (7d)', style: TextStyle(fontSize: 12)),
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

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12, fontWeight: FontWeight.w500),
              ),
              Icon(icon, color: color, size: 20),
            ],
          ),
          Text(
            value,
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            subtitle,
            style: TextStyle(color: color.withValues(alpha: 0.9), fontSize: 11, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow({required IconData icon, required String label, required String value}) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF818CF8), size: 20),
        const SizedBox(width: 12),
        Text(
          label,
          style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 14),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
        ),
      ],
    );
  }
}
