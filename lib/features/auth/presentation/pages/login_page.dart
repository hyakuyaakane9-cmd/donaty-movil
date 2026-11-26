// PANTALLA: Inicio de sesión.
// FUNCIÓN: Autenticar al usuario y dirigirlo a las secciones de su rol.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/biometric/biometric_service.dart';
import 'package:donaty_movil/core/constants/app_roles.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/core/session/session_activity_service.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/google_logo.dart';
import 'package:donaty_movil/core/utils/form_validation.dart';
import 'package:donaty_movil/features/auth/domain/entities/user.dart';
import 'package:donaty_movil/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:donaty_movil/features/auth/presentation/bloc/forgot_password_bloc.dart';
import 'package:donaty_movil/features/auth/presentation/bloc/register_bloc.dart';
import 'package:donaty_movil/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:donaty_movil/features/auth/presentation/pages/home_page.dart';
import 'package:donaty_movil/features/auth/presentation/pages/register_page.dart';

enum UserType { admin, collector, donor }

class LoginPage extends StatefulWidget {
  final String? initialMessage;

  const LoginPage({super.key, this.initialMessage});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscure = true;
  UserType _selectedUserType = UserType.donor;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    final message = widget.initialMessage;
    if (message != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        AppDialog.message(context, message);
      });
    }
  }

  /// Rol que se envía según el tipo de usuario elegido.
  String get _roleKey {
    switch (_selectedUserType) {
      case UserType.admin:
        return AppRoles.admin;
      case UserType.collector:
        return AppRoles.recolector;
      case UserType.donor:
        return AppRoles.donante;
    }
  }

  Future<void> _submit() async {
    if (!await validateFormWithInfo(context, _formKey)) return;
    if (!mounted) return;
    final bio = sl<BiometricService>();
    final pendingSession = await bio.readSession(role: _roleKey);
    final email = _emailController.text.trim().toLowerCase();
    final samePendingAccount =
        pendingSession != null &&
        pendingSession.user.pendingApproval &&
        pendingSession.user.email.toLowerCase() == email;

    if (samePendingAccount &&
        AppRoles.normalize(pendingSession.user.role) !=
            AppRoles.normalize(_roleKey)) {
      if (!mounted) return;
      AppDialog.info(
        context,
        'La huella está configurada para el rol '
        '${AppRoles.label(pendingSession.user.role)}. Selecciona ese mismo rol.',
        title: 'Rol incorrecto',
      );
      return;
    }
    final collectorPendingFlag =
        AppRoles.normalize(_roleKey) == AppRoles.recolector &&
        await bio.isPendingApproval(email, role: _roleKey);
    if (samePendingAccount || collectorPendingFlag) {
      if (!mounted) return;
      AppDialog.info(
        context,
        'Tu cuenta de recolector está esperando la aprobación del administrador. '
        'Después del primer ingreso, utiliza la huella con el mismo rol.',
        title: 'Cuenta pendiente',
      );
      return;
    }
    if (!mounted) return;
    context.read<AuthBloc>().add(
      LoginSubmitted(
        _emailController.text.trim(),
        _passwordController.text,
        _roleKey,
      ),
    );
  }

  Future<void> _loginWithGoogle() async {
    context.read<AuthBloc>().add(GoogleLoginRequested(_roleKey));
  }

  Future<void> _loginWithBiometrics() async {
    final bio = sl<BiometricService>();

    try {
      final accounts = await bio.readSessionsForRole(_roleKey);
      if (accounts.isEmpty) {
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Vincula tu cuenta primero'),
            content: const Text(
              'Para usar la huella o Face ID con este rol, inicia sesión una '
              'vez con tu correo y contraseña. Al entrar, acepta “Activar” '
              'para guardar esta cuenta en el dispositivo. Después podrás '
              'usar directamente la biometría.',
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Entendido'),
              ),
            ],
          ),
        );
        return;
      }

      final reason = await bio.unavailableReason();
      if (!mounted) return;

      // Si no hay biometría configurada, ofrecer abrir los ajustes.
      if (reason != null) {
        final openSettings = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Activar reconocimiento biométrico'),
            content: Text(
              '$reason\n\n¿Quieres abrir los ajustes de tu teléfono '
              'para revisar o configurar la huella?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Abrir ajustes'),
              ),
            ],
          ),
        );

        if (openSettings == true) {
          await bio.openEnrollmentSettings();
        }
        return;
      }

      String? selectedEmail = accounts.first.user.email;
      if (accounts.length > 1) {
        selectedEmail = await showDialog<String>(
          context: context,
          builder: (dialogContext) => SimpleDialog(
            title: const Text('Selecciona una cuenta'),
            children: [
              for (final account in accounts)
                SimpleDialogOption(
                  onPressed: () =>
                      Navigator.pop(dialogContext, account.user.email),
                  child: Text(account.user.email),
                ),
            ],
          ),
        );
        if (selectedEmail == null) return;
      }

      if (!mounted) return;
      context.read<AuthBloc>().add(
        BiometricLoginRequested(_roleKey, email: selectedEmail),
      );
    } catch (e) {
      debugPrint('Error al iniciar con biometría: $e');
      if (!mounted) return;

      AppDialog.message(
        context,
        'No se pudo comprobar la disponibilidad de la huella.',
      );
    }
  }

  Future<void> _onAuthSuccess(AuthSuccess state) async {
    await sl<SessionActivityService>().sessionStarted();
    await sl<DioClient>().refreshOfflineStatus();
    unawaited(sl<DioClient>().syncPendingOperations());
    if (state.user.pendingApproval) {
      await sl<BiometricService>().markPendingApproval(
        state.user.email,
        role: state.user.role,
      );
    }
    // Con biometría ya hay sesión guardada: no se vuelve a ofrecer.
    if (!state.viaBiometric) {
      await _offerBiometrics(state.user);
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => HomePage(user: state.user)),
    );
  }

  Future<void> _offerBiometrics(User user) async {
    final bio = sl<BiometricService>();
    try {
      if (!await bio.isAvailable()) return;

      // Pidió activarla en el registro: se confirma con la huella.
      if (await bio.consumePendingFor(user.email, role: user.role)) {
        final enrolled = await bio.enroll(user);
        if (!enrolled && mounted) _showEnrollmentFailure();
        return;
      }

      // Cada combinación de rol y correo conserva su propia sesión biométrica.
      final accounts = await bio.readSessionsForRole(user.role);
      final alreadyEnrolled = accounts.any(
        (account) =>
            account.user.email.trim().toLowerCase() ==
            user.email.trim().toLowerCase(),
      );
      if (alreadyEnrolled) {
        await bio.refreshEnrolledSession(user);
        return;
      }

      if (!mounted) return;
      final accepted = await _askEnableBiometrics();
      if (accepted) {
        final enrolled = await bio.enroll(user);
        if (!enrolled && mounted) _showEnrollmentFailure();
      }
    } catch (e) {
      debugPrint('No se pudo ofrecer la biometría: $e');
      if (mounted) _showEnrollmentFailure();
    }
  }

  void _showEnrollmentFailure() {
    AppDialog.message(
      context,
      'No se vinculó esta cuenta. Completa la verificación de huella o '
      'Face ID cuando aparezca para poder usarla la próxima vez.',
    );
  }

  Future<bool> _askEnableBiometrics() async {
    final accepted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        icon: const Icon(Icons.fingerprint, size: 48, color: Color(0xFF27272A)),
        title: const Text(
          '¿Activar ingreso con biometría?',
          textAlign: TextAlign.center,
        ),
        content: const Text(
          'La próxima vez podrás entrar con tu huella o Face ID, sin escribir tu contraseña.',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Ahora no'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF27272A),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Activar'),
          ),
        ],
      ),
    );
    return accepted ?? false;
  }

  void _goToForgotPassword() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) => sl<ForgotPasswordBloc>(),
          child: const ForgotPasswordPage(),
        ),
      ),
    );
  }

  void _goToRegister() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => sl<RegisterBloc>()),
            // Bloc propio para el registro con Google.
            BlocProvider(create: (_) => sl<AuthBloc>()),
          ],
          child: const RegisterPage(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Paleta de colores suaves y neutros
    const backgroundColor = Colors.white;
    const cardColor = Colors.white;
    const primaryTextColor = Color(0xFF1F2937);
    const secondaryTextColor = Color(0xFF566575);
    const borderColor = Color(0xFF9AA6B2);
    const softFillColor = Color(0xFFF9FAFB);
    const buttonPrimaryColor = Color(0xFF27272A);

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: BlocConsumer<AuthBloc, AuthState>(
          listener: (context, state) {
            if (state is AuthFailure) {
              AppDialog.error(
                context,
                state.message,
                title: 'No se pudo iniciar sesión',
              );
            } else if (state is AuthSuccess) {
              _onAuthSuccess(state);
            }
          },
          builder: (context, state) {
            final loading = state is AuthLoading;
            final googleLoading = state is AuthGoogleLoading;

            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: Column(
                  children: [
                    // --- Brand Header Card ---
                    Column(
                      children: [
                        SizedBox(
                          width: 280,
                          height: 130,
                          child: ClipRect(
                            child: Image.asset(
                              'assets/images/portada.png',
                              fit: BoxFit.cover,
                              semanticLabel: 'Logo Donaty EPN',
                              errorBuilder: (_, _, _) => const Center(
                                child: Text(
                                  'Donaty EPN',
                                  style: TextStyle(
                                    color: primaryTextColor,
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Gestión y Trazabilidad Politécnica QR',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: secondaryTextColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // --- Login Container ---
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
                              // Header del formulario
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Ingreso Institucional',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: primaryTextColor,
                                        ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: softFillColor,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: borderColor),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.verified_user_outlined,
                                          size: 14,
                                          color: secondaryTextColor,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          'Red EPN',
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
                              const SizedBox(height: 20),

                              // --- Dropdown desplegable para el Tipo de Usuario ---
                              DropdownButtonFormField<UserType>(
                                value: _selectedUserType,
                                decoration: InputDecoration(
                                  labelText: 'Tipo de Usuario',
                                  labelStyle: const TextStyle(
                                    color: secondaryTextColor,
                                    fontSize: 13,
                                  ),
                                  prefixIcon: const Icon(
                                    Icons.person_outline,
                                    size: 20,
                                    color: secondaryTextColor,
                                  ),
                                  fillColor: softFillColor,
                                  filled: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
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
                                icon: const Icon(
                                  Icons.keyboard_arrow_down,
                                  color: secondaryTextColor,
                                ),
                                borderRadius: BorderRadius.circular(12),
                                dropdownColor: const Color(0xFFF2F4F7),
                                items: const [
                                  DropdownMenuItem(
                                    value: UserType.donor,
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.volunteer_activism_outlined,
                                          size: 18,
                                          color: primaryTextColor,
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          'Donante EPN',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: primaryTextColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: UserType.collector,
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.inventory_2_outlined,
                                          size: 18,
                                          color: primaryTextColor,
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          'Recolector',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: primaryTextColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: UserType.admin,
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.admin_panel_settings_outlined,
                                          size: 18,
                                          color: primaryTextColor,
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          'Administrador',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: primaryTextColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                onChanged: loading
                                    ? null
                                    : (val) {
                                        if (val != null) {
                                          setState(
                                            () => _selectedUserType = val,
                                          );
                                        }
                                      },
                              ),
                              const SizedBox(height: 16),

                              // --- Campo Correo ---
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                enabled: !loading,
                                decoration: InputDecoration(
                                  labelText: 'Correo',
                                  labelStyle: const TextStyle(
                                    color: secondaryTextColor,
                                    fontSize: 13,
                                  ),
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
                                  if (!v.contains('@'))
                                    return 'Correo no válido';
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              // --- Campo Contraseña con cabecera ---
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Contraseña',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                      color: primaryTextColor,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: loading
                                        ? null
                                        : _goToForgotPassword,
                                    style: TextButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: const Text(
                                      '¿Olvidaste tu contraseña?',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: secondaryTextColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _obscure,
                                enabled: !loading,
                                decoration: InputDecoration(
                                  prefixIcon: const Icon(
                                    Icons.lock_outline,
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
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscure
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      size: 20,
                                      color: secondaryTextColor,
                                    ),
                                    onPressed: () =>
                                        setState(() => _obscure = !_obscure),
                                  ),
                                ),
                                validator: (v) {
                                  if (v == null || v.isEmpty) {
                                    return 'Ingresa tu contraseña';
                                  }
                                  return null;
                                },
                                onFieldSubmitted: (_) => _submit(),
                              ),
                              const SizedBox(height: 20),

                              // --- Botón Iniciar Sesión ---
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
                                            Text(
                                              'Iniciar Sesión',
                                              style: TextStyle(fontSize: 15),
                                            ),
                                            SizedBox(width: 8),
                                            Icon(Icons.arrow_forward, size: 18),
                                          ],
                                        ),
                                ),
                              ),
                              const SizedBox(height: 10),

                              // --- Botón Crear Cuenta ---
                              SizedBox(
                                height: 48,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(color: borderColor),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: loading ? null : _goToRegister,
                                  icon: const Icon(
                                    Icons.person_add_outlined,
                                    size: 18,
                                    color: primaryTextColor,
                                  ),
                                  label: const Text(
                                    'Crear Cuenta Politécnica',
                                    style: TextStyle(
                                      color: primaryTextColor,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 20),

                              // --- Divisor ---
                              const Row(
                                children: [
                                  Expanded(child: Divider(color: borderColor)),
                                  Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    child: Text(
                                      'O CONTINUAR CON',
                                      style: TextStyle(
                                        fontSize: 10,
                                        letterSpacing: 1.1,
                                        color: secondaryTextColor,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Expanded(child: Divider(color: borderColor)),
                                ],
                              ),
                              const SizedBox(height: 16),

                              // --- Botón Google SSO ---
                              SizedBox(
                                height: 48,
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(color: borderColor),
                                    backgroundColor: softFillColor,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: loading ? null : _loginWithGoogle,
                                  child: googleLoading
                                      ? const SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            GoogleLogo(size: 18),
                                            SizedBox(width: 10),
                                            Text(
                                              'Google Workspace @epn.edu.ec',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 13,
                                                color: primaryTextColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // --- Tarjeta de Autenticación Biométrica ---
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: softFillColor,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: borderColor),
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF2F4F7),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            border: Border.all(
                                              color: borderColor,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.fingerprint,
                                            color: primaryTextColor,
                                            size: 22,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        const Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Ingreso Rápido con Biometría',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                  color: primaryTextColor,
                                                ),
                                              ),
                                              SizedBox(height: 2),
                                              Text(
                                                'Huella digital o Face ID en tu dispositivo',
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
                                    const SizedBox(height: 10),
                                    SizedBox(
                                      width: double.infinity,
                                      height: 40,
                                      child: OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          backgroundColor: const Color(
                                            0xFFF2F4F7,
                                          ),
                                          side: const BorderSide(
                                            color: borderColor,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                        ),
                                        onPressed: loading
                                            ? null
                                            : _loginWithBiometrics,
                                        icon: const Icon(
                                          Icons.fingerprint,
                                          size: 18,
                                          color: primaryTextColor,
                                        ),
                                        label: const Text(
                                          'Usar Huella / Face ID',
                                          style: TextStyle(
                                            color: primaryTextColor,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // --- Footer ---
                    Column(
                      children: [
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.school_outlined,
                              size: 14,
                              color: secondaryTextColor,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Escuela Politécnica Nacional • Quito, Ecuador',
                              style: TextStyle(
                                fontSize: 11,
                                color: secondaryTextColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            InkWell(
                              onTap: () {},
                              child: const Row(
                                children: [
                                  Icon(
                                    Icons.help_outline,
                                    size: 13,
                                    color: secondaryTextColor,
                                  ),
                                  SizedBox(width: 3),
                                  Text(
                                    'Soporte TI EPN',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: secondaryTextColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 8),
                              child: CircleAvatar(
                                radius: 2,
                                backgroundColor: borderColor,
                              ),
                            ),
                            InkWell(
                              onTap: () {},
                              child: const Row(
                                children: [
                                  Icon(
                                    Icons.shield_outlined,
                                    size: 13,
                                    color: secondaryTextColor,
                                  ),
                                  SizedBox(width: 3),
                                  Text(
                                    'Protección de Datos',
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
                      ],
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
