import { useState } from 'react';
import styles from './select-format.module.css';

export interface SelectOption {
  value: string;
  label: string;
}

export interface SelectFormatProps {
  options: SelectOption[];
  value: string;
  onChange: (value: string) => void;
  label?: string;
  placeholder?: string;
  searchable?: boolean;
  compact?: boolean;
  disabled?: boolean;
}

function normalize(text: string): string {
  return text
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase();
}

// Selector desplegable reutilizable con búsqueda opcional y variante compacta para sidebar.
export function SelectFormat({ options, value, onChange, label, placeholder = 'Seleccionar...', searchable = true, compact = false, disabled = false }: SelectFormatProps) {
  const [open, setOpen] = useState(false);
  const [filter, setFilter] = useState('');
  const currentLabel = options.find((o) => o.value === value)?.label ?? '';
  const visible =
    searchable && filter
      ? options.filter((o) => normalize(o.label).includes(normalize(filter)))
      : options;

  return (
    <div className={`${styles.wrapper} ${compact ? styles.compact : ''}`}>
      {label && <label className={styles.label}>{label}</label>}
      <input
        type={searchable ? 'search' : 'text'}
        readOnly={!searchable}
        disabled={disabled}
        className={styles.input}
        placeholder={placeholder}
        value={open && searchable ? filter : currentLabel}
        onFocus={() => {
          if (disabled) return;
          setFilter('');
          setOpen(true);
        }}
        onBlur={() => setTimeout(() => setOpen(false), 150)}
        onChange={(e) => {
          if (!searchable) return;
          setFilter(e.target.value);
          setOpen(true);
        }}
        onKeyDown={(e) => {
          if (e.key === 'Enter' && visible.length > 0) {
            e.preventDefault();
            onChange(visible[0].value);
            setOpen(false);
            setFilter('');
            e.currentTarget.blur();
          }
        }}
      />
      {open && (
        <div className={styles.menu} role="listbox">
          {visible.length === 0 ? (
            <div className={styles.empty}>Sin resultados</div>
          ) : (
            visible.map((o) => (
              <button
                key={o.value}
                type="button"
                role="option"
                aria-selected={o.value === value}
                className={`${styles.option} ${o.value === value ? styles.active : ''}`}
                onMouseDown={() => {
                  onChange(o.value);
                  setOpen(false);
                  setFilter('');
                }}
              >
                {o.label}
              </button>
            ))
          )}
        </div>
      )}
    </div>
  );
}
