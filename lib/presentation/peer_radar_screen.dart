import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/providers.dart';
import 'dm_screen.dart';

class PeerRadarScreen extends ConsumerWidget {
  const PeerRadarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connectedNodes = ref.watch(connectedPeerNodesProvider).value ?? const <String, String>{};
    final dmPeers = ref.watch(dmPeersProvider).value ?? const <String>[];
    final connectedNodeIds = connectedNodes.keys.toList();

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        title: Row(
          children: const [
            Icon(Icons.radar_rounded, color: Color(0xFF10B981)),
            SizedBox(width: 10),
            Text(
              'Nearby Peer Radar',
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
            // Radar Status Header Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF065F46), Color(0xFF022C22)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.wifi_tethering_rounded, color: Color(0xFF34D399), size: 32),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${connectedNodeIds.length} Active Connected ${connectedNodeIds.length == 1 ? 'Peer' : 'Peers'}',
                          style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Bluetooth & Wi-Fi Direct P2P Mesh Scan Active',
                          style: TextStyle(color: Color(0xFFA7F3D0), fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            const Text(
              'Connected Mesh Nodes',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            if (connectedNodeIds.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF334155)),
                ),
                child: Column(
                  children: const [
                    Icon(Icons.cell_wifi_rounded, color: Color(0xFF64748B), size: 40),
                    SizedBox(height: 12),
                    Text(
                      'Searching for nearby P2P nodes...',
                      style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 15, fontWeight: FontWeight.w500),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Ensure Bluetooth & Wi-Fi are enabled on nearby devices running MeshBoard.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                    ),
                  ],
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: connectedNodeIds.length,
                separatorBuilder: (context, index) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final peerNodeId = connectedNodeIds[index];
                  final shortId = peerNodeId.length > 8 ? peerNodeId.substring(0, 8) : peerNodeId;

                  return _buildPeerTile(
                    context,
                    ref,
                    peerId: peerNodeId,
                    displayName: 'Node-$shortId',
                    subtitle: 'Connected via P2P Cluster',
                    isConnected: true,
                  );
                },
              ),

            const SizedBox(height: 24),
            const Text(
              'Direct Message Threads (DMs)',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            if (dmPeers.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF334155)),
                ),
                child: const Text(
                  'No private DM threads yet. Tap a connected peer node to start a 1-on-1 E2EE DM!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: dmPeers.length,
                separatorBuilder: (context, index) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final peerId = dmPeers.elementAt(index);
                  final isConnected = connectedNodes.containsKey(peerId);
                  final shortId = peerId.length > 8 ? peerId.substring(0, 8) : peerId;

                  return _buildPeerTile(
                    context,
                    ref,
                    peerId: peerId,
                    displayName: 'Node-$shortId',
                    subtitle: isConnected ? 'Online in Mesh' : 'Offline (Store & Forward)',
                    isConnected: isConnected,
                  );
                },
              ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildPeerTile(
    BuildContext context,
    WidgetRef ref, {
    required String peerId,
    required String displayName,
    required String subtitle,
    required bool isConnected,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: isConnected ? const Color(0xFF059669) : const Color(0xFF475569),
            radius: 20,
            child: const Icon(Icons.person_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: isConnected ? const Color(0xFF34D399) : const Color(0xFF94A3B8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6366F1),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            icon: const Icon(Icons.lock_person_rounded, size: 16),
            label: const Text('Start DM', style: TextStyle(fontSize: 12)),
            onPressed: () {
              ref.read(selectedDmPeerProvider.notifier).setPeer(peerId);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => DmScreen(peerId: peerId),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
