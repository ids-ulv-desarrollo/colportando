import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/widgets/text_format.dart';
import 'package:flutter/material.dart';

class StateFormat extends StatelessWidget {
  final String? code;
  final String status;
  final String? label;
  final String primaryStatus;
  final String secondaryStatus;
  final String tertiaryStatus;

  const StateFormat({
    super.key,
    this.code,
    required this.status,
    this.label,
    required this.primaryStatus,
    required this.secondaryStatus,
    required this.tertiaryStatus,
  });

  @override
  Widget build(BuildContext context) {
    final normalizedStatus = status.trim().toLowerCase();
    final statusColors = {
      primaryStatus.trim().toLowerCase(): AppColor.primary,
      secondaryStatus.trim().toLowerCase(): AppColor.error,
      tertiaryStatus.trim().toLowerCase(): AppColor.gray,
    };
    final statusColor = statusColors[normalizedStatus] ?? AppColor.gray;

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        if (code != null && code!.trim().isNotEmpty)
          TextFormat.bodySecondary('${code!.trim()} ·'),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.circle, size: 8, color: statusColor),
            const SizedBox(width: 4),
            Flexible(
              child: TextFormat.bodySecondary(
                (label ?? status).trim(),
                color: statusColor,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
