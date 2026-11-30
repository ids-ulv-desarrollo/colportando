import 'package:colportando/core/constants/strings_constants.dart';

class GlobalValidator {
  // Validador para campos requeridos.
  static String? validateRequired(String? value) {
    return value == null || value.trim().isEmpty
        ? StringsConstants.campoRequerido
        : null;
  }

  // Validador de números.
  static String? validateNumber(String? value) {
    final numRegex = RegExp(r"^[0-9]+(\.[0-9]+)?$");
    return validateRequired(value) ??
        (numRegex.hasMatch(value!) ? null : "Número inválido");
  }

  // Validador del precio obligatorio de un libro.
  static String? validateBookPrice(String? value) {
    final requiredError = validateRequired(value);
    if (requiredError != null) return requiredError;
    final price = double.tryParse(value!.trim().replaceAll(',', '.'));
    if (price == null || !price.isFinite) return "Ingresa un precio válido.";
    return price <= 0 ? "Ingresa un precio válido." : null;
  }

  // Validador de campos únicos.
  static String? validateUnique(String? value) {
    return value == null || value.trim().isEmpty ? "Nº" : null;
  }

  // Validador de correo electrónico.
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return StringsConstants.campoRequerido;
    }
    final emailRegex = RegExp(
      r"^[-!#$%&'*+\/0-9=?A-Z^_a-z{|}~](\.?[-!#$%&'*+\/0-9=?A-Z^_a-z`{|}~])*@[a-zA-Z0-9](-*\.?[a-zA-Z0-9])*\.[a-zA-Z](-?[a-zA-Z0-9])+",
    );
    return !emailRegex.hasMatch(value) ? "Formato de correo inválido" : null;
  }

  // Validador de contraseña (mínimo 8 caracteres según backend).
  static String? validatePassword(String? value) {
    if (value == null || value.trim().isEmpty) {
      return StringsConstants.campoRequerido;
    }
    return value.length < 8
        ? "La contraseña debe tener al menos 8 caracteres"
        : null;
  }

  // Validador de confirmación de contraseña.
  static String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return StringsConstants.campoRequerido;
    }
    return value != password ? "Las contraseñas no coinciden" : null;
  }

  // Validador de código de verificación numérico de 8 dígitos.
  static String? validateEightDigitCode(String? value) {
    if (value == null || value.trim().isEmpty) {
      return StringsConstants.campoRequerido;
    }
    return RegExp(r'^\d{8}$').hasMatch(value.trim())
        ? null
        : "El código debe tener 8 dígitos";
  }

  // Validador de código alfanumérico de invitación (12 a 15 caracteres).
  static String? validateInvitationCode(String? value) {
    final code = value?.trim() ?? "";
    if (code.isEmpty) return StringsConstants.campoRequerido;
    return RegExp(r'^[A-Za-z0-9-]{12,15}$').hasMatch(code)
        ? null
        : "El código debe tener de 12 a 15 caracteres";
  }

  // Validador de teléfono en formato internacional E.164 (opcional).
  static String? validatePhone(String? value) {
    final phone = value?.trim() ?? "";
    if (phone.isEmpty) return null;
    return RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(phone)
        ? null
        : "Usa el formato internacional, ej. +525512345678";
  }

  // Validador de código de capacitación (1-60 caracteres, letras sin acentos, números, guion o guion bajo).
  static String? validateTrainingCode(String? value) {
    final requiredError = validateRequired(value);
    if (requiredError != null) return requiredError;
    return RegExp(r'^[A-Za-z0-9_-]{1,60}$').hasMatch(value!.trim())
        ? null
        : "Usa solo letras sin acentos, números, guion o guion bajo.";
  }

  // Parsea una fecha real en formato YYYY-MM-DD (evita fechas inválidas como 2026-02-31).
  static DateTime? parseIsoDate(String text) {
    final trimmed = text.trim();
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(trimmed)) return null;
    final date = DateTime.tryParse(trimmed);
    if (date == null) return null;
    final formatted =
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
    return formatted == trimmed ? date : null;
  }

  // Validador de fecha opcional con formato YYYY-MM-DD.
  static String? validateOptionalDate(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty || parseIsoDate(text) != null) return null;
    return "Usa una fecha válida con formato AAAA-MM-DD.";
  }

  // Validador de fecha de fin opcional que no sea anterior a la fecha de inicio.
  static String? validateEndDate(String? value, String? startDateText) {
    final dateError = validateOptionalDate(value);
    if (dateError != null) return dateError;
    final endsOn = parseIsoDate(value ?? '');
    final startsOn = parseIsoDate(startDateText ?? '');
    if (endsOn != null && startsOn != null && endsOn.isBefore(startsOn)) {
      return "La fecha de fin no puede ser anterior a la de inicio.";
    }
    return null;
  }

  // Parsea una fecha y hora local en formato YYYY-MM-DD HH:mm (evita valores inexistentes).
  static DateTime? parseLocalDateTime(String text) {
    final match = RegExp(
      r'^(\d{4}-\d{2}-\d{2}) (\d{2}):(\d{2})$',
    ).firstMatch(text.trim());
    if (match == null) return null;
    final date = parseIsoDate(match.group(1)!);
    final hour = int.parse(match.group(2)!);
    final minute = int.parse(match.group(3)!);
    if (date == null || hour > 23 || minute > 59) return null;
    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  // Validador de fecha y hora obligatoria con formato YYYY-MM-DD HH:mm.
  static String? validateDateTime(String? value) {
    final requiredError = validateRequired(value);
    if (requiredError != null) return requiredError;
    return parseLocalDateTime(value!) == null
        ? "Usa una fecha y hora válidas con formato AAAA-MM-DD HH:mm."
        : null;
  }

  // Validador de fecha y hora de fin posterior a la de inicio.
  static String? validateEndDateTime(String? value, String? startText) {
    final dateTimeError = validateDateTime(value);
    if (dateTimeError != null) return dateTimeError;
    final endsAt = parseLocalDateTime(value!)!;
    final startsAt = parseLocalDateTime(startText ?? '');
    if (startsAt != null && !endsAt.isAfter(startsAt)) {
      return "La fecha y hora de fin deben ser posteriores a las de inicio.";
    }
    return null;
  }

  // Validador de identificador UUID (por ejemplo, el membershipId leído de un QR).
  static String? validateUuid(String? value) {
    final requiredError = validateRequired(value);
    if (requiredError != null) return requiredError;
    return RegExp(
          r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
        ).hasMatch(value!.trim())
        ? null
        : "Identificador inválido.";
  }

  // Validador opcional de entero mayor que 0; vacío significa que no se envía.
  static String? validateOptionalPositiveInteger(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    final number = RegExp(r'^\d+$').hasMatch(text) ? int.tryParse(text) : null;
    return number != null && number > 0
        ? null
        : "Usa un número entero mayor que 0.";
  }

  // Validador opcional de porcentaje mayor que 0 y hasta 100; admite decimales con punto.
  static String? validateOptionalPercentage(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    final number = RegExp(r'^\d+(\.\d+)?$').hasMatch(text)
        ? double.tryParse(text)
        : null;
    return number != null && number.isFinite && number > 0 && number <= 100
        ? null
        : "Usa un porcentaje mayor que 0 y hasta 100, con punto decimal.";
  }

  // Separa los códigos de evidencia por comas y recorta cada uno; conserva las entradas vacías.
  static List<String> parseEvidenceCodes(String text) =>
      text.split(',').map((code) => code.trim()).toList();

  // Validador opcional de códigos de evidencia: hasta 30, de 1 a 60 caracteres A-Z, 0-9, guion o guion bajo.
  static String? validateEvidenceCodes(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    final codes = parseEvidenceCodes(text);
    if (codes.length > 30) return "Usa como máximo 30 códigos.";
    final invalid = codes
        .where((code) => !RegExp(r'^[A-Z0-9_-]{1,60}$').hasMatch(code))
        .map((code) => code.isEmpty ? '(vacío)' : code)
        .toList();
    return invalid.isEmpty ? null : "Códigos inválidos: ${invalid.join(', ')}.";
  }

  // Validador de texto obligatorio que, sin espacios exteriores, no supera el máximo indicado.
  static String? validateRequiredMaxLength(String? value, int maxLength) {
    final requiredError = validateRequired(value);
    if (requiredError != null) return requiredError;
    return value!.trim().length <= maxLength
        ? null
        : "Usa como máximo $maxLength caracteres.";
  }

  // Validador de texto opcional que, sin espacios exteriores, no supera el máximo indicado.
  static String? validateOptionalMaxLength(String? value, int maxLength) {
    return (value ?? '').trim().length <= maxLength
        ? null
        : "Usa como máximo $maxLength caracteres.";
  }

  // Validador de un único código de evidencia obligatorio: 1 a 60 caracteres A-Z, 0-9, guion o guion bajo.
  static String? validateEvidenceCode(String? value) {
    final requiredError = validateRequired(value);
    if (requiredError != null) return requiredError;
    return RegExp(r'^[A-Z0-9_-]{1,60}$').hasMatch(value!.trim())
        ? null
        : "Usa de 1 a 60 caracteres: mayúsculas sin acentos, números, guion o guion bajo.";
  }
}
