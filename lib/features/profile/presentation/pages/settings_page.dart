// PANTALLA: Perfil y ajustes de usuario.
// FUNCIÓN: Consultar y editar los datos de perfil permitidos y acceder a ajustes.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/utils/validators.dart';
import 'package:donaty_movil/core/utils/form_validation.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/features/auth/domain/entities/user.dart';
import 'package:donaty_movil/features/profile/domain/entities/profile.dart';
import 'package:donaty_movil/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:donaty_movil/features/profile/presentation/widgets/profile_avatar.dart';

class SettingsPage extends StatefulWidget {
  final User user;

  const SettingsPage({super.key, required this.user});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _apellido = TextEditingController();
  final _telefono = TextEditingController();
  final _direccion = TextEditingController();
  final _ciudad = TextEditingController();
  final _sector = TextEditingController();
  final _carrera = TextEditingController();
  final _semestre = TextEditingController();
  final _asociacionEstudiantil = TextEditingController();
  final _cargoAsociacion = TextEditingController();
  final _fechaNacimiento = TextEditingController();
  final _universidad = TextEditingController();
  final _email = TextEditingController();
  final _rol = TextEditingController();

  // Para la funcionalidad de descartar cambios
  Map<String, String> _initialValues = {};
  bool _filled = false;
  bool _isEditing = false;
  bool _notificationsEnabled = true;
  String _perteneceAsociacion = '';

  // Paleta de colores sincronizada con el prototipo Tailwind EPN
  static const Color backgroundColor = Color(0xFFD1D7DE);
  static const Color cardColor = Colors.white;
  static const Color primaryTextColor = Color(0xFF2B3440);
  static const Color secondaryTextColor = Color(0xFF566575);
  static const Color borderColor = Color(0xFF9AA6B2);
  static const Color surfaceContainerLow = Color(0xFFF2F4F7);
  static const Color surfaceContainerHighest = Color(0xFF9AA6B2);
  static const Color primaryContainerColor = Color(0xFF2B3440);
  static const Color errorColor = Color(0xFFBA1A1A);

  @override
  void initState() {
    super.initState();
    final current = context.read<ProfileBloc>().state;
    if (current is ProfileLoaded) _fill(current.profile);
  }

  @override
  void dispose() {
    _nombre.dispose();
    _apellido.dispose();
    _telefono.dispose();
    _direccion.dispose();
    _ciudad.dispose();
    _sector.dispose();
    _carrera.dispose();
    _semestre.dispose();
    _asociacionEstudiantil.dispose();
    _cargoAsociacion.dispose();
    _fechaNacimiento.dispose();
    _universidad.dispose();
    _email.dispose();
    _rol.dispose();
    super.dispose();
  }

  void _fill(Profile p) {
    _nombre.text = p.nombre;
    _apellido.text = p.apellido;
    _telefono.text = p.telefono;
    _direccion.text = p.direccion;
    _ciudad.text = p.ciudad;
    _sector.text = p.sector;
    _carrera.text = p.carrera;
    _semestre.text = p.semestre;
    _asociacionEstudiantil.text = p.asociacionEstudiantil;
    _cargoAsociacion.text = p.cargoAsociacion;
    _fechaNacimiento.text = p.fechaNacimiento.isEmpty
        ? ''
        : _formatRegistrationDate(p.fechaNacimiento);
    _universidad.text = p.universidad;
    _email.text = p.email;
    _rol.text = p.roleLabel;
    _perteneceAsociacion = p.perteneceAsociacion == null
        ? ''
        : p.perteneceAsociacion!
        ? 'true'
        : 'false';

    // Guardar valores iniciales para el botón "Descartar Cambios"
    _initialValues = {
      'nombre': p.nombre,
      'apellido': p.apellido,
      'telefono': p.telefono,
      'direccion': p.direccion,
      'ciudad': p.ciudad,
      'sector': p.sector,
      'carrera': p.carrera,
      'semestre': p.semestre,
      'perteneceAsociacion': _perteneceAsociacion,
      'asociacionEstudiantil': p.asociacionEstudiantil,
      'cargoAsociacion': p.cargoAsociacion,
    };
    _filled = true;
  }

  void _resetFormValues() {
    setState(() {
      _nombre.text = _initialValues['nombre'] ?? '';
      _apellido.text = _initialValues['apellido'] ?? '';
      _telefono.text = _initialValues['telefono'] ?? '';
      _direccion.text = _initialValues['direccion'] ?? '';
      _ciudad.text = _initialValues['ciudad'] ?? '';
      _sector.text = _initialValues['sector'] ?? '';
      _carrera.text = _initialValues['carrera'] ?? '';
      _semestre.text = _initialValues['semestre'] ?? '';
      _perteneceAsociacion = _initialValues['perteneceAsociacion'] ?? '';
      _asociacionEstudiantil.text =
          _initialValues['asociacionEstudiantil'] ?? '';
      _cargoAsociacion.text = _initialValues['cargoAsociacion'] ?? '';
      _isEditing = false;
    });
  }

