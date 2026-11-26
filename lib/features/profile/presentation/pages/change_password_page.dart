// PANTALLA: Cambio de contraseña.
// FUNCIÓN: Validar la contraseña actual y guardar una nueva.
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/utils/validators.dart';
import 'package:donaty_movil/core/utils/form_validation.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/features/profile/presentation/bloc/change_password_bloc.dart';

class ChangePasswordPage extends StatefulWidget {
  final String role;
  final String id;

  const ChangePasswordPage({super.key, required this.role, required this.id});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isExpiredInfoExpanded = false;

  void _onPasswordInputChanged(String _) {
    setState(() {});
  }

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!await validateFormWithInfo(context, _formKey)) return;
    if (!mounted) return;
    if (_newCtrl.text != _confirmCtrl.text) {
      AppDialog.error(
        context,
        'Las contraseñas no coinciden. Revisa que ambas sean iguales e inténtalo de nuevo.',
        title: 'Las contraseñas no coinciden',
      );
      return;
    }
    context.read<ChangePasswordBloc>().add(
      ChangePasswordSubmitted(
        role: widget.role,
        id: widget.id,
        currentPassword: _currentCtrl.text,
        newPassword: _newCtrl.text,
      ),
    );
  }

  Future<void> _onSuccess(BuildContext context) async {
    _currentCtrl.clear();
    _newCtrl.clear();
    _confirmCtrl.clear();
    await AppDialog.success(
      context,
      'Tu contraseña se actualizó correctamente. Ya puedes iniciar sesión con tu nueva credencial de forma inmediata y segura.',
      title: '¡Contraseña actualizada!',
    );
    if (!context.mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final rules = PasswordRules.evaluate(_newCtrl.text);
    final isNewPassFilled = _newCtrl.text.isNotEmpty;
    final isConfirmFilled = _confirmCtrl.text.isNotEmpty;
    final passwordsMatch =
        isNewPassFilled && _newCtrl.text == _confirmCtrl.text;

    // Paleta de colores suaves
    final primaryDark = const Color(0xFF2B3440);
    final cardBgColor = const Color(0xFFF2F4F7);

    return Scaffold(
      backgroundColor: const Color(0xFFD1D7DE),
      appBar: DonatyAppBar(
        title: 'Cambiar Contraseña',
        subtitle: 'Actualiza la seguridad de tu cuenta',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF2B3440)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: primaryDark,
              child: const Icon(
                Icons.person_outline,
                size: 18,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: BlocConsumer<ChangePasswordBloc, ChangePasswordState>(
          listener: (context, state) {
            if (state is ChangePasswordSuccess) {
              _onSuccess(context);
            } else if (state is ChangePasswordFailure) {
              AppDialog.info(
                context,
                state.message,
                title: 'No se pudo actualizar la contraseña',
              );
            }
          },
          builder: (context, state) {
            final loading = state is ChangePasswordLoading;

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header Trust Banner
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardBgColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: primaryDark,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.lock_reset,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: const [
                                    Text(
                                      'Cambiar Contraseña',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF2B3440),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Crea una nueva contraseña para tu cuenta de Donaty EPN.',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Banner interactivo de Caducidad
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF2F4F7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.timer_outlined,
                                color: Color(0xFF566575),
                                size: 22,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '¡Atención! Enlace con caducidad',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: Colors.brown.shade900,
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () => setState(() {
                                  _isExpiredInfoExpanded =
                                      !_isExpiredInfoExpanded;
                                }),
                                child: Icon(
                                  _isExpiredInfoExpanded
                                      ? Icons.expand_less
                                      : Icons.expand_more,
                                  color: Colors.brown.shade800,
                                ),
                              ),
                            ],
                          ),
                          if (_isExpiredInfoExpanded) ...[
                            const SizedBox(height: 6),
                            RichText(
                              text: TextSpan(
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.black87,
                                ),
                                children: const [
                                  TextSpan(
                                    text:
                                        'Los enlaces de recuperación expiran automáticamente por seguridad a los ',
                                  ),
                                  TextSpan(
                                    text: '15 minutos',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  TextSpan(text: ' de su emisión.'),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Campo: Contraseña Actual
                    _buildInputLabel('Contraseña actual'),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _currentCtrl,
                      enabled: !loading,
                      obscureText: _obscureCurrent,
                      textInputAction: TextInputAction.next,
                      decoration: _buildInputDecoration(
                        hintText: 'Ingresa tu contraseña actual',
                        prefixIcon: Icons.lock_outline,
                        obscureText: _obscureCurrent,
                        onToggleVisibility: () =>
                            setState(() => _obscureCurrent = !_obscureCurrent),
                      ),
                      validator: Validators.currentPassword,
                    ),
                    const SizedBox(height: 16),

                    // Campo: Nueva Contraseña
                    _buildInputLabel('Nueva Contraseña', isRequired: true),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _newCtrl,
                      enabled: !loading,
                      onChanged: _onPasswordInputChanged,
                      obscureText: _obscureNew,
                      textInputAction: TextInputAction.next,
                      decoration: _buildInputDecoration(
                        hintText: 'Ingresa tu contraseña',
                        prefixIcon: Icons.key_outlined,
                        obscureText: _obscureNew,
                        onToggleVisibility: () =>
                            setState(() => _obscureNew = !_obscureNew),
                      ),
                      validator: (v) =>
                          Validators.newPassword(v, current: _currentCtrl.text),
                    ),
                    const SizedBox(height: 12),

                    // Indicador de Fortaleza
                    _SegmentedStrengthIndicator(
                      rules: rules,
                      hasText: isNewPassFilled,
                    ),
                    const SizedBox(height: 16),

                    // Campo: Confirmar Contraseña
                    _buildInputLabel('Confirmar Nueva Contraseña'),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _confirmCtrl,
                      enabled: !loading,
                      onChanged: _onPasswordInputChanged,
                      obscureText: _obscureConfirm,
                      textInputAction: TextInputAction.done,
                      decoration: _buildInputDecoration(
                        hintText: 'Repite la nueva contraseña',
                        prefixIcon: Icons.lock_outline,
                        obscureText: _obscureConfirm,
                        onToggleVisibility: () =>
                            setState(() => _obscureConfirm = !_obscureConfirm),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) {
                          return 'Confirma la nueva contraseña';
                        }
                        if (v != _newCtrl.text) {
                          return 'Las contraseñas no coinciden';
                        }
                        return null;
                      },
                      onFieldSubmitted: (_) => _submit(),
                    ),

                    // Banner de coincidencia dinámico
                    if (isConfirmFilled) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: passwordsMatch
                              ? const Color(0xFFE8F5E9)
                              : const Color(0xFFFFEBEE),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              passwordsMatch
                                  ? Icons.check_circle
                                  : Icons.error_outline,
                              size: 18,
                              color: passwordsMatch
                                  ? const Color(0xFF2E7D32)
                                  : const Color(0xFFC62828),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                passwordsMatch
                                    ? 'Las contraseñas coinciden correctamente'
                                    : 'Las contraseñas no coinciden aún',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: passwordsMatch
                                      ? const Color(0xFF1B5E20)
                                      : const Color(0xFFB71C1C),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 24),

                    // Botón Principal
                    SizedBox(
                      height: 48,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: primaryDark,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: loading ? null : _submit,
                        child: loading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: const [
                                  Icon(Icons.save_outlined, size: 20),
                                  SizedBox(width: 8),
                                  Text(
                                    'Guardar Nueva Contraseña',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Pie de Seguridad Institucional
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardBgColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(
                                Icons.verified_user_outlined,
                                size: 18,
                                color: Color(0xFF566575),
                              ),
                              SizedBox(width: 6),
                              Text(
                                'EPN TRUST & CIPHER',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                  color: Color(0xFF2B3440),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Tus credenciales están protegidas con cifrado biométrico y protocolo TLS 256-bit certificado por la Escuela Politécnica Nacional.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF009F6E),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                'Nodo Seguro EPN',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.black54,
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 6.0),
                                child: Text(
                                  '•',
                                  style: TextStyle(color: Colors.black38),
                                ),
                              ),
                              const Text(
                                'ISO/IEC 27001',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildInputLabel(String label, {bool isRequired = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2B3440),
          ),
        ),
        if (isRequired)
          const Text(
            'Requerido',
            style: TextStyle(fontSize: 12, color: Colors.black45),
          ),
      ],
    );
  }

  InputDecoration _buildInputDecoration({
    required String hintText,
    required IconData prefixIcon,
    required bool obscureText,
    required VoidCallback onToggleVisibility,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: Colors.black38, fontSize: 14),
      filled: true,
      fillColor: const Color(0xFFF2F4F7),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      prefixIcon: Icon(prefixIcon, color: Colors.black45, size: 20),
      suffixIcon: IconButton(
        icon: Icon(
          obscureText
              ? Icons.visibility_outlined
              : Icons.visibility_off_outlined,
          color: Colors.black54,
          size: 20,
        ),
        onPressed: onToggleVisibility,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFF2B3440), width: 1.5),
      ),
    );
  }
}

