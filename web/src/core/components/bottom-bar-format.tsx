import { useLayoutEffect, useRef } from 'react';
import { useLocation, useNavigate } from 'react-router-dom';
import type { SideBarItem } from './side-bar-format';
import styles from './bottom-bar-format.module.css';

export interface BottomBarFormatProps {
  items: SideBarItem[];
}

// Cápsula inferior flotante para móvil con ítems principales y píldora deslizante.
export function BottomBarFormat({ items }: BottomBarFormatProps) {
  const location = useLocation();
  const navigate = useNavigate();
  const barRef = useRef<HTMLElement>(null);
  const primaryItems = items.slice(0, 4);

  useLayoutEffect(() => {
    const syncPill = () => {
      const bar = barRef.current;
      if (!bar) return;
      const activeEl = bar.querySelector<HTMLElement>(`.${styles.active}`);
      if (!activeEl) {
        bar.style.setProperty('--mpill-opacity', '0');
        return;
      }
      bar.style.setProperty('--mpill-x', `${activeEl.offsetLeft}px`);
      bar.style.setProperty('--mpill-w', `${activeEl.offsetWidth}px`);
      bar.style.setProperty('--mpill-opacity', '1');
    };

    syncPill();
    const rafId = requestAnimationFrame(syncPill);
    const observer = typeof ResizeObserver !== 'undefined' && barRef.current ? new ResizeObserver(syncPill) : null;
    if (barRef.current && observer) observer.observe(barRef.current);
    window.addEventListener('resize', syncPill);
    return () => {
      cancelAnimationFrame(rafId);
      observer?.disconnect();
      window.removeEventListener('resize', syncPill);
    };
  }, [location.pathname, primaryItems.length]);

  if (primaryItems.length === 0) return null;

  return (
    <nav ref={barRef} className={styles.bottomBar} aria-label="Navegación móvil">
      <span className={styles.slidingPill} aria-hidden="true" />
      {primaryItems.map((item) => {
        const isActive = location.pathname === item.path || location.pathname.startsWith(`${item.path}/`);
        return (
          <button
            key={item.path}
            type="button"
            title={item.label}
            onClick={() => navigate(item.path)}
            className={`${styles.navItem} ${isActive ? styles.active : ''}`}
          >
            {item.icon}
            {isActive && <span>{item.label}</span>}
          </button>
        );
      })}
    </nav>
  );
}