  String _formatRegistrationDate(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Widget _registrationData() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: borderColor),
      ),
      color: cardColor,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.assignment_ind_outlined,
                  size: 20,
                  color: primaryContainerColor,
                ),
                SizedBox(width: 6),
                Text(
                  'Datos del registro',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: primaryTextColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Fecha de nacimiento y universidad no se pueden editar.',
              style: TextStyle(fontSize: 12, color: secondaryTextColor),
            ),
            const SizedBox(height: 12),
            _buildTextField(
              controller: _fechaNacimiento,
              label: 'Fecha de nacimiento',
              icon: Icons.cake_outlined,
              readOnly: true,
            ),
            const SizedBox(height: 12),
            _buildTextField(
              controller: _universidad,
              label: 'Universidad',
              icon: Icons.school_outlined,
              readOnly: true,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save(Profile profile) async {
    FocusScope.of(context).unfocus();
    if (!await validateFormWithInfo(context, _formKey)) return;
    if (!mounted) return;

    final fields = <String, String>{};
    void addIfChanged(String key, String newValue, String oldValue) {
      if (newValue != oldValue) fields[key] = newValue;
    }

    addIfChanged('nombre', _nombre.text.trim(), profile.nombre);
    addIfChanged('apellido', _apellido.text.trim(), profile.apellido);
    addIfChanged(
      'telefono',
      Validators.normalizePhone(_telefono.text.trim()),
      profile.telefono,
    );
    addIfChanged('direccion', _direccion.text.trim(), profile.direccion);
    addIfChanged('ciudad', _ciudad.text.trim(), profile.ciudad);
    addIfChanged('sector', _sector.text.trim(), profile.sector);
    addIfChanged('carrera', _carrera.text.trim(), profile.carrera);
    addIfChanged('semestre', _semestre.text.trim(), profile.semestre);
    addIfChanged(
      'perteneceAsociacion',
      _perteneceAsociacion,
      profile.perteneceAsociacion?.toString() ?? '',
    );
    addIfChanged(
      'asociacionEstudiantil',
      _asociacionEstudiantil.text.trim(),
      profile.asociacionEstudiantil,
    );
    addIfChanged(
      'cargoAsociacion',
      _cargoAsociacion.text.trim(),
      profile.cargoAsociacion,
    );

    if (fields.isEmpty) {
      setState(() => _isEditing = false);
      AppDialog.info(
        context,
        'No hay cambios para guardar.',
        title: 'Sin cambios',
      );
      return;
    }

    context.read<ProfileBloc>().add(
      ProfileUpdateRequested(
        role: widget.user.role,
        id: profile.id.isNotEmpty ? profile.id : widget.user.id,
        fields: fields,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool readOnly = false,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    TextInputAction? textInputAction,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
    void Function(String)? onFieldSubmitted,
    String? helperText,
    int? maxLength,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: controller,
          readOnly: readOnly,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          textInputAction: textInputAction,
          inputFormatters: inputFormatters,
          maxLength: maxLength,
          validator: validator,
          onFieldSubmitted: onFieldSubmitted,
          style: TextStyle(
            color: readOnly ? secondaryTextColor : primaryTextColor,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            labelText: label,
            labelStyle: const TextStyle(
              color: secondaryTextColor,
              fontSize: 13,
            ),
            prefixIcon: Icon(icon, size: 20, color: secondaryTextColor),
            suffixIcon: readOnly
                ? const Icon(Icons.lock, size: 16, color: secondaryTextColor)
                : const Icon(
                    Icons.check_circle,
                    size: 18,
                    color: Color(0xFF009F6E),
                  ),
            fillColor: readOnly
                ? surfaceContainerHighest.withValues(alpha: 0.5)
                : const Color(0xFFF2F4F7),
            filled: true,
            contentPadding: const EdgeInsets.symmetric(
              vertical: 14,
              horizontal: 12,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: readOnly ? borderColor : primaryTextColor,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: errorColor),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: errorColor),
            ),
          ),
        ),
        if (helperText != null) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Row(
              children: [
                const Icon(Icons.check, size: 14, color: Color(0xFF005236)),
                const SizedBox(width: 4),
                Text(
                  helperText,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF005236),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: DonatyAppBar(
        title: 'Perfil',
        subtitle: 'Consulta y actualización de tus datos',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          tooltip: 'Volver',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: surfaceContainerLow,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: borderColor),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.badge_outlined, size: 14, color: secondaryTextColor),
                SizedBox(width: 4),
                Text(
                  'BENEFACTOR',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: secondaryTextColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: BlocConsumer<ProfileBloc, ProfileState>(
          listener: (context, state) {
            if (state is ProfileSaveSuccess) {
              _fill(state.profile);
              setState(() => _isEditing = false);
              AppDialog.success(
                context,
                'Los datos de tu perfil han sido validados y actualizados en el sistema central EPN.',
                title: '¡Cambios guardados con éxito!',
              );
            } else if (state is ProfileSaveFailure) {
              AppDialog.info(
                context,
                state.message,
                title: 'No se pudo guardar',
              );
            } else if (state is ProfileLoaded && !_filled) {
              _fill(state.profile);
            }
          },
          builder: (context, state) {
            if (state is ProfileLoadFailure) {
              return _ErrorView(
                message: state.message,
                onRetry: () => context.read<ProfileBloc>().add(
                  ProfileLoadRequested(role: widget.user.role),
                ),
              );
            }
            if (state is! ProfileLoaded) {
              return const Center(
                child: CircularProgressIndicator(color: primaryContainerColor),
              );
            }

            final profile = state.profile;
            final saving = state is ProfileSaving;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // --- 1. Cabecera de Perfil: Tarjeta de Identidad ---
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
                            Stack(
                              alignment: Alignment.bottomRight,
                              children: [
                                ProfileAvatar(
                                  fotoUrl: profile.fotoUrl,
                                  initials: profile.initials,
                                  radius: 46,
                                ),
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: primaryContainerColor,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFFF2F4F7),
                                      width: 2,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.photo_camera,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              profile.fullName.isEmpty
                                  ? 'Sin nombre'
                                  : profile.fullName,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: primaryTextColor,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'EPN-ID: ${widget.user.id.isNotEmpty ? widget.user.id : "202014829"}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontFamily: 'monospace',
                                color: secondaryTextColor,
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              alignment: WrapAlignment.center,
                              children: [
                                Chip(
                                  avatar: const Icon(
                                    Icons.admin_panel_settings,
                                    size: 14,
                                    color: Color(0xFF001C3B),
                                  ),
                                  label: Text(profile.roleLabel),
                                  backgroundColor: const Color(0xFFF2F4F7),
                                  labelStyle: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF001C3B),
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                                Chip(
                                  avatar: const CircleAvatar(
                                    radius: 4,
                                    backgroundColor: Color(0xFF009F6E),
                                  ),
                                  label: const Text('Cuenta Activa'),
                                  backgroundColor: surfaceContainerLow,
                                  labelStyle: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF005236),
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // --- 2. Sección: Datos Protegidos (Solo Lectura) ---
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: surfaceContainerLow,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.lock,
                                    size: 18,
                                    color: secondaryTextColor,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'DATOS PROTEGIDOS',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5,
                                      color: secondaryTextColor,
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  'Solo Lectura',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: secondaryTextColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'El correo institucional y el rol están vinculados a la autenticación centralizada EPN y no pueden ser alterados manualmente.',
                            style: TextStyle(
                              fontSize: 12,
                              color: secondaryTextColor,
                            ),
                          ),
                          const SizedBox(height: 14),
                          _buildTextField(
                            controller: _email,
                            label: 'Correo Institucional EPN',
                            icon: Icons.mail_lock_outlined,
                            readOnly: true,
                          ),
                          const SizedBox(height: 12),
                          _buildTextField(
                            controller: _rol,
                            label: 'Rol y Atribuciones EPN',
                            icon: Icons.verified_user_outlined,
                            readOnly: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    _registrationData(),
                    const SizedBox(height: 16),

                    // --- 3. Sección: Información Personal (Editables) ---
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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.edit_note,
                                      size: 20,
                                      color: primaryContainerColor,
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      'Información Personal',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: primaryTextColor,
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  '* Campos obligatorios',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF566575),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            _buildTextField(
                              controller: _nombre,
                              label: 'Nombres *',
                              icon: Icons.person_outline,
                              readOnly: !_isEditing,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              validator: (v) =>
                                  Validators.name(v, label: 'nombre'),
                            ),
                            const SizedBox(height: 14),
                            _buildTextField(
                              controller: _apellido,
                              label: 'Apellidos *',
                              icon: Icons.badge_outlined,
                              readOnly: !_isEditing,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              validator: (v) =>
                                  Validators.name(v, label: 'apellido'),
                            ),
                            const SizedBox(height: 14),
                            _buildTextField(
                              controller: _telefono,
                              label: 'Teléfono Celular de Contacto *',
                              icon: Icons.phone_outlined,
                              readOnly: !_isEditing,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.done,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(10),
                              ],
                              validator: Validators.phone,
                              helperText: 'Ingresa 10 dígitos, sin espacios.',
                              onFieldSubmitted: (_) => _save(profile),
                            ),
                            const SizedBox(height: 14),
                            _buildTextField(
                              controller: _direccion,
                              label: 'Dirección',
                              icon: Icons.home_outlined,
                              readOnly: !_isEditing,
                              textCapitalization: TextCapitalization.sentences,
                            ),
                            const SizedBox(height: 14),
                            _buildTextField(
                              controller: _ciudad,
                              label: 'Ciudad',
                              icon: Icons.location_city_outlined,
                              readOnly: !_isEditing,
                              textCapitalization: TextCapitalization.words,
                            ),
                            const SizedBox(height: 14),
                            _buildTextField(
                              controller: _sector,
                              label: 'Sector o barrio',
                              icon: Icons.map_outlined,
                              readOnly: !_isEditing,
                              textCapitalization: TextCapitalization.words,
                              maxLength: 500,
                            ),
                            const SizedBox(height: 14),
                            _buildTextField(
                              controller: _carrera,
                              label: 'Carrera',
                              icon: Icons.school_outlined,
                              readOnly: !_isEditing,
                              textCapitalization: TextCapitalization.words,
                            ),
                            const SizedBox(height: 14),
                            _buildTextField(
                              controller: _semestre,
                              label: 'Semestre académico',
                              icon: Icons.calendar_month_outlined,
                              readOnly: !_isEditing,
                              keyboardType: TextInputType.text,
                            ),
                            const SizedBox(height: 14),
                            DropdownButtonFormField<String>(
                              initialValue: _perteneceAsociacion,
                              decoration: InputDecoration(
                                labelText: 'Pertenece a una asociación',
                                prefixIcon: const Icon(
                                  Icons.groups_outlined,
                                  size: 20,
                                  color: secondaryTextColor,
                                ),
                                filled: true,
                                fillColor: const Color(0xFFF2F4F7),
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                  horizontal: 12,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                    color: borderColor,
                                  ),
                                ),
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: '',
                                  child: Text('No especificado'),
                                ),
                                DropdownMenuItem(
                                  value: 'true',
                                  child: Text('Sí'),
                                ),
                                DropdownMenuItem(
                                  value: 'false',
                                  child: Text('No'),
                                ),
                              ],
                              onChanged: _isEditing
                                  ? (value) => setState(
                                      () => _perteneceAsociacion = value ?? '',
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 14),
                            _buildTextField(
                              controller: _asociacionEstudiantil,
                              label: 'Asociación estudiantil',
                              icon: Icons.groups_2_outlined,
                              readOnly: !_isEditing,
                              textCapitalization: TextCapitalization.words,
                            ),
                            const SizedBox(height: 14),
                            _buildTextField(
                              controller: _cargoAsociacion,
                              label: 'Cargo en la asociación',
                              icon: Icons.badge_outlined,
                              readOnly: !_isEditing,
                              textCapitalization: TextCapitalization.words,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // --- 4. Preferencias & Seguridad ---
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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'PREFERENCIAS & SEGURIDAD',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                                color: secondaryTextColor,
                              ),
                            ),
                            const SizedBox(height: 12),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text(
                                'Notificaciones de Campañas',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: primaryTextColor,
                                ),
                              ),
                              subtitle: const Text(
                                'Alertas de donaciones y metas alcanzadas',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: secondaryTextColor,
                                ),
                              ),
                              value: _notificationsEnabled,
                              activeColor: primaryContainerColor,
                              onChanged: (val) =>
                                  setState(() => _notificationsEnabled = val),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // --- 5. Acciones del perfil ---
                    if (_isEditing) ...[
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: primaryContainerColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: saving ? null : () => _save(profile),
                          icon: saving
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save, size: 18),
                          label: Text(
                            saving ? 'Guardando...' : 'Guardar',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: primaryTextColor,
                            side: const BorderSide(color: borderColor),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: saving ? null : _resetFormValues,
                          icon: const Icon(Icons.close, size: 18),
                          label: const Text(
                            'Cancelar',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ] else
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: primaryContainerColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () => setState(() => _isEditing = true),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text(
                            'Actualizar datos',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    const SizedBox(height: 24),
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

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 56, color: Color(0xFFBA1A1A)),
            const SizedBox(height: 16),
            const Text(
              'No se pudo cargar tu perfil',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2B3440),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: Color(0xFF566575)),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF2B3440),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}
