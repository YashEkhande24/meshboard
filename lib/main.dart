import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'data/repositories/message_repository.dart';
import 'presentation/main_navigation_screen.dart';
import 'providers/providers.dart';
import 'services/identity_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive Flutter
  await Hive.initFlutter();

  // Initialize repositories & services
  final messageRepository = await MessageRepository.init();
  final identityService = await IdentityService.init();

  runApp(
    ProviderScope(
      overrides: [
        messageRepositoryProvider.overrideWithValue(messageRepository),
        identityServiceProvider.overrideWithValue(identityService),
      ],
      child: const MeshBoardApp(),
    ),
  );
}

class MeshBoardApp extends ConsumerWidget {
  const MeshBoardApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final isMidnight = themeMode == 'midnight';

    final backgroundColor = isMidnight ? const Color(0xFF000000) : const Color(0xFF0F172A);
    final surfaceColor = isMidnight ? const Color(0xFF121212) : const Color(0xFF1E293B);

    return MaterialApp(
      title: 'MeshBoard',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: backgroundColor,
        colorScheme: ColorScheme.dark(
          primary: const Color(0xFF6366F1),
          secondary: const Color(0xFF10B981),
          surface: surfaceColor,
        ),
      ),
      home: const MainNavigationScreen(),
    );
  }
}
