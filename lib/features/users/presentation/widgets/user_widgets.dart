import 'package:flutter/material.dart';
import 'package:donaty_movil/features/users/domain/entities/managed_user.dart';

class UserAvatar extends StatelessWidget {
  final String initials;
  final double radius;

  const UserAvatar({super.key, required this.initials, this.radius = 24});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        color: const Color(0xFF2B3440), // Primary Container / Dark Navy
        borderRadius: BorderRadius.circular(radius / 2),
      ),
      alignment: Alignment.center,
      child: Text(
        initials.isEmpty ? 'US' : initials,
        style: TextStyle(
          fontSize: radius * 0.65,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }
}

class RoleChip extends StatelessWidget {
  final String label;

  const RoleChip({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F4F7), // Surface Container suave
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF9AA6B2)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Color(0xFF2B3440),
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  final UserAccountStatus status;

  const StatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final String label;
    final Color color;
    final Color background;

    switch (status) {
      case UserAccountStatus.active:
        label = 'Activo';
        color = const Color(0xFF005236);
        background = const Color(0xFF6FFBBE).withOpacity(0.35);
        break;
      case UserAccountStatus.inactive:
        label = 'Inactivo';
        color = const Color(0xFF566575);
        background = const Color(0xFFF2F4F7);
        break;
      case UserAccountStatus.pending:
        label = 'Pendiente';
        color = const Color(0xFF566575);
        background = const Color(0xFF9AA6B2).withOpacity(0.2);
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}

class UserCard extends StatelessWidget {
  final ManagedUser user;
  final VoidCallback onTap;

  const UserCard({super.key, required this.user, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isPending = user.status == UserAccountStatus.pending;
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(12),
        border: Border(
          left: BorderSide(
            color: isPending ? const Color(0xFF9AA6B2) : Colors.transparent,
            width: 4,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UserAvatar(initials: user.initials, radius: 24),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.fullName.isEmpty
                                ? 'Sin nombre'
                                : user.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2B3440),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            user.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF566575),
                            ),
                          ),
                          const SizedBox(height: 8),
                          RoleChip(label: user.roleLabel),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right,
                      color: Color(0xFF566575),
                      size: 20,
                    ),
                  ],
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: const BoxDecoration(
                  color: Color(0x99F0F3FF),
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(12),
                  ),
                ),
                child: Row(
                  children: [
                    StatusChip(status: user.status),
                    const Spacer(),
                    const Text(
                      'Ver detalle',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2B3440),
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.chevron_right,
                      size: 16,
                      color: Color(0xFF2B3440),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
