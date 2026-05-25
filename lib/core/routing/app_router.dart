import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';

import 'package:ai_influencer/features/character_creation/presentation/character_creation_screen.dart';
import 'package:ai_influencer/features/character_creation/presentation/character_selection_screen.dart';
import 'package:ai_influencer/features/character_creation/presentation/use_my_face_screen.dart';
import 'package:ai_influencer/features/home/presentation/home_screen.dart';
import 'package:ai_influencer/features/navigation/presentation/main_shell_screen.dart';
import 'package:ai_influencer/features/onboarding/presentation/onboarding_screen.dart';
import 'package:ai_influencer/features/onboarding/presentation/splash_screen.dart';
import 'package:ai_influencer/features/paywall/presentation/paywall_screen.dart';
import 'package:ai_influencer/features/character_profile/presentation/character_profile_screen.dart';
import 'package:ai_influencer/features/image_generation/presentation/image_detail_screen.dart';
import 'package:ai_influencer/features/settings/presentation/settings_screen.dart';
import 'package:ai_influencer/features/video/presentation/video_player_screen.dart';
import 'package:ai_influencer/domain/entities/generated_video.dart';

final goRouter = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/paywall',
      pageBuilder: (context, state) {
        final initialTabIndex = state.extra as int? ?? 0;
        return CupertinoPage(
          fullscreenDialog: true,
          child: PaywallScreen(initialTabIndex: initialTabIndex),
        );
      },
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          MainShellScreen(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/setup',
              builder: (context, state) => const CharacterCreationScreen(),
              routes: [
                GoRoute(
                  path: 'selfie',
                  builder: (context, state) => const UseMyFaceScreen(),
                ),
                GoRoute(
                  path: 'selection',
                  builder: (context, state) {
                    final dnaJson = state.extra as Map<String, dynamic>? ?? {};
                    return CharacterSelectionScreen(dnaJson: dnaJson);
                  },
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/gallery',
              builder: (context, state) => const CharacterProfileScreen(),
              routes: [
                GoRoute(
                  path: 'detail',
                  builder: (context, state) {
                    final extras = state.extra as Map<String, dynamic>? ?? {};
                    return ImageDetailScreen(
                      imageUrls: (extras['imageUrls'] as List<dynamic>?)?.cast<String>() ??
                                 (extras['imageUrl'] != null ? [extras['imageUrl'] as String] : []),
                      initialIndex: extras['initialIndex'] as int? ?? 0,
                      heroTagPrefix: extras['heroTagPrefix'] as String?,
                      heroTag: extras['heroTag'] as String?,
                      characterId: extras['characterId'] as String?,
                    );
                  },
                ),
                GoRoute(
                  path: 'video',
                  builder: (context, state) {
                    final video = state.extra as GeneratedVideo;
                    return VideoPlayerScreen(video: video);
                  },
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/settings',
              builder: (context, state) => const SettingsScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);
