import 'package:colportando/core/extensions/theme_extensions.dart';
import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/widgets/display/avatar_format.dart';
import 'package:colportando/core/widgets/layout/container_format.dart';
import 'package:colportando/core/widgets/display/icon_format.dart';
import 'package:colportando/core/widgets/display/text_format.dart';
import 'package:flutter/material.dart';

// Tarjeta para listas con banda inferior extendida de borde a borde para código y estado.
class ContainerListTile extends StatefulWidget {
  final Function()? onPressed;
  final dynamic title;
  final Widget? icon;
  final Widget? leading;
  final String? avatarName;
  final String? avatarUrl;
  final String? subtitle;
  final dynamic subsubtitle;
  final String? footerText;
  final Widget? status;
  final Widget? trailing;
  final bool showTrailing;
  final Color? color;
  final Widget? body;
  final List<Widget> expandedChild;

  const ContainerListTile({
    super.key,
    this.onPressed,
    required this.title,
    this.icon,
    this.leading,
    this.avatarName,
    this.avatarUrl,
    this.subtitle,
    this.subsubtitle,
    this.footerText,
    this.status,
    this.trailing,
    this.showTrailing = true,
    this.color,
    this.body,
    this.expandedChild = const [],
  });

  @override
  State<ContainerListTile> createState() => _ContainerListTileState();
}

class _ContainerListTileState extends State<ContainerListTile> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final hasExpanded = widget.expandedChild.isNotEmpty;
    final hasFooter =
        (widget.footerText != null && widget.footerText!.trim().isNotEmpty) ||
        widget.status != null;
    final isDark = context.theme.brightness == Brightness.dark;
    final dividerColor = isDark
        ? AppColor.white.withValues(alpha: 0.08)
        : context.colorScheme.outline.withValues(alpha: 0.14);

    return ContainerFormat(
      padding: EdgeInsets.zero,
      onPressed: hasExpanded
          ? () => setState(() => _isExpanded = !_isExpanded)
          : widget.onPressed,
      children: [
        Padding(
          padding: AppSpacing.paddingSmall,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                leading:
                    widget.leading ??
                    (widget.avatarName != null
                        ? AvatarFormat(
                            name: widget.avatarName!,
                            avatarUrl: widget.avatarUrl,
                          )
                        : widget.icon != null
                        ? IconFormat(icon: widget.icon!, color: widget.color)
                        : null),
                title: widget.title is Widget
                    ? widget.title
                    : TextFormat.subtitle(widget.title),
                subtitle: widget.subsubtitle != null
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (widget.subtitle != null)
                            TextFormat.body(widget.subtitle!),
                          widget.subsubtitle is String
                              ? TextFormat.label(widget.subsubtitle)
                              : widget.subsubtitle,
                        ],
                      )
                    : widget.subtitle != null
                    ? TextFormat.bodySecondary(widget.subtitle!)
                    : null,
                contentPadding: AppSpacing.paddingSymetric8_0,
                trailing: widget.showTrailing
                    ? (widget.trailing ??
                          (hasExpanded
                              ? (_isExpanded
                                    ? AppIcon.arrowUp
                                    : AppIcon.arrowDown)
                              : (widget.onPressed != null
                                    ? AppIcon.arrowRight
                                    : null)))
                    : null,
              ),
              if (widget.body != null) widget.body!,
              if (_isExpanded) ...widget.expandedChild,
            ],
          ),
        ),
        if (hasFooter)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColor.backgroundDark.withValues(alpha: 0.45)
                  : AppColor.black.withValues(alpha: 0.035),
              border: Border(
                top: BorderSide(
                  color: isDark ? dividerColor : const Color(0x120F172A),
                ),
              ),
            ),
            child: Row(
              children: [
                if (widget.footerText != null &&
                    widget.footerText!.trim().isNotEmpty)
                  Expanded(child: TextFormat.label(widget.footerText!.trim()))
                else
                  const Spacer(),
                if (widget.status != null) widget.status!,
              ],
            ),
          ),
      ],
    );
  }
}
