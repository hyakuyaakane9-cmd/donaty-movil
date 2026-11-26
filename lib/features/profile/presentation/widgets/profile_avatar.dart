import 'package:flutter/material.dart';

class ProfileAvatar extends StatelessWidget {
  final String fotoUrl;
  final String initials;
  final double radius;

  const ProfileAvatar({
    super.key,
    required this.fotoUrl,
    required this.initials,
    this.radius = 48,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasPhoto = fotoUrl.isNotEmpty;

    return CircleAvatar(
      radius: radius,
      backgroundColor: scheme.primaryContainer,
      // Si la imagen falla al cargar, se ven las iniciales.
      foregroundImage: hasPhoto ? NetworkImage(fotoUrl) : null,
      onForegroundImageError: hasPhoto ? (_, __) {} : null,
      child: Text(
        initials,
        style: TextStyle(
          fontSize: radius * 0.7,
          fontWeight: FontWeight.bold,
          color: scheme.onPrimaryContainer,
        ),
      ),
    );
  }
}
