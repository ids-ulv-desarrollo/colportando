import { StateViewFormat } from '@/core/components/state-view-format';
import { AppIcon } from '@/core/theme/app_icon';
import { getClubRoleCodes } from '@/features/workspace/domain/entities/workspace';
import { useWorkspace } from '@/features/workspace/presentation/hooks/useWorkspace';

export interface SectionShellPageProps {
  breadcrumb: string;
  title: string;
  description: string;
  requiresClubContext?: boolean;
}

// Vista base estructural para módulos en espera de implementación o contrato API.
export function SectionShellPage({ breadcrumb, title, description, requiresClubContext = true }: SectionShellPageProps) {
  const { activeClub, activeCampaign } = useWorkspace();
  const roleCodes = getClubRoleCodes(activeClub);

  const contextSummary =
    requiresClubContext && activeClub
      ? `Club activo: ${activeClub.clubName}${activeCampaign ? ` · Campaña: ${activeCampaign.name}` : ''}${roleCodes.length > 0 ? ` · Roles: ${roleCodes.join(', ')}` : ''}`
      : 'Conectado a sesión real.';

  return (
    <section className="col-gap">
      <div className="page-header">
        <div>
          <div className="page-header-breadcrumb">{breadcrumb}</div>
          <h2>{title}</h2>
          <p>{description}</p>
        </div>
      </div>

      <StateViewFormat
        icon={<AppIcon.dashboard size={22} />}
        title={`Módulo ${title}`}
        description={`${description} ${contextSummary}`}
      />
    </section>
  );
}
