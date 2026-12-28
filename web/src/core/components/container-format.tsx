import type { HTMLAttributes } from 'react';
import styles from './container-format.module.css';

export type ContainerVariant = 'primary' | 'secondary';

export interface ContainerFormatProps extends HTMLAttributes<HTMLDivElement> {
  variant?: ContainerVariant;
  isAuth?: boolean;
}

// Superficie plana con borde sutil sin anidamiento recargado.
  export function ContainerFormat({ variant = 'primary', isAuth = false, children, className, ...rest }: ContainerFormatProps) {
    const classNames = [
      styles.container,
      styles[variant],
      isAuth ? styles.auth : '',
      className || '',
    ]
      .filter(Boolean)
      .join(' ');

    return (
      <div className={classNames} {...rest}>
        {children}
      </div>
    );
  }
