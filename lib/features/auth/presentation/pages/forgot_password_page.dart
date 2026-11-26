// PANTALLA: Recuperación de contraseña.
// FUNCIÓN: Solicitar el proceso de recuperación para una cuenta existente.
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/utils/form_validation.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/features/auth/presentation/bloc/forgot_password_bloc.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!await validateFormWithInfo(context, _formKey)) return;
    if (!mounted) return;
    context.read<ForgotPasswordBloc>().add(
      ForgotPasswordSubmitted(_emailController.text.trim()),
    );
  }

  Future<void> _onSuccess(BuildContext context, String email) async {
    await AppDialog.success(
      context,
      'Si $email está registrado, te enviamos las instrucciones para '
      'restablecer tu contraseña. Si no lo ves, revisa la carpeta de spam.',
      title: 'Revisa tu correo',
    );
    if (!context.mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Paleta de colores suaves y neutros EPN
    const backgroundColor = Color(0xFFFAFAFA);
    const cardColor = Colors.white;
    const primaryTextColor = Color(0xFF1F2937);
    const secondaryTextColor = Color(0xFF566575);
    const borderColor = Color(0xFF9AA6B2);
    const softFillColor = Color(0xFFF9FAFB);
    const buttonPrimaryColor = Color(0xFF27272A);

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: DonatyAppBar(
        title: 'Recuperar Contraseña',
        subtitle: 'Restablece el acceso a tu cuenta',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: primaryTextColor),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: softFillColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: borderColor),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.shield_outlined,
                  size: 14,
                  color: secondaryTextColor,
                ),
                SizedBox(width: 4),
                Text(
                  'Seguridad EPN',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: secondaryTextColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: BlocConsumer<ForgotPasswordBloc, ForgotPasswordState>(
          listener: (context, state) {
            if (state is ForgotPasswordFailure) {
              AppDialog.error(
                context,
                state.message,
                title: 'No se pudo enviar el correo',
              );
            } else if (state is ForgotPasswordSuccess) {
              _onSuccess(context, state.email);
            }
          },
          builder: (context, state) {
            final loading = state is ForgotPasswordLoading;

            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 20,
                ),
                child: Column(
                  children: [
                    // --- Header Card ---
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: borderColor),
                      ),
                      color: cardColor,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            // Icono estilizado
                            Container(
                              width: 72,
                              height: 72,
                              decoration: const BoxDecoration(
                                color: softFillColor,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Container(
                                  width: 52,
                                  height: 52,
                                  decoration: const BoxDecoration(
                                    color: buttonPrimaryColor,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.lock_reset,
                                    size: 28,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              '¿Olvidaste tu contraseña?',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: primaryTextColor,
                                fontSize: 18,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Ingresa el correo institucional de tu cuenta politécnica y te enviaremos las instrucciones para restablecerla.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: secondaryTextColor,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // --- Form Card ---
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: borderColor),
                      ),
                      color: cardColor,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Correo Electrónico *',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: primaryTextColor,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                enabled: !loading,
                                textInputAction: TextInputAction.done,
                                decoration: InputDecoration(
                                  labelText: 'Correo electrónico',
                                  labelStyle: const TextStyle(
                                    color: secondaryTextColor,
                                    fontSize: 13,
                                  ),
                                  hintText: 'usuario@ejemplo.com',
                                  prefixIcon: const Icon(
                                    Icons.alternate_email,
                                    size: 20,
                                    color: secondaryTextColor,
                                  ),
                                  fillColor: softFillColor,
                                  filled: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: borderColor,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: primaryTextColor,
                                    ),
                                  ),
                                ),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Ingresa tu correo';
                                  }
                                  final email = v.trim().toLowerCase();
                                  if (!email.contains('@') ||
                                      !email.contains('.')) {
                                    return 'Correo no válido';
                                  }
                                  return null;
                                },
                                onFieldSubmitted: (_) => _submit(),
                              ),
                              const SizedBox(height: 16),

                              // Protocolo criptográfico EPN
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: softFillColor,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: borderColor),
                                ),
                                child: const Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.verified_outlined,
                                      size: 18,
                                      color: primaryTextColor,
                                    ),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Vigencia del enlace',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: primaryTextColor,
                                            ),
                                          ),
                                          SizedBox(height: 2),
                                          Text(
                                            'Por seguridad, los enlaces expiran en 15 minutos y son de uso único.',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: secondaryTextColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),

                              // Botón Enviar
                              SizedBox(
                                height: 48,
                                child: FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: buttonPrimaryColor,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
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
                                      : const Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.send_outlined, size: 18),
                                            SizedBox(width: 8),
                                            Text(
                                              'Enviar instrucciones',
                                              style: TextStyle(fontSize: 14),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Volver a iniciar sesión
                              TextButton(
                                onPressed: loading
                                    ? null
                                    : () => Navigator.of(context).pop(),
                                child: const Text(
                                  'Volver a iniciar sesión',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: secondaryTextColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // --- Tarjeta Mesa de Ayuda DTI - EPN ---
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: softFillColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.support_agent,
                                    size: 18,
                                    color: primaryTextColor,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Mesa de Ayuda DTI - EPN',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: primaryTextColor,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                'Soporte Activo',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: secondaryTextColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Si perdiste acceso a tu cuenta institucional @epn.edu.ec, acude a los canales oficiales de soporte tecnológico.',
                            style: TextStyle(
                              fontSize: 11,
                              color: secondaryTextColor,
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Row(
                            children: [
                              Icon(
                                Icons.mail_outline,
                                size: 13,
                                color: primaryTextColor,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'mesadeayuda@epn.edu.ec',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: primaryTextColor,
                                ),
                              ),
                              SizedBox(width: 8),
                              Text(
                                '•',
                                style: TextStyle(color: secondaryTextColor),
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Ext. 1000 / 1111',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: secondaryTextColor,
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
}
