import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../../core/constants/neuroguard_constants.dart';
import '../../core/theme/clinical_theme.dart';
import '../../state/neuroguard_controller.dart';
import '../screens/about_screen.dart';
import '../screens/history_screen.dart';
import '../screens/workspace_screen.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/model_status_chip.dart';

/// Responsive application shell:
/// - Desktop / Web (`>= 960 px`): collapsible clinical sidebar + content frame.
/// - Tablet (`640–959 px`): top branding bar with inline navigation items.
/// - Mobile (`< 640 px`): compact top bar + bottom navigation bar.
class AdaptiveShell extends StatefulWidget {
  const AdaptiveShell({super.key, required this.controller});

  final NeuroGuardController controller;

  @override
  State<AdaptiveShell> createState() => _AdaptiveShellState();
}

class _AdaptiveShellState extends State<AdaptiveShell> {
  bool _sidebarCollapsed = false;

  static const List<_NavSpec> _navItems = <_NavSpec>[
    _NavSpec(
      destination: AppDestination.workspace,
      label: 'Scan Workspace',
      shortLabel: 'Workspace',
      icon: Icons.psychology_outlined,
      selectedIcon: Icons.psychology,
    ),
    _NavSpec(
      destination: AppDestination.history,
      label: 'Scan History',
      shortLabel: 'History',
      icon: Icons.history_outlined,
      selectedIcon: Icons.history,
    ),
    _NavSpec(
      destination: AppDestination.about,
      label: 'About / Disclaimer',
      shortLabel: 'About',
      icon: Icons.info_outline_rounded,
      selectedIcon: Icons.info_rounded,
    ),
  ];

