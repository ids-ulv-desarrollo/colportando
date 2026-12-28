import { useCallback, useEffect, useState } from 'react';
import { flushSync } from 'react-dom';

export type ThemeMode = 'system' | 'light' | 'dark';

const STORAGE_KEY = 'colportando_theme_mode';

function readStoredMode(): ThemeMode {
  const saved = localStorage.getItem(STORAGE_KEY);
  return saved === 'light' || saved === 'dark' || saved === 'system' ? saved : 'system';
}

// Aplica el atributo data-theme en <html> para respetar claro, oscuro o sistema.
export function applyThemeMode(mode: ThemeMode) {
  const root = document.documentElement;
  if (mode === 'system') root.removeAttribute('data-theme');
  else root.setAttribute('data-theme', mode);
}

// Inicializa el tema guardado antes del primer renderizado.
export function initThemeMode() {
  applyThemeMode(readStoredMode());
}

// Hook para alternar tema claro/oscuro/sistema con revelación circular animada.
export function useThemeMode() {
  const [themeMode, setThemeModeState] = useState<ThemeMode>(readStoredMode);

  useEffect(() => {
    applyThemeMode(themeMode);
  }, [themeMode]);

  const setThemeMode = useCallback((nextMode: ThemeMode, event?: { clientX: number; clientY: number }) => {
    if (nextMode === themeMode) return;
    localStorage.setItem(STORAGE_KEY, nextMode);

    const startVT = (document as Document & {
      startViewTransition?: (cb: () => void) => { ready: Promise<void> };
    }).startViewTransition?.bind(document);

    if (!startVT || window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
      applyThemeMode(nextMode);
      setThemeModeState(nextMode);
      return;
    }

    const x = event?.clientX ?? window.innerWidth / 2;
    const y = event?.clientY ?? window.innerHeight / 2;
    const endRadius = Math.hypot(Math.max(x, window.innerWidth - x), Math.max(y, window.innerHeight - y));

    const transition = startVT(() => {
      applyThemeMode(nextMode);
      flushSync(() => setThemeModeState(nextMode));
    });

    transition.ready.then(() => {
      document.documentElement.animate(
        { clipPath: [`circle(0px at ${x}px ${y}px)`, `circle(${endRadius}px at ${x}px ${y}px)`] },
        { duration: 500, easing: 'cubic-bezier(0.22, 1, 0.36, 1)', pseudoElement: '::view-transition-new(root)' },
      );
    }).catch(() => {});
  }, [themeMode]);

  return { themeMode, setThemeMode };
}
