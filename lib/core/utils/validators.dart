class PasswordRules {
  final bool minLength;
  final bool hasUpper;
  final bool hasLower;
  final bool hasDigit;
  final bool hasSpecial;

  const PasswordRules({
    required this.minLength,
    required this.hasUpper,
    required this.hasLower,
    required this.hasDigit,
    required this.hasSpecial,
  });

  factory PasswordRules.evaluate(String p) => PasswordRules(
    minLength: p.length >= 8,
    hasUpper: RegExp(r'[A-Z]').hasMatch(p),
    hasLower: RegExp(r'[a-z]').hasMatch(p),
    hasDigit: RegExp(r'\d').hasMatch(p),
    hasSpecial: RegExp(r'[^A-Za-z0-9]').hasMatch(p),
  );

  int get score => [
    minLength,
    hasUpper,
    hasLower,
    hasDigit,
    hasSpecial,
  ].where((rule) => rule).length;

  bool get isStrong => score == 5;
}

class Validators {
  Validators._();

  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$',
  );
  static final RegExp _nameRegex = RegExp(
    r"^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+(?:[ '\-][A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+)*$",
  );
  static final RegExp _phoneRegex = RegExp(r'^\d{10}$');

  static String normalizePhone(String value) =>
      value.replaceAll(RegExp(r'[\s\-()]'), '');

  static String? name(String? v, {required String label}) {
    final value = (v ?? '').trim();
    if (value.isEmpty) return 'Ingresa tu $label';
    if (value.length < 2) return 'El $label es muy corto';
    if (value.length > 50) return 'El $label es muy largo (máx. 50)';
    if (!_nameRegex.hasMatch(value)) return 'El $label solo puede tener letras';
    return null;
  }

  static String? address(String? v, {bool required = true}) {
    final value = (v ?? '').trim();
    if (value.isEmpty) return required ? 'Ingresa tu dirección' : null;
    if (value.length < 5) return 'La dirección es muy corta';
    if (value.length > 200) return 'La dirección es muy larga (máx. 200)';
    return null;
  }

  static String? phone(String? v) {
    final value = normalizePhone((v ?? '').trim());
    if (value.isEmpty) return 'Ingresa tu teléfono';
    if (!_phoneRegex.hasMatch(value)) {
      return 'El teléfono debe tener exactamente 10 dígitos';
    }
    return null;
  }

  static String? optionalPhone(String? v) {
    if ((v ?? '').trim().isEmpty) return null;
    return phone(v);
  }

  static String? email(String? v) {
    final value = (v ?? '').trim();
    if (value.isEmpty) return 'Ingresa tu correo';
    if (!_emailRegex.hasMatch(value)) return 'Correo no válido';
    return null;
  }

  static String? currentPassword(String? v) {
    if (v == null || v.isEmpty) return 'Ingresa tu contraseña actual';
    return null;
  }

  static String? newPassword(String? v, {String? current}) {
    final value = v ?? '';
    if (value.isEmpty) return 'Ingresa la nueva contraseña';
    if (value.length > 64) return 'Máximo 64 caracteres';
    if (!PasswordRules.evaluate(value).isStrong) {
      return 'La contraseña no cumple todos los requisitos';
    }
    if (current != null && current.isNotEmpty && value == current) {
      return 'La nueva contraseña debe ser distinta a la actual';
    }
    return null;
  }
}
