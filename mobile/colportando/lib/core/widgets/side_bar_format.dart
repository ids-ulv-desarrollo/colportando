import 'package:colportando/core/extensions/theme_extensions.dart';
import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/widgets/bottom_bar_format.dart';
import 'package:flutter/material.dart';

// Barra lateral adaptativa y colapsable; reutilizable también como Drawer en móvil.
class SideBarFormat extends StatefulWidget {
  final List<BottomBarItem> primaryItems;
  final List<BottomBarItem> secondaryItems;
  final int selectedPrimaryIndex;
  final int? selectedSecondaryIndex;
  final ValueChanged<int>? onPrimaryPressed;
  final ValueChanged<int>? onSecondaryPressed;
  final VoidCallback? onProfileTap;
  final bool initialExpanded;
  final bool isDrawer;

  const SideBarFormat({
    super.key,
    this.primaryItems = const [],
    this.secondaryItems = const [],
    this.selectedPrimaryIndex = -1,
    this.selectedSecondaryIndex,
    this.onPrimaryPressed,
    this.onSecondaryPressed,
    this.onProfileTap,
    this.initialExpanded = false,
    this.isDrawer = false,
  });

  @override
  State<SideBarFormat> createState() => _SideBarFormatState();
}

class _SideBarFormatState extends State<SideBarFormat> {
  late bool _isExpanded;

  static const Duration _animDuration = Duration(milliseconds: 260);
  static const Curve _animCurve = Curves.easeOutCubic;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.isDrawer || widget.initialExpanded;
  }

  @override
  void didUpdateWidget(covariant SideBarFormat oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isDrawer &&
        oldWidget.initialExpanded != widget.initialExpanded) {
      _isExpanded = widget.initialExpanded;
    }
  }

  void _selectAndCloseIfDrawer(VoidCallback? action) {
    action?.call();
    if (widget.isDrawer) Navigator.pop(context);
  }

  List<Widget> _buildSection({
    required List<BottomBarItem> items,
    required int? selectedIndex,
    required ValueChanged<int>? onPressed,
    required bool showLabels,
  }) {
    return [
      for (var i = 0; i < items.length; i++) ...[
        _SidebarNavTile(
          icon: items[i].icon,
          label: items[i].label,
          isSelected: selectedIndex == i,
          showLabel: showLabels,
          onTap: () => _selectAndCloseIfDrawer(() => onPressed?.call(i)),
        ),
        const SizedBox(height: 6),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.theme.brightness == Brightness.dark;
    final surfaceColor = context.colorScheme.surface;
    final borderColor = isDark
        ? AppColor.white.withValues(alpha: 0.12)
        : context.colorScheme.outline.withValues(alpha: 0.18);

    final content = SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showLabels = widget.isDrawer || constraints.maxWidth >= 145;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SidebarHeader(
                showLabels: showLabels,
                isDrawer: widget.isDrawer,
                isExpanded: _isExpanded,
                onToggle: () => setState(() => _isExpanded = !_isExpanded),
              ),
              Divider(height: 1, color: borderColor),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 12,
                  ),
                  children: [
                    ..._buildSection(
                      items: widget.primaryItems,
                      selectedIndex: widget.selectedSecondaryIndex == null
                          ? widget.selectedPrimaryIndex
                          : null,
                      onPressed: widget.onPrimaryPressed,
                      showLabels: showLabels,
                    ),
                    if (widget.primaryItems.isNotEmpty &&
                        widget.secondaryItems.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Divider(height: 1, color: borderColor),
                      ),
                    ..._buildSection(
                      items: widget.secondaryItems,
                      selectedIndex: widget.selectedSecondaryIndex,
                      onPressed: widget.onSecondaryPressed,
                      showLabels: showLabels,
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: borderColor),
              Padding(
                padding: const EdgeInsets.all(10),
                child: _SidebarNavTile(
                  icon: AppIcon.person,
                  label: 'Perfil',
                  isSelected: widget.selectedSecondaryIndex == -1,
                  showLabel: showLabels,
                  onTap: () => _selectAndCloseIfDrawer(widget.onProfileTap),
                ),
              ),
            ],
          );
        },
      ),
    );

    if (widget.isDrawer) {
      return Material(color: surfaceColor, child: content);
    }

    return AnimatedContainer(
      duration: _animDuration,
      curve: _animCurve,
      width: _isExpanded ? 240 : 76,
      margin: const EdgeInsets.fromLTRB(12, 12, 0, 12),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: AppColor.black.withValues(alpha: isDark ? 0.32 : 0.10),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: content,
      ),
    );
  }
}

class _SidebarHeader extends StatelessWidget {
  final bool showLabels;
  final bool isDrawer;
  final bool isExpanded;
  final VoidCallback onToggle;

  const _SidebarHeader({
    required this.showLabels,
    required this.isDrawer,
    required this.isExpanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 60,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          mainAxisAlignment: showLabels
              ? MainAxisAlignment.spaceBetween
              : MainAxisAlignment.center,
          children: [
            if (showLabels)
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppColor.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.all(4),
                      child: Image.asset(
                        'assets/images/logo_t.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        'Colportando',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (!isDrawer)
              Tooltip(
                message: isExpanded ? 'Contraer menú' : 'Expandir menú',
                child: IconButton(
                  onPressed: onToggle,
                  icon: isExpanded
                      ? Icon(
                          Icons.chevron_left_rounded,
                          color: context.colorScheme.onSurfaceVariant,
                        )
                      : AppIcon.menu(color: context.colorScheme.onSurface),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SidebarNavTile extends StatelessWidget {
  final Widget icon;
  final String label;
  final bool isSelected;
  final bool showLabel;
  final VoidCallback onTap;

  const _SidebarNavTile({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.showLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final contentColor = isSelected
        ? AppColor.white
        : context.colorScheme.onSurfaceVariant;

    final tile = AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      height: 46,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: isSelected
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColor.primary,
                  AppColor.primary.withValues(alpha: 0.85),
                ],
              )
            : null,
        border: isSelected
            ? Border.all(color: AppColor.white.withValues(alpha: 0.25))
            : null,
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: AppColor.primary.withValues(alpha: 0.24),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: showLabel ? 14 : 0),
            child: Row(
              mainAxisAlignment: showLabel
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                IconTheme.merge(
                  data: IconThemeData(color: contentColor, size: 22),
                  child: icon,
                ),
                if (showLabel) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: contentColor,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w500,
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

    return showLabel ? tile : Tooltip(message: label, child: tile);
  }
}