  Widget _buildActiveScreen() {
    switch (widget.controller.destination) {
      case AppDestination.workspace:
        return WorkspaceScreen(controller: widget.controller);
      case AppDestination.history:
        return HistoryScreen(controller: widget.controller);
      case AppDestination.about:
        return AboutScreen(controller: widget.controller);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.clinical;
    final ctrl = widget.controller;
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= NeuroGuardConstants.desktopBreakpoint;
    final isCompact = width < NeuroGuardConstants.compactBreakpoint;
    final isDark = ctrl.themeMode == ThemeMode.dark;

    if (isDesktop) {
      final double sidebarWidth = _sidebarCollapsed ? 76 : 252;
      return Scaffold(
        body: Row(
          children: <Widget>[
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              width: sidebarWidth,
              decoration: BoxDecoration(
                color: c.sidebar,
                border: Border(right: BorderSide(color: c.border)),
              ),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // Brand header + collapse button
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: _sidebarCollapsed ? 12 : 16,
                        vertical: 16,
                      ),
                      child: Row(
                        mainAxisAlignment: _sidebarCollapsed
                            ? MainAxisAlignment.center
                            : MainAxisAlignment.start,
                        children: <Widget>[
                          const _BrandMarkAvatar(size: 38),
                          if (!_sidebarCollapsed) ...<Widget>[
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    NeuroGuardConstants.appName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: c.textPrimary,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                  Text(
                                    'Brain MRI AI',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: c.accent,
                                      fontSize: 11.2,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Divider(height: 1, color: c.border),
                    const SizedBox(height: 12),

                    // Navigation entries
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        children: _navItems.map((item) {
                          final selected = ctrl.destination == item.destination;
                          final badgeCount =
                              item.destination == AppDestination.history
                                  ? ctrl.history.length
                                  : 0;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Tooltip(
                              message: _sidebarCollapsed ? item.label : '',
                              child: InkWell(
                                onTap: () => ctrl.setDestination(item.destination),
                                borderRadius: BorderRadius.circular(10),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 140),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: _sidebarCollapsed ? 0 : 12,
                                    vertical: 11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? c.accentSoft
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: selected
                                          ? c.accent.withValues(alpha: 0.38)
                                          : Colors.transparent,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: _sidebarCollapsed
                                        ? MainAxisAlignment.center
                                        : MainAxisAlignment.start,
                                    children: <Widget>[
                                      Icon(
                                        selected ? item.selectedIcon : item.icon,
                                        size: 20,
                                        color: selected
                                            ? c.accent
                                            : c.textSecondary,
                                      ),
                                      if (!_sidebarCollapsed) ...<Widget>[
                                        const SizedBox(width: 11),
                                        Expanded(
                                          child: Text(
                                            item.label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: selected
                                                  ? c.textPrimary
                                                  : c.textSecondary,
                                              fontSize: 13.5,
                                              fontWeight: selected
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                        if (badgeCount > 0)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: c.surfaceSubtle,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border:
                                                  Border.all(color: c.border),
                                            ),
                                            child: Text(
                                              '$badgeCount',
                                              style: TextStyle(
                                                color: c.textSecondary,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                fontFeatures: const <FontFeature>[
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                          ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(growable: false),
                      ),
                    ),

                    // Engine status pill
                    if (!_sidebarCollapsed)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                        child: ModelStatusChip(
                          status: ctrl.modelStatus,
                          backendLabel: ctrl.backendLabel,
                          errorMessage: ctrl.modelError,
                          onRetry: ctrl.initializeModel,
                        ),
                      ),

                    Divider(height: 1, color: c.border),

                    // Theme switch + collapse toggle footer
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: _sidebarCollapsed
                          ? Column(
                              children: <Widget>[
                                IconButton(
                                  tooltip: isDark
                                      ? 'Switch to Light Theme'
                                      : 'Switch to Dark Theme',
                                  onPressed: ctrl.toggleTheme,
                                  icon: Icon(
                                    isDark
                                        ? Icons.light_mode_outlined
                                        : Icons.dark_mode_outlined,
                                    size: 20,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Expand sidebar',
                                  onPressed: () =>
                                      setState(() => _sidebarCollapsed = false),
                                  icon: const Icon(
                                    Icons.keyboard_double_arrow_right_rounded,
                                    size: 20,
                                  ),
                                ),
                              ],
                            )
                          : Row(
                              children: <Widget>[
                                Expanded(
                                  child: InkWell(
                                    onTap: ctrl.toggleTheme,
                                    borderRadius: BorderRadius.circular(9),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 9,
                                      ),
                                      child: Row(
                                        children: <Widget>[
                                          Icon(
                                            isDark
                                                ? Icons.light_mode_outlined
                                                : Icons.dark_mode_outlined,
                                            size: 18,
                                            color: c.textSecondary,
                                          ),
                                          const SizedBox(width: 9),
                                          Expanded(
                                            child: Text(
                                              isDark ? 'Light Mode' : 'Dark Mode',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: c.textSecondary,
                                                fontSize: 12.8,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Collapse sidebar',
                                  onPressed: () =>
                                      setState(() => _sidebarCollapsed = true),
                                  icon: Icon(
                                    Icons.keyboard_double_arrow_left_rounded,
                                    size: 20,
                                    color: c.textMuted,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Column(
                children: <Widget>[
                  Expanded(child: _buildActiveScreen()),
                  const DisclaimerBanner(),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Mobile & Tablet Top AppBar navigation layout
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 62,
        titleSpacing: 14,
        title: Row(
          children: <Widget>[
            const _BrandMarkAvatar(size: 34),
            const SizedBox(width: 10),
            Text(
              NeuroGuardConstants.appName,
              style: TextStyle(
                color: c.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            if (!isCompact) ...<Widget>[
              const SizedBox(width: 22),
              ..._navItems.map((item) {
                final selected = ctrl.destination == item.destination;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: TextButton.icon(
                    onPressed: () => ctrl.setDestination(item.destination),
                    style: TextButton.styleFrom(
                      backgroundColor: selected ? c.accentSoft : null,
                      foregroundColor: selected ? c.accent : c.textSecondary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    icon: Icon(
                      selected ? item.selectedIcon : item.icon,
                      size: 18,
                    ),
                    label: Text(
                      item.shortLabel,
                      style: TextStyle(
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                );
              }),
            ],
          ],
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: ModelStatusChip(
              status: ctrl.modelStatus,
              backendLabel: ctrl.backendLabel,
              errorMessage: ctrl.modelError,
              onRetry: ctrl.initializeModel,
              compact: true,
            ),
          ),
          IconButton(
            tooltip: isDark ? 'Switch to Light Theme' : 'Switch to Dark Theme',
            onPressed: ctrl.toggleTheme,
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              size: 21,
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: <Widget>[
          Expanded(child: _buildActiveScreen()),
          const DisclaimerBanner(compact: true),
        ],
      ),
      bottomNavigationBar: isCompact
          ? NavigationBar(
              selectedIndex: ctrl.destination.index,
              backgroundColor: c.sidebar,
              indicatorColor: c.accentSoft,
              onDestinationSelected: (idx) =>
                  ctrl.setDestination(AppDestination.values[idx]),
              destinations: _navItems.map((item) {
                final count = item.destination == AppDestination.history
                    ? ctrl.history.length
                    : 0;
                return NavigationDestination(
                  icon: count > 0
                      ? Badge.count(count: count, child: Icon(item.icon))
                      : Icon(item.icon),
                  selectedIcon: count > 0
                      ? Badge.count(
                          count: count,
                          child: Icon(item.selectedIcon, color: c.accent),
                        )
                      : Icon(item.selectedIcon, color: c.accent),
                  label: item.shortLabel,
                );
              }).toList(growable: false),
            )
          : null,
    );
  }
}

class _BrandMarkAvatar extends StatelessWidget {
  const _BrandMarkAvatar({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.clinical;
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF050D1A),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.accent.withValues(alpha: 0.45)),
      ),
      child: Image.asset(
        NeuroGuardConstants.logoMarkAssetPath,
        fit: BoxFit.contain,
      ),
    );
  }
}

class _NavSpec {
  const _NavSpec({
    required this.destination,
    required this.label,
    required this.shortLabel,
    required this.icon,
    required this.selectedIcon,
  });

  final AppDestination destination;
  final String label;
  final String shortLabel;
  final IconData icon;
  final IconData selectedIcon;
}
