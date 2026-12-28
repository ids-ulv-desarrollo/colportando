import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/utils/global_labels.dart';
import 'package:colportando/core/widgets/display/container_list_tile_format.dart';
import 'package:colportando/core/widgets/display/state_format.dart';
import 'package:colportando/features/catalog/domain/entities/catalog.dart';
import 'package:flutter/material.dart';

// Tarjeta de resumen para cada catálogo asignado a una campaña.
class CampaignCatalogTile extends StatelessWidget {
  final CampaignCatalog catalog;
  final VoidCallback onDetails;

  const CampaignCatalogTile({
    super.key,
    required this.catalog,
    required this.onDetails,
  });

  @override
  Widget build(BuildContext context) {
    return ContainerListTile(
      title: catalog.name,
      subtitle: catalog.sourceName,
      footerText: '${catalog.items.length} libros incluidos',
      status: StateFormat(
        status: catalog.status,
        label: GlobalLabels.translate(catalog.status),
        primaryStatus: 'ACTIVE',
        secondaryStatus: 'CLOSED',
        tertiaryStatus: 'ARCHIVED',
        quaternaryStatus: 'DRAFT',
      ),
      icon: AppIcon.catalog,
      showTrailing: true,
      onPressed: onDetails,
    );
  }
}
