// PANTALLA: Detalle administrativo de usuario.
// FUNCIÓN: Consultar datos y aplicar las acciones administrativas disponibles.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/core/utils/validators.dart';
import 'package:donaty_movil/features/users/domain/entities/managed_user.dart';
import 'package:donaty_movil/features/users/presentation/bloc/users_bloc.dart';

class UserDetailPage extends StatefulWidget {
  final String userId;

  const UserDetailPage({super.key, required this.userId});

  @override
  State<UserDetailPage> createState() => _UserDetailPageState();
}

class _UserDetailPageState extends State<UserDetailPage> {
  ManagedUser? _last;

  Future<void> _editUser(ManagedUser user) async {
    final formKey = GlobalKey<FormState>();
    final nombre = TextEditingController(text: user.nombre);
    final apellido = TextEditingController(text: user.apellido);
    final email = TextEditingController(text: user.email);
    final telefono = TextEditingController(text: user.telefono);
    final direccion = TextEditingController(text: user.direccion);
    var selectedRole = user.role;
    final values = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Editar datos del usuario'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _editField(nombre, 'Nombres', required: true),
                _editField(apellido, 'Apellidos', required: true),
                _editField(
                  email,
                  'Correo electrónico',
                  required: true,
                  keyboardType: TextInputType.emailAddress,
                ),
                _editField(
                  telefono,
                  'Teléfono',
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                ),
                _editField(direccion, 'Dirección', maxLines: 3),
                DropdownButtonFormField<String>(
                  initialValue: selectedRole,
                  decoration: const InputDecoration(labelText: 'Rol'),
                  items: const [
                    DropdownMenuItem(value: 'donante', child: Text('Donante')),
                    DropdownMenuItem(
                      value: 'recolector',
                      child: Text('Recolector'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) selectedRole = value;
                  },
                ),
                const SizedBox(height: 8),
                const Text(
                  'El cambio conserva el identificador y las referencias históricas. '
                  'Las sesiones del rol anterior se cerrarán. Si cambias a '
                  'recolector, quedará pendiente de aprobación.',
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() != true) return;
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (values == true && mounted) {
      context.read<UsersBloc>().add(
        UserProfileUpdateRequested(
          user: user,
          nombre: nombre.text,
          apellido: apellido.text,
          email: email.text,
          telefono: telefono.text,
          direccion: direccion.text,
          role: selectedRole,
        ),
      );
    }
    nombre.dispose();
    apellido.dispose();
    email.dispose();
    telefono.dispose();
    direccion.dispose();
  }

  Widget _editField(
    TextEditingController controller,
    String label, {
    bool required = false,
    TextInputType? keyboardType,
    int maxLines = 1,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        inputFormatters: inputFormatters,
        decoration: InputDecoration(labelText: label),
        validator: (value) {
          final text = value?.trim() ?? '';
          if (required && text.isEmpty) return 'Este campo es obligatorio';
          if (label == 'Correo electrónico' &&
              text.isNotEmpty &&
              !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text)) {
            return 'Ingresa un correo válido';
          }
          if (label == 'Teléfono') return Validators.optionalPhone(text);
          return null;
        },
      ),
    );
  }

  ManagedUser? _find(UsersState state) {
    if (state is! UsersLoaded) return null;
    for (final user in state.users) {
      if (user.id == widget.userId) return user;
    }
    return null;
  }

  void _showToast(String message) {
    AppDialog.message(context, message);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD1D7DE), // Color de fondo general suave
      appBar: DonatyAppBar(
        title: 'Expediente de Usuario',
        subtitle: 'Perfil, acreditación y estado de cuenta',
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF2B3440)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert, color: Color(0xFF2B3440)),
            onPressed: () {
              _showToast('Opciones de expediente EPN');
            },
          ),
        ],
      ),
      body: SafeArea(
        child: BlocConsumer<UsersBloc, UsersState>(
          listener: (context, state) {
            if (ModalRoute.of(context)?.isCurrent != true) return;
            if (state is UsersActionSuccess) {
              AppDialog.success(
                context,
                state.message,
                title: 'Cambios guardados',
              );
            } else if (state is UsersActionFailure) {
              AppDialog.info(
                context,
                state.message,
                title: 'No se pudo completar la acción',
              );
            }
          },
          builder: (context, state) {
            final found = _find(state);
            if (found != null) _last = found;
            final user = found ?? _last;

            if (user == null) {
              return const Center(
                child: Text(
                  'Usuario no encontrado',
                  style: TextStyle(color: Color(0xFF566575)),
                ),
              );
            }

            final isActive = user.activo;
            final isPending = user.isPendingCollector;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Main Profile Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F4F7),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                      border: Border.all(color: const Color(0xFF9AA6B2)),
                    ),
                    child: Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Stack(
                              children: [
                                Container(
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF2B3440),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    user.fullName.isNotEmpty
                                        ? user.fullName
                                              .trim()
                                              .split(' ')
                                              .take(2)
                                              .map((e) => e[0])
                                              .join('')
                                              .toUpperCase()
                                        : 'US',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      color: isActive
                                          ? const Color(0xFF4EDEA3)
                                          : const Color(0xFF566575),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: const Color(0xFFF2F4F7),
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          user.fullName.isEmpty
                                              ? 'Usuario sin nombre'
                                              : user.fullName,
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF2B3440),
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const Icon(
                                        Icons.verified,
                                        size: 16,
                                        color: Color(0xFF009F6E),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    user.email,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF566575),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.smartphone,
                                        size: 14,
                                        color: Color(0xFF566575),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        user.telefono.isNotEmpty
                                            ? user.telefono
                                            : 'Sin teléfono',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: Color(0xFF2B3440),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF2F4F7),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFF2F4F7)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.badge,
                                    size: 18,
                                    color: Color(0xFF2B3440),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Rol: ${user.role}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF2B3440),
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: isPending
                                      ? const Color(0xFFF2F4F7)
                                      : isActive
                                      ? const Color(0xFFE6F6F0)
                                      : const Color(0xFFE2E8F0),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  isPending
                                      ? 'Pendiente'
                                      : isActive
                                      ? 'Activo'
                                      : 'Inactivo',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: isPending
                                        ? const Color(0xFF566575)
                                        : isActive
                                        ? const Color(0xFF005236)
                                        : const Color(0xFF566575),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Academic & Institutional Dossier Section
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F4F7),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                      border: Border.all(color: const Color(0xFF9AA6B2)),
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
                                  Icons.account_balance,
                                  size: 20,
                                  color: Color(0xFF2B3440),
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Dirección registrada',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF2B3440),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF2F4F7),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.school,
                                size: 18,
                                color: Color(0xFF566575),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  user.direccion.isNotEmpty
                                      ? user.direccion
                                      : 'Dirección no registrada',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF2B3440),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Activity & Provenance Dossier Section
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F4F7),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                      border: Border.all(color: const Color(0xFF9AA6B2)),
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
                                  Icons.receipt_long,
                                  size: 20,
                                  color: Color(0xFF2B3440),
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Actividad en Donaty',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF2B3440),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              'Cuenta',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF566575),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF2F4F7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.qr_code_2,
                                    size: 18,
                                    color: Color(0xFF2B3440),
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Verificación de correo',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFF2B3440),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                user.confirmEmail
                                    ? 'Correo verificado'
                                    : 'Correo pendiente',
                                style: const TextStyle(
                                  fontSize: 13,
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

                  // Administrator Action Deck (Evaluating & Resolving)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F4F7),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                      border: Border.all(color: const Color(0xFF9AA6B2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.manage_accounts,
                                  size: 22,
                                  color: Color(0xFF2B3440),
                                ),
                                SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Evaluación y Resoluciones',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF2B3440),
                                      ),
                                    ),
                                    Text(
                                      'Gestión de rol, permanencia y activación',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF566575),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => _editUser(user),
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Editar datos del usuario'),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Si es postulante de recolector, mostrar botones de aprobación
                        if (isPending) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF2F4F7),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFF2F4F7),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.how_to_reg,
                                          size: 18,
                                          color: Color(0xFF566575),
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          'Autorización de Recolector',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF2B3440),
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      'Pendiente',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF566575),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: SizedBox(
                                        height: 44,
                                        child: FilledButton.icon(
                                          style: FilledButton.styleFrom(
                                            backgroundColor: const Color(
                                              0xFF2B3440,
                                            ),
                                            foregroundColor: Colors.white,
                                            elevation: 0,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                          ),
                                          onPressed: () {
                                            context.read<UsersBloc>().add(
                                              CollectorDecisionRequested(
                                                user: user,
                                                approve: true,
                                              ),
                                            );
                                          },
                                          icon: const Icon(
                                            Icons.verified,
                                            size: 18,
                                          ),
                                          label: const Text('Aprobar'),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: SizedBox(
                                        height: 44,
                                        child: OutlinedButton.icon(
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: const Color(
                                              0xFFBA1A1A,
                                            ),
                                            backgroundColor: const Color(
                                              0xFFF2F4F7,
                                            ),
                                            side: const BorderSide(
                                              color: Color(0xFFBA1A1A),
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                          ),
                                          onPressed: () {
                                            context.read<UsersBloc>().add(
                                              CollectorDecisionRequested(
                                                user: user,
                                                approve: false,
                                              ),
                                            );
                                          },
                                          icon: const Icon(
                                            Icons.close,
                                            size: 18,
                                          ),
                                          label: const Text('Rechazar'),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Estado de Acceso EPN / Switch
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF2F4F7),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFF2F4F7)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(
                                        Icons.toggle_on,
                                        size: 18,
                                        color: Color(0xFF2B3440),
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        'Estado de la cuenta',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF2B3440),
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
                                      color: isActive
                                          ? const Color(0xFF4EDEA3)
                                          : const Color(0xFFBA1A1A),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      isActive ? 'Activo' : 'Bloqueado',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: isActive
                                            ? const Color(0xFF002113)
                                            : Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Controla si el usuario puede acceder a Donaty.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF566575),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF2F4F7),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(0xFF9AA6B2),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          isActive
                                              ? 'Cuenta Habilitada'
                                              : 'Cuenta Deshabilitada',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF2B3440),
                                          ),
                                        ),
                                        const Text(
                                          'Acceso a la aplicación',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Color(0xFF566575),
                                          ),
                                        ),
                                      ],
                                    ),
                                    Switch.adaptive(
                                      value: isActive,
                                      activeColor: Colors.white,
                                      activeTrackColor: const Color(0xFF2B3440),
                                      onChanged: (val) {
                                        context.read<UsersBloc>().add(
                                          UserActiveChangeRequested(
                                            user: user,
                                            active: val,
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
