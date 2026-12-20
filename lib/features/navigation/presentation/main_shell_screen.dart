import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_localizations.dart';

class MainShellScreen extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainShellScreen({super.key, required this.navigationShell});

  void _onTabSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;

    return CupertinoPageScaffold(
      backgroundColor: AppConstants.backgroundColor,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(child: navigationShell),
            if (!keyboardVisible)
              CupertinoTabBar(
                currentIndex: navigationShell.currentIndex,
                activeColor: AppConstants.primaryColor,
                inactiveColor: AppConstants.textTertiaryColor,
                backgroundColor: AppConstants.chromeBackgroundColor,
                height: 56,
                iconSize: 26,
                border: Border(
                  top: BorderSide(
                    color: AppConstants.borderColor.withValues(alpha: 0.35),
                    width: 0.5,
                  ),
                ),
                onTap: _onTabSelected,
                items: [
                  BottomNavigationBarItem(
                    icon: const Icon(CupertinoIcons.house),
                    activeIcon: const Icon(CupertinoIcons.house_fill),
                    label: context.tr('home'),
                  ),
                  BottomNavigationBarItem(
                    icon: const Icon(CupertinoIcons.plus_app),
                    activeIcon: const Icon(CupertinoIcons.plus_app_fill),
                    label: context.tr('create'),
                  ),
                  BottomNavigationBarItem(
                    icon: const Icon(CupertinoIcons.photo_on_rectangle),
                    activeIcon: const Icon(CupertinoIcons.photo_fill_on_rectangle_fill),
                    label: context.tr('gallery'),
                  ),
                  BottomNavigationBarItem(
                    icon: const Icon(CupertinoIcons.gear),
                    activeIcon: const Icon(CupertinoIcons.gear_solid),
                    label: context.tr('settings'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
