import 'package:colportando/core/extensions/theme_extensions.dart';
import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/utils/global_labels.dart';
import 'package:flutter/material.dart';

// Indicador minimalista de estado con punto semántico y texto neutro traducido.
class StateFormat extends StatelessWidget {
  final String? code;
  final String status;
  final String? label;
  final String primaryStatus;
  final String secondaryStatus;
  final String tertiaryStatus;
  final String? quaternaryStatus;

  const StateFormat({
    super.key,
    this.code,
    required this.status,
    this.label,
    required this.primaryStatus,
    required this.secondaryStatus,
    required this.tertiaryStatus,
    this.quaternaryStatus,
  });

  @override
  Widget build(BuildContext context) {
    final normalizedStatus = status.trim().toLowerCase();
    final statusColors = <String, Color>{
      primaryStatus.trim().toLowerCase(): AppColor.primary,
      secondaryStatus.trim().toLowerCase(): AppColor.error,
      tertiaryStatus.trim().toLowerCase(): AppColor.gray,
      if (quaternaryStatus != null && quaternaryStatus!.trim().isNotEmpty)
        quaternaryStatus!.trim().toLowerCase(): AppColor.warning,
    };
    final statusColor = statusColors[normalizedStatus] ?? AppColor.gray;
    final displayLabel = (label ?? GlobalLabels.translate(status)).trim();
    final textColor = context.colorScheme.onSurfaceVariant;

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      children: [
        if (code != null && code!.trim().isNotEmpty)
          Text(
            '${code!.trim()}: ',
            style: context.textTheme.labelMedium?.copyWith(color: textColor),
          ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.circle, size: 8, color: statusColor),
            const SizedBox(width: 6),
            Text(
              displayLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.labelMedium?.copyWith(
                color: textColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
