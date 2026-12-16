import 'package:colportando/core/router/role_navigation_config.dart';
import 'package:colportando/core/theme/app_breakpoint.dart';
import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/widgets/overlays/exit_confirmation_format.dart';
import 'package:colportando/core/widgets/navigation/bottom_bar_format.dart';
import 'package:colportando/core/widgets/navigation/side_bar_format.dart';
import 'package:colportando/features/auth/presentation/screens/profile_screen.dart';
import 'package:colportando/features/workspace/presentation/riverpod/workspace_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Pantalla principal que controla la navegación adaptativa y dinámica según el rol.
class MainNavigationScreen extends ConsumerStatefulWidget {
  final List<BottomBarItem>? items;
  final List<Widget>? screens;

  const MainNavigationScreen({super.key, this.items, this.screens});

  @override
  ConsumerState<MainNavigationScreen> createState() =>
      _MainNavigationScreenState();
}

class _MainNavigationScreenState extends ConsumerState<MainNavigationScreen> {
  int _currentIndex = 0;
  int? _previousIndex;
  int? _selectedDrawerIndex;
  bool _isAnimating = false;

  static const Duration _slideDuration = Duration(milliseconds: 240);
  static const Curve _slideCurve = Curves.easeOutCubic;

  // Cambia de pestaña deslizándose suavemente sin construir páginas tardíamente.
  Future<void> _handleSelectTab(int index) async {
    if (index == _currentIndex && _selectedDrawerIndex == null) return;
    final fromDrawer = _selectedDrawerIndex != null;
    setState(() {
      _previousIndex = fromDrawer ? null : _currentIndex;
      _selectedDrawerIndex = null;
      _currentIndex = index;
      _isAnimating = !fromDrawer;
    });

    if (!fromDrawer) {
      await Future.delayed(_slideDuration);
      if (mounted && _currentIndex == index) {
        setState(() {
          _previousIndex = null;
          _isAnimating = false;
        });
      }
    }
  }

  void _handleHorizontalSwipe(DragEndDetails details, int itemCount) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity.abs() < 250) return;
    if (velocity < 0 && _currentIndex < itemCount - 1) {
      _handleSelectTab(_currentIndex + 1);
    } else if (velocity > 0 && _currentIndex > 0) {
      _handleSelectTab(_currentIndex - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = AppBreakpoint.isTablet(context);
    final isDesktop = AppBreakpoint.isDesktop(context);
    final clubs = ref.watch(workspaceProvider).workspace?.clubs;
    final activeClub = (clubs != null && clubs.isNotEmpty) ? clubs.first : null;
    final nav = RoleNavigationConfig.fromClub(activeClub);
    final items = widget.items ?? nav.bottomItems;
    final screens = widget.screens ?? nav.bottomScreens;
    final drawerItems = nav.drawerItems;
    final drawerScreens = nav.drawerScreens;

    // Mantiene todas las pestañas principales montadas para evitar lag y recargas.
    final Widget? drawerBody = _selectedDrawerIndex == -1
        ? const ProfileScreen()
        : (_selectedDrawerIndex != null &&
              _selectedDrawerIndex! < drawerScreens.length)
        ? drawerScreens[_selectedDrawerIndex!]
        : null;

    final Widget pagesBody = GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragEnd: (details) =>
          _handleHorizontalSwipe(details, screens.length),
      child: ClipRect(
        child: Stack(
          children: [
            for (var i = 0; i < screens.length; i++)
              Offstage(
                offstage:
                    drawerBody != null ||
                    (!_isAnimating && i != _currentIndex) ||
                    (_isAnimating && i != _currentIndex && i != _previousIndex),
                child: IgnorePointer(
                  ignoring: i != _currentIndex,
                  child: AnimatedSlide(
                    duration: _slideDuration,
                    curve: _slideCurve,
                    offset: Offset((i - _currentIndex).toDouble(), 0),
                    child: RepaintBoundary(child: screens[i]),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    final Widget currentBody = Stack(children: [pagesBody, ?drawerBody]);

    final bottomIndex = _selectedDrawerIndex == null ? _currentIndex : -1;

    return PopScope(
      canPop: _selectedDrawerIndex == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selectedDrawerIndex != null) {
          setState(() => _selectedDrawerIndex = null);
        }
      },
      child: ExitConfirmationFormat(
        enabled: _selectedDrawerIndex == null,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          drawerScrimColor: AppColor.glassBarrierColor(context),
          extendBody: true,
          drawer: (isTablet || drawerItems.isEmpty)
              ? null
              : Drawer(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  child: SideBarFormat(
                    isDrawer: true,
                    initialExpanded: true,
                    primaryItems: items,
                    secondaryItems: drawerItems,
                    selectedPrimaryIndex: bottomIndex,
                    selectedSecondaryIndex: _selectedDrawerIndex,
                    onPrimaryPressed: _handleSelectTab,
                    onSecondaryPressed: (index) =>
                        setState(() => _selectedDrawerIndex = index),
                    onProfileTap: () =>
                        setState(() => _selectedDrawerIndex = -1),
                  ),
                ),
          drawerEdgeDragWidth: (isTablet || drawerItems.isEmpty) ? 0 : 60,
          body: Row(
            children: [
              if (isTablet)
                SideBarFormat(
                  initialExpanded: isDesktop,
                  primaryItems: items,
                  secondaryItems: drawerItems,
                  selectedPrimaryIndex: bottomIndex,
                  selectedSecondaryIndex: _selectedDrawerIndex,
                  onPrimaryPressed: _handleSelectTab,
                  onSecondaryPressed: (index) =>
                      setState(() => _selectedDrawerIndex = index),
                  onProfileTap: () => setState(() => _selectedDrawerIndex = -1),
                ),
              Expanded(child: currentBody),
            ],
          ),
          bottomNavigationBar: (isTablet || _selectedDrawerIndex != null)
              ? null
              : BottomBarFormat(
                  selectedIndex: bottomIndex,
                  onPressed: _handleSelectTab,
                  items: items,
                ),
        ),
      ),
    );
  }
}
