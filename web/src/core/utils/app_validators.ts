// Validadores centralizados sincronizados con GlobalValidator de la app móvil.
export class AppValidators {
  static validateRequired(value?: string | null): string | null {
    return value == null || value.trim().length === 0 ? 'Campo requerido' : null;
  }

  static validateNumber(value?: string | null): string | null {
    const requiredError = AppValidators.validateRequired(value);
    if (requiredError) return requiredError;
    return /^[0-9]+(\.[0-9]+)?$/.test(value!) ? null : 'Número inválido';
  }

  static validateEmail(value?: string | null): string | null {
    if (value == null || value.trim().length === 0) return 'Campo requerido';
    const emailRegex = /^[-!#$%&'*+/0-9=?A-Z^_a-z{|}~](\.?[-!#$%&'*+/0-9=?A-Z^_a-z`{|}~])*@[a-zA-Z0-9](-*\.?[a-zA-Z0-9])*\.[a-zA-Z](-?[a-zA-Z0-9])+/;
    return !emailRegex.test(value) ? 'Formato de correo inválido' : null;
  }

  static validatePassword(value?: string | null): string | null {
    if (value == null || value.trim().length === 0) return 'Campo requerido';
    return value.length < 12 ? 'La contraseña debe tener al menos 12 caracteres' : null;
  }

  static validateConfirmPassword(value: string | null | undefined, password: string): string | null {
    if (value == null || value.length === 0) return 'Campo requerido';
    return value !== password ? 'Las contraseñas no coinciden' : null;
  }

  static validateEightDigitCode(value?: string | null): string | null {
    if (value == null || value.trim().length === 0) return 'Campo requerido';
    return /^\d{8}$/.test(value.trim()) ? null : 'El código debe tener 8 dígitos';
  }

  static validatePhone(value?: string | null): string | null {
    const phone = value?.trim() ?? '';
    if (phone.length === 0) return null;
    return /^\+[1-9]\d{7,14}$/.test(phone) ? null : 'Usa el formato internacional, ej. +525512345678';
  }

  static validateRequiredMaxLength(value: string | null | undefined, maxLength: number): string | null {
    const requiredError = AppValidators.validateRequired(value);
    if (requiredError) return requiredError;
    return value!.trim().length <= maxLength ? null : `Usa como máximo ${maxLength} caracteres.`;
  }

  static validateOptionalMaxLength(value: string | null | undefined, maxLength: number): string | null {
    return (value ?? '').trim().length <= maxLength ? null : `Usa como máximo ${maxLength} caracteres.`;
  }
}
