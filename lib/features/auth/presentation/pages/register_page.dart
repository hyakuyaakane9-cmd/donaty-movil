// PANTALLA: Registro de usuario.
// FUNCIÓN: Capturar y validar los datos necesarios para crear una cuenta.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/utils/validators.dart';
import 'package:donaty_movil/core/utils/form_validation.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/core/widgets/location_map_picker.dart';
import 'package:donaty_movil/core/widgets/password_strength_indicator.dart';
import 'package:donaty_movil/features/auth/presentation/bloc/register_bloc.dart';

enum RegisterRole { donante, recolector }

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  static const _showTestSimulationNotice = bool.fromEnvironment(
    'DONATY_TEST_ENV',
  );

  final _formKey = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _apellido = TextEditingController();
  final _direccion = TextEditingController();
  final _ciudad = TextEditingController();
  final _sector = TextEditingController();
  final _carrera = TextEditingController();
  final _otraAsociacion = TextEditingController();
  final _cargoAsociacion = TextEditingController();
  final _telefono = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  RegisterRole _selectedRole = RegisterRole.donante;
  DateTime? _fechaNacimiento;
  String? _semestre;
  String? _perteneceAsociacion;
  String? _asociacion;
  bool _aceptaTerminos = false;
  bool _aceptaPrivacidad = false;
  bool _registrationCompleted = false;

  static const _universidad = 'Escuela Politécnica Nacional (EPN)';
  static const _carreras = <String, int>{
    'Ingeniería Civil': 10,
    'Ingeniería Ambiental': 10,
    'Ingeniería Eléctrica': 10,
    'Electrónica y Automatización': 9,
    'Telecomunicaciones': 10,
    'Computación': 10,
    'Software': 10,
    'Tecnologías de la Información': 10,
    'Ingeniería Mecánica': 10,
    'Mecatrónica': 10,
    'Ingeniería Química': 10,
    'Ingeniería de la Producción': 10,
    'Agroindustria': 9,
    'Geología': 10,
    'Petróleos': 10,
    'Matemática': 10,
    'Matemática Aplicada': 10,
    'Física': 10,
    'Materiales': 10,
    'Desarrollo de Software': 5,
    'Electromecánica': 5,
    'Redes y Telecomunicaciones': 5,
    'Agua y Saneamiento Ambiental': 5,
  };
  static const _asociacionesVerificadas = [
    'AEICEF - Asociación de Estudiantes de Ingeniería en Ciencias Económicas y Financieras',
    'ASOIMAT - Asociación de Estudiantes de Ingeniería Matemática',
    'ASOFIS - Asociación de Estudiantes de Física',
    'AEIAM - Asociación de Estudiantes de Ingeniería Ambiental',
    'Asociación de Estudiantes de Ingeniería de Sistemas',
    'AEFCA - Asociación de Estudiantes de la Facultad de Ciencias Administrativas',
    'Otra asociación',
    'No pertenece a ninguna',
  ];

  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void initState() {
    super.initState();
    // Reconstruye para actualizar los indicadores de fortaleza y coincidencia
    _password.addListener(() => setState(() {}));
    _confirm.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nombre.dispose();
    _apellido.dispose();
    _direccion.dispose();
    _ciudad.dispose();
    _sector.dispose();
    _carrera.dispose();
    _otraAsociacion.dispose();
    _cargoAsociacion.dispose();
    _telefono.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!await validateFormWithInfo(context, _formKey)) return;
    if (!mounted) return;

    if (_fechaNacimiento == null) {
      await AppDialog.error(
        context,
        'Selecciona tu fecha de nacimiento para continuar.',
        title: 'Fecha requerida',
      );
      return;
    }
    if (!_aceptaTerminos || !_aceptaPrivacidad) {
      AppDialog.error(
        context,
        'Debes aceptar los términos y condiciones y el aviso de privacidad para crear la cuenta.',
        title: 'Aceptación requerida',
      );
      return;
    }

    if (_password.text.isNotEmpty &&
        _confirm.text.isNotEmpty &&
        _password.text != _confirm.text) {
      AppDialog.error(
        context,
        'Las contraseñas no coinciden. Revisa que ambas sean iguales e inténtalo de nuevo.',
        title: 'Las contraseñas no coinciden',
      );
      return;
    }
    context.read<RegisterBloc>().add(
      RegisterSubmitted(
        nombre: _nombre.text.trim(),
        apellido: _apellido.text.trim(),
        direccion: _direccion.text.trim(),
        telefono: Validators.normalizePhone(_telefono.text.trim()),
        email: _email.text.trim().toLowerCase(),
        password: _password.text,
        rol: _selectedRole == RegisterRole.recolector
            ? 'recolector'
            : 'donante',
        ciudad: _ciudad.text.trim(),
        sector: _sector.text.trim(),
        fechaNacimiento: _fechaNacimiento == null
            ? null
            : '${_fechaNacimiento!.year.toString().padLeft(4, '0')}-'
                  '${_fechaNacimiento!.month.toString().padLeft(2, '0')}-'
                  '${_fechaNacimiento!.day.toString().padLeft(2, '0')}',
        universidad: _universidad,
        carrera: _carrera.text.trim().isEmpty ? null : _carrera.text.trim(),
        semestre: _semestre,
        perteneceAsociacion: _perteneceAsociacion == null
            ? null
            : _perteneceAsociacion == 'Sí',
        asociacionEstudiantil: _associationValue,
        cargoAsociacion: _cargoAsociacion.text.trim().isNotEmpty
            ? _cargoAsociacion.text.trim()
            : null,
        aceptaTerminos: _aceptaTerminos,
        aceptaPrivacidad: _aceptaPrivacidad,
      ),
    );
  }

  String? get _associationValue {
    if (_asociacion == 'Otra asociación') {
      final otherName = _otraAsociacion.text.trim();
      return otherName.isEmpty ? null : otherName;
    }
    return _asociacion;
  }

  Future<void> _selectBirthDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate:
          _fechaNacimiento ?? DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: 'Selecciona tu fecha de nacimiento',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );
    if (selected != null && mounted) {
      setState(() => _fechaNacimiento = selected);
    }
  }

  Future<void> _selectSectorOnMap() async {
    FocusScope.of(context).unfocus();
    final location = await showDialog<String>(
      context: context,
      builder: (_) => const LocationMapPicker(),
    );
    if (!mounted || location == null || location.trim().isEmpty) return;
    setState(() => _sector.text = location.trim());
  }

  Future<void> _onSuccess(BuildContext context) async {
    final email = _email.text.trim().toLowerCase();
    setState(() => _registrationCompleted = true);
    await AppDialog.success(
      context,
      'Tu cuenta fue creada. Te enviamos un correo a $email. Ábrelo desde este celular y toca "Confirmar mi correo" para activar tu cuenta.',
      title: '¡Cuenta creada!',
    );
  }

  void _resendConfirmation() {
    FocusScope.of(context).unfocus();
    context.read<RegisterBloc>().add(
      ResendConfirmationRequested(
        email: _email.text.trim().toLowerCase(),
        role: _selectedRole == RegisterRole.recolector
            ? 'recolector'
            : 'donante',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rules = PasswordRules.evaluate(_password.text);
    final isPassFilled = _password.text.isNotEmpty;
    final isConfirmFilled = _confirm.text.isNotEmpty;
    final passwordsMatch = isPassFilled && _password.text == _confirm.text;

    // Paleta de colores suaves e institucional
    final primaryDark = const Color(0xFF2B3440);
    final cardBgColor = const Color(0xFFF2F4F7);

    return Scaffold(
      backgroundColor: const Color(0xFFD1D7DE),
      appBar: DonatyAppBar(
        title: 'Crear Cuenta',
        subtitle: 'Registro de nuevo usuario Donaty-EC',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF2B3440)),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: BlocConsumer<RegisterBloc, RegisterState>(
          listener: (context, state) {
            if (state is RegisterFailure) {
              AppDialog.error(
                context,
                state.message,
                title: 'No se pudo crear la cuenta',
              );
            } else if (state is RegisterSuccess) {
              _onSuccess(context);
            } else if (state is RegisterConfirmationResent) {
              AppDialog.message(context, state.message);
            } else if (state is RegisterConfirmationResendFailure) {
              AppDialog.error(
                context,
                state.message,
                title: 'No se pudo reenviar el correo',
              );
            }
          },
          builder: (context, state) {
            final loading = state is RegisterLoading;
            final resending = state is RegisterConfirmationResending;

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Banner de encabezado institucional
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardBgColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 40,
                            height: 40,
                            child: ClipOval(
                              child: Image.asset(
                                'assets/images/portada.png',
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'REGISTRO DE USUARIOS',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF566575),
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                Text(
                                  'Únete a Donaty EPN',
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
                    ),
                    const SizedBox(height: 16),

                    if (_showTestSimulationNotice) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF3CD),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE0B84C)),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.science_outlined,
                              color: Color(0xFF805B00),
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Entorno de pruebas: las simulaciones son '
                                'solo demostrativas y no representan datos '
                                'reales.',
                                style: TextStyle(
                                  color: Color(0xFF664900),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    _buildSectionTitle('Datos personales y de contacto'),
                    const SizedBox(height: 12),

                    _buildInputLabel('Tipo de usuario', isRequired: true),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<RegisterRole>(
                      initialValue: _selectedRole,
                      decoration: _buildInputDecoration(
                        hintText: 'Selecciona tu rol',
                        prefixIcon: Icons.badge_outlined,
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: RegisterRole.donante,
                          child: Text('Donante'),
                        ),
                        DropdownMenuItem(
                          value: RegisterRole.recolector,
                          child: Text('Recolector'),
                        ),
                      ],
                      onChanged: loading
                          ? null
                          : (value) {
                              if (value != null) {
                                setState(() {
                                  _selectedRole = value;
                                  _perteneceAsociacion = null;
                                  _asociacion = null;
                                  _otraAsociacion.clear();
                                  _cargoAsociacion.clear();
                                });
                              }
                            },
                      validator: (value) =>
                          value == null ? 'Selecciona un rol' : null,
                    ),
                    const SizedBox(height: 16),

                    // Campo: Nombre
                    _buildInputLabel('Nombre', isRequired: true),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _nombre,
                      enabled: !loading,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: _buildInputDecoration(
                        hintText: 'Ingresa tu nombre',
                        prefixIcon: Icons.person_outline,
                      ),
                      validator: (v) => Validators.name(v, label: 'nombre'),
                    ),
                    const SizedBox(height: 14),

                    // Campo: Apellido
                    _buildInputLabel('Apellido', isRequired: true),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _apellido,
                      enabled: !loading,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: _buildInputDecoration(
                        hintText: 'Ingresa tu apellido',
                        prefixIcon: Icons.person_outline,
                      ),
                      validator: (v) => Validators.name(v, label: 'apellido'),
                    ),
                    const SizedBox(height: 14),

                    _buildInputLabel('Dirección', isRequired: true),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _direccion,
                      enabled: !loading,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.next,
                      decoration: _buildInputDecoration(
                        hintText: 'Ingresa tu dirección de residencia',
                        prefixIcon: Icons.home_outlined,
                      ),
                      validator: (value) =>
                          Validators.address(value, required: true),
                    ),
                    const SizedBox(height: 14),

                    _buildInputLabel('Ciudad', isRequired: true),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _ciudad,
                      enabled: !loading,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: _buildInputDecoration(
                        hintText: 'Ingresa tu ciudad',
                        prefixIcon: Icons.location_city_outlined,
                      ),
                      validator: (value) => _requiredText(value, 'ciudad'),
                    ),
                    const SizedBox(height: 14),

                    _buildInputLabel('Sector o barrio', isRequired: true),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _sector,
                      readOnly: true,
                      enabled: !loading,
                      maxLength: 500,
                      textCapitalization: TextCapitalization.words,
                      decoration: _buildInputDecoration(
                        hintText: 'Selecciona el sector o barrio en el mapa',
                        prefixIcon: Icons.map_outlined,
                        suffixIcon: const Icon(Icons.open_in_new_outlined),
                      ),
                      onTap: _selectSectorOnMap,
                      validator: (value) =>
                          _requiredText(value, 'sector o barrio'),
                    ),
                    const SizedBox(height: 14),

                    _buildInputLabel('Fecha de nacimiento', isRequired: true),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: loading ? null : _selectBirthDate,
                      child: InputDecorator(
                        decoration: _buildInputDecoration(
                          hintText: 'Selecciona tu fecha de nacimiento',
                          prefixIcon: Icons.calendar_month_outlined,
                        ),
                        child: Text(
                          _fechaNacimiento == null
                              ? 'Selecciona una fecha (obligatoria)'
                              : '${_fechaNacimiento!.day.toString().padLeft(2, '0')}/'
                                    '${_fechaNacimiento!.month.toString().padLeft(2, '0')}/'
                                    '${_fechaNacimiento!.year}',
                          style: TextStyle(
                            color: _fechaNacimiento == null
                                ? Colors.black45
                                : const Color(0xFF2B3440),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    _buildInputLabel('Teléfono', isRequired: true),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _telefono,
                      enabled: !loading,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      decoration: _buildInputDecoration(
                        hintText: 'Ej: 0991234567',
                        prefixIcon: Icons.phone_outlined,
                      ),
                      validator: Validators.phone,
                    ),
                    const SizedBox(height: 14),

                    _buildInputLabel('Correo electrónico', isRequired: true),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _email,
                      enabled: !loading,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                      decoration: _buildInputDecoration(
                        hintText: 'usuario@ejemplo.com',
                        prefixIcon: Icons.email_outlined,
                      ),
                      validator: Validators.email,
                    ),
                    const SizedBox(height: 16),

                    _buildSectionTitle('Datos universitarios'),
                    const SizedBox(height: 12),
                    _buildInputLabel('Universidad', isRequired: true),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: _universidad,
                      decoration: _buildInputDecoration(
                        hintText: _universidad,
                        prefixIcon: Icons.account_balance_outlined,
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: _universidad,
                          child: Text(_universidad),
                        ),
                      ],
                      onChanged: null,
                    ),
                    const SizedBox(height: 14),

                    _buildInputLabel('Carrera', isRequired: true),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: _carreras.containsKey(_carrera.text)
                          ? _carrera.text
                          : null,
                      decoration: _buildInputDecoration(
                        hintText: 'Selecciona tu carrera',
                        prefixIcon: Icons.school_outlined,
                      ),
                      items: [
                        for (final career in _carreras.keys)
                          DropdownMenuItem(
                            value: career,
                            child: Text(
                              career,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: loading
                          ? null
                          : (value) {
                              setState(() {
                                _carrera.text = value ?? '';
                                final maxSemester = _carreras[value];
                                if (maxSemester != null &&
                                    int.tryParse(_semestre ?? '') != null &&
                                    int.parse(_semestre!) > maxSemester) {
                                  _semestre = null;
                                }
                              });
                            },
                      validator: (value) => _requiredText(value, 'carrera'),
                    ),
                    const SizedBox(height: 14),

                    _buildInputLabel('Semestre académico', isRequired: true),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: _semestre,
                      decoration: _buildInputDecoration(
                        hintText: 'Selecciona un semestre',
                        prefixIcon: Icons.menu_book_outlined,
                      ),
                      items: [
                        for (
                          var semester = 1;
                          semester <= (_carreras[_carrera.text] ?? 10);
                          semester++
                        )
                          DropdownMenuItem(
                            value: '$semester',
                            child: Text('$semester.º semestre'),
                          ),
                        const DropdownMenuItem(
                          value: 'Otro',
                          child: Text('Otro'),
                        ),
                      ],
                      onChanged: loading
                          ? null
                          : (value) => setState(() => _semestre = value),
                      validator: (value) => (value == null || value.isEmpty)
                          ? 'Selecciona tu semestre académico'
                          : null,
                    ),

                    const SizedBox(height: 14),
                    _buildInputLabel(
                      '¿Pertenece a una asociación estudiantil?',
                      isRequired: true,
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: _perteneceAsociacion,
                      decoration: _buildInputDecoration(
                        hintText: 'Selecciona una opción',
                        prefixIcon: Icons.groups_outlined,
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Sí', child: Text('Sí')),
                        DropdownMenuItem(value: 'No', child: Text('No')),
                      ],
                      onChanged: loading
                          ? null
                          : (value) => setState(() {
                              _perteneceAsociacion = value;
                              if (value != 'Sí') {
                                _asociacion = null;
                                _otraAsociacion.clear();
                                _cargoAsociacion.clear();
                              }
                            }),
                      validator: (value) => value == null
                          ? 'Indica si perteneces a una asociación'
                          : null,
                    ),
                    if (_perteneceAsociacion == 'Sí') ...[
                      const SizedBox(height: 14),
                      _buildInputLabel(
                        'Asociación estudiantil a la que pertenece',
                        isRequired: true,
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: _asociacion,
                        isExpanded: true,
                        decoration: _buildInputDecoration(
                          hintText: 'Selecciona una asociación',
                          prefixIcon: Icons.groups_2_outlined,
                        ),
                        items: [
                          for (final association in _asociacionesVerificadas)
                            DropdownMenuItem(
                              value: association,
                              child: Text(
                                association,
                                overflow: TextOverflow.ellipsis,
                                maxLines: 2,
                              ),
                            ),
                        ],
                        onChanged: loading
                            ? null
                            : (value) => setState(() {
                                if (value == 'No pertenece a ninguna') {
                                  _perteneceAsociacion = 'No';
                                  _asociacion = null;
                                  _otraAsociacion.clear();
                                  _cargoAsociacion.clear();
                                } else {
                                  _asociacion = value;
                                }
                              }),
                        validator: (value) => value == null || value.isEmpty
                            ? 'Selecciona la asociación a la que perteneces'
                            : value == 'Otra asociación' &&
                                  _otraAsociacion.text.trim().isEmpty
                            ? 'Escribe el nombre de la asociación'
                            : null,
                      ),
                      if (_asociacion == 'Otra asociación') ...[
                        const SizedBox(height: 12),
                        _buildInputLabel('Nombre de la asociación'),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _otraAsociacion,
                          enabled: !loading,
                          textCapitalization: TextCapitalization.words,
                          decoration: _buildInputDecoration(
                            hintText: 'Escribe el nombre',
                            prefixIcon: Icons.edit_outlined,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      _buildInputLabel(
                        'Cargo dentro de la asociación',
                        isRequired: true,
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _cargoAsociacion,
                        enabled: !loading,
                        textCapitalization: TextCapitalization.words,
                        decoration: _buildInputDecoration(
                          hintText: 'Indica tu cargo',
                          prefixIcon: Icons.work_outline,
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Indica tu cargo dentro de la asociación'
                            : null,
                      ),
                    ],
                    const SizedBox(height: 16),
                    _buildSectionTitle('Datos de acceso'),
                    const SizedBox(height: 12),

                    // Campo: Contraseña
                    _buildInputLabel('Contraseña', isRequired: true),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _password,
                      enabled: !loading,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.next,
                      decoration: _buildInputDecoration(
                        hintText: 'Ingresa tu contraseña',
                        prefixIcon: Icons.key_outlined,
                        obscureText: _obscurePassword,
                        onToggleVisibility: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                      validator: (v) => Validators.newPassword(v),
                    ),
                    const SizedBox(height: 12),

                    // Indicador de Fortaleza Segmentado
                    _SegmentedStrengthIndicator(
                      rules: rules,
                      hasText: isPassFilled,
                    ),
                    const SizedBox(height: 14),

                    // Campo: Confirmar Contraseña
                    _buildInputLabel('Confirmar contraseña', isRequired: true),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _confirm,
                      enabled: !loading,
                      obscureText: _obscureConfirm,
                      textInputAction: TextInputAction.done,
                      decoration: _buildInputDecoration(
                        hintText: 'Repite tu contraseña',
                        prefixIcon: Icons.lock_outline,
                        obscureText: _obscureConfirm,
                        onToggleVisibility: () =>
                            setState(() => _obscureConfirm = !_obscureConfirm),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) {
                          return 'Confirma tu contraseña';
                        }
                        if (v != _password.text) {
                          return 'Las contraseñas no coinciden';
                        }
                        return null;
                      },
                      onFieldSubmitted: (_) => _submit(),
                    ),

                    CheckboxListTile(
                      value: _aceptaTerminos,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text(
                        'Acepto los términos y condiciones',
                        style: TextStyle(fontSize: 14),
                      ),
                      onChanged: loading
                          ? null
                          : (value) => setState(
                              () => _aceptaTerminos = value ?? false,
                            ),
                      subtitle: !_aceptaTerminos
                          ? const Text('Requerido para crear la cuenta')
                          : null,
                    ),
                    CheckboxListTile(
                      value: _aceptaPrivacidad,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text(
                        'Acepto el aviso de privacidad',
                        style: TextStyle(fontSize: 14),
                      ),
                      onChanged: loading
                          ? null
                          : (value) => setState(
                              () => _aceptaPrivacidad = value ?? false,
                            ),
                      subtitle: !_aceptaPrivacidad
                          ? const Text('Requerido para crear la cuenta')
                          : null,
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

                    // Botón Principal: Crear Cuenta
                    SizedBox(
                      height: 48,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: primaryDark,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: loading || _registrationCompleted
                            ? null
                            : _submit,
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
                                  Icon(Icons.person_add_outlined, size: 20),
                                  SizedBox(width: 8),
                                  Text(
                                    'Crear cuenta',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    if (_registrationCompleted) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF2F7),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          children: [
                            Text(
                              '¿No recibiste el mensaje en ${_email.text.trim()}?',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFF2B3440),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            OutlinedButton.icon(
                              onPressed: resending ? null : _resendConfirmation,
                              icon: resending
                                  ? const SizedBox.square(
                                      dimension: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.mark_email_unread_outlined,
                                    ),
                              label: Text(
                                resending
                                    ? 'Enviando...'
                                    : 'Reenviar correo de confirmación',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],

                    // Botón Secundario: Iniciar Sesión
                    TextButton(
                      onPressed: loading
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: const Text(
                        '¿Ya tienes cuenta? Inicia sesión',
                        style: TextStyle(
                          color: Color(0xFF2B3440),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Pie de Seguridad Institucional EPN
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
                            'Tus datos personales y credenciales están protegidos bajo la normativa de protección de datos y cifrado TLS 256-bit EPN.',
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

  Widget _buildSectionTitle(String title) => Align(
    alignment: Alignment.centerLeft,
    child: Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: Color(0xFF2B3440),
      ),
    ),
  );

  String? _requiredText(String? value, String label) {
    if ((value ?? '').trim().isEmpty) return 'Ingresa tu $label';
    if (value!.trim().length > 120) return 'Máximo 120 caracteres';
    return null;
  }

  InputDecoration _buildInputDecoration({
    required String hintText,
    required IconData prefixIcon,
    bool? obscureText,
    VoidCallback? onToggleVisibility,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: Colors.black38, fontSize: 14),
      filled: true,
      fillColor: const Color(0xFFF2F4F7),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      prefixIcon: Icon(prefixIcon, color: Colors.black45, size: 20),
      suffixIcon:
          suffixIcon ??
          (onToggleVisibility != null && obscureText != null
              ? IconButton(
                  icon: Icon(
                    obscureText
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: Colors.black54,
                    size: 20,
                  ),
                  onPressed: onToggleVisibility,
                )
              : null),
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
      labelColor = const Color(0xFF8A5A00);
      labelText = 'Media';
    } else {
      labelColor = const Color(0xFF009F6E);
      labelText = 'Segura ✓';
    }

    Color getBarColor(int index) {
      if (!hasText) return const Color(0xFF9AA6B2);
      if (score <= 2) {
        return index == 0 ? const Color(0xFFBA1A1A) : const Color(0xFF9AA6B2);
      } else if (score <= 4) {
        return index <= 1
            ? passwordMediumStrengthColor
            : const Color(0xFF9AA6B2);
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
