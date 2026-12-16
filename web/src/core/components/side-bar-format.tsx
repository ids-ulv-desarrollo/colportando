import { useLayoutEffect, useRef, useState } from 'react';
import type { ReactNode } from 'react';
import { useLocation, useNavigate } from 'react-router-dom';
import { AppIcon } from '../theme/app_icon';
import styles from './side-bar-format.module.css';

export interface SideBarItem {
  path: string;
  label: string;
  icon: ReactNode;
}

export interface SideBarFormatProps {
  mode: 'rail' | 'expanded';
  items: SideBarItem[];
  sectionTitle?: string;
  headerSlot?: ReactNode;
  footerItems?: SideBarItem[];
  isDrawer?: boolean;
  onCloseDrawer?: () => void;
  onBrandClick?: () => void;
  onLogout?: () => void;
}

// Barra lateral flotante (y modo Drawer para móvil) con píldora deslizante vertical y glassmorphism.
export function SideBarFormat({
  mode,
  items,
  sectionTitle,
  headerSlot,
  footerItems = [],
  isDrawer = false,
  onCloseDrawer,
  onBrandClick,
  onLogout,
}: SideBarFormatProps) {
  const location = useLocation();
  const navigate = useNavigate();
  const [isExpanded, setIsExpanded] = useState(isDrawer || mode === 'expanded');
  const navRef = useRef<HTMLElement>(null);
  const effectiveMode = isDrawer || isExpanded ? 'expanded' : 'rail';

  useLayoutEffect(() => {
    const syncPill = () => {
      const nav = navRef.current;
      if (!nav) return;
      const activeEl = nav.querySelector<HTMLElement>(`.${styles.active}`);
      if (!activeEl) {
        nav.style.setProperty('--pill-opacity', '0');
        return;
      }
      nav.style.setProperty('--pill-y', `${activeEl.offsetTop}px`);
      nav.style.setProperty('--pill-h', `${activeEl.offsetHeight}px`);
      nav.style.setProperty('--pill-opacity', '1');
    };

    syncPill();
    window.addEventListener('resize', syncPill);
    return () => window.removeEventListener('resize', syncPill);
  }, [location.pathname, isExpanded, isDrawer, items.length]);

  const navigateItem = (path: string) => {
    navigate(path);
    onCloseDrawer?.();
  };

  const renderItem = (item: SideBarItem) => {
    const isActive = location.pathname === item.path || location.pathname.startsWith(`${item.path}/`);
    return (
      <button
        key={item.path}
        type="button"
        title={item.label}
        onClick={() => navigateItem(item.path)}
        className={`${styles.navItem} ${isActive ? styles.active : ''}`}
      >
        {item.icon}
        <span className={styles.navLabel}>{item.label}</span>
      </button>
    );
  };

  const aside = (
    <aside
      className={`${styles.sidebar} ${styles[effectiveMode]} ${isDrawer ? styles.drawerMode : styles.desktopSidebar}`}
      onClick={isDrawer ? (e) => e.stopPropagation() : undefined}
      aria-label={isDrawer ? 'Menú completo' : 'Navegación principal'}
    >
      <div className={styles.headerRow}>
        {(isExpanded || isDrawer) && (
          <button
            type="button"
            className={styles.brand}
            onClick={() => {
              onBrandClick?.();
              onCloseDrawer?.();
            }}
          >
            <img src="/logo.svg" alt="" width={22} height={22} />
            <span>Colportando</span>
          </button>
        )}
        <button
          type="button"
          className={styles.toggleBtn}
          onClick={() => (isDrawer ? onCloseDrawer?.() : setIsExpanded((prev) => !prev))}
          aria-label={isDrawer ? 'Cerrar menú' : isExpanded ? 'Contraer menú' : 'Expandir menú'}
          title={isDrawer ? 'Cerrar menú' : isExpanded ? 'Contraer menú' : 'Expandir menú'}
        >
          {isDrawer ? <AppIcon.cancel size={20} /> : <AppIcon.menu size={20} />}
        </button>
      </div>

      {(isExpanded || isDrawer) && headerSlot && <div className={styles.selectors}>{headerSlot}</div>}
      {(isExpanded || isDrawer) && sectionTitle && <div className={styles.sectionLabel}>{sectionTitle}</div>}

      <nav ref={navRef} className={styles.nav}>
        <span className={styles.slidingPill} aria-hidden="true" />
        {items.map((item, idx) => (
          <span key={item.path} className={styles.navEntry}>
            {isDrawer && idx === 4 && <span className={styles.sectionDivider} aria-hidden="true" />}
            {renderItem(item)}
          </span>
        ))}
      </nav>

      {(footerItems.length > 0 || onLogout) && (
        <div className={styles.footer}>
          {footerItems.map(renderItem)}
          {onLogout && (
            <button
              type="button"
              title="Salir"
              onClick={() => {
                onCloseDrawer?.();
                onLogout();
              }}
              className={styles.navItem}
            >
              <AppIcon.logout size={20} />
              <span className={styles.navLabel}>Salir</span>
            </button>
          )}
        </div>
      )}
    </aside>
  );

  if (isDrawer) {
    return (
      <div className={styles.drawerBackdrop} onClick={onCloseDrawer} role="presentation">
        {aside}
      </div>
    );
  }

  return aside;
}