class _SegmentedStrengthIndicator extends StatelessWidget {
  final PasswordRules rules;
  final bool hasText;

  const _SegmentedStrengthIndicator({
    required this.rules,
    required this.hasText,
  });

  @override
  Widget build(BuildContext context) {
    final score = rules.score;

    Color labelColor;
    String labelText;

    if (!hasText) {
      labelColor = Colors.black45;
      labelText = 'Sin ingresar';
    } else if (score <= 2) {
      labelColor = const Color(0xFFBA1A1A);
      labelText = 'Débil';
    } else if (score <= 4) {
      labelColor = const Color(0xFF566575);
      labelText = 'Media';
    } else {
      labelColor = const Color(0xFF009F6E);
      labelText = 'Segura ✓';
    }

    // Colores para las 3 barras segmentadas
    Color getBarColor(int index) {
      if (!hasText) return const Color(0xFF9AA6B2);
      if (score <= 2) {
        return index == 0 ? const Color(0xFFBA1A1A) : const Color(0xFF9AA6B2);
      } else if (score <= 4) {
        return index <= 1 ? const Color(0xFFD69200) : const Color(0xFF9AA6B2);
      } else {
        return const Color(0xFF009F6E);
      }
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F4F7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'NIVEL DE SEGURIDAD',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.black54,
                  letterSpacing: 0.5,
                ),
              ),
              Text(
                labelText,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: labelColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Barras Segmentadas de Progreso
          Row(
            children: List.generate(
              3,
              (index) => Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: 6,
                  margin: EdgeInsets.only(right: index < 2 ? 6 : 0),
                  decoration: BoxDecoration(
                    color: getBarColor(index),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Checklist de Reglas
          _RuleRow(ok: rules.minLength, text: 'Mínimo 8 caracteres'),
          _RuleRow(
            ok: rules.hasUpper,
            text: 'Al menos una letra mayúscula (A-Z)',
          ),
          _RuleRow(ok: rules.hasDigit, text: 'Al menos un número (0-9)'),
          _RuleRow(
            ok: rules.hasSpecial,
            text: 'Al menos un carácter especial (@, #, \$, %, etc.)',
          ),
        ],
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  final bool ok;
  final String text;

  const _RuleRow({required this.ok, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(
            ok ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 16,
            color: ok ? const Color(0xFF009F6E) : Colors.black38,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                color: ok ? const Color(0xFF005236) : Colors.black54,
                fontWeight: ok ? FontWeight.w500 : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
