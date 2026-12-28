import styles from './tab-bar-format.module.css';

export interface TabItem {
  id: string;
  label: string;
}

export interface TabBarFormatProps {
  tabs: TabItem[];
  activeTab: string;
  onChange: (tabId: string) => void;
  className?: string;
}

// Selector horizontal de pestañas reutilizable.
export function TabBarFormat({ tabs, activeTab, onChange, className }: TabBarFormatProps) {
  return (
    <div className={`${styles.tabBar} ${className || ''}`.trim()} role="tablist">
      {tabs.map((tab) => {
        const isActive = activeTab === tab.id;
        return (
          <button
            key={tab.id}
            type="button"
            role="tab"
            aria-selected={isActive}
            onClick={() => onChange(tab.id)}
            className={`${styles.tabItem} ${isActive ? styles.active : ''}`}
          >
            {tab.label}
          </button>
        );
      })}
    </div>
  );
}
