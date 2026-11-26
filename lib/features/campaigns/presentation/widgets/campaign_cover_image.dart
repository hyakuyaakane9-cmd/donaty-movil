import 'package:flutter/material.dart';
import 'package:donaty_movil/core/widgets/remote_image.dart';

String resolveCampaignImageUrl(String imageUrl) {
  return resolveImageUrl(imageUrl);
}

class CampaignCoverImage extends StatelessWidget {
  final String imageUrl;
  final BoxFit fit;
  final String semanticLabel;

  const CampaignCoverImage({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.semanticLabel = 'Imagen de portada de la campaña',
  });

  @override
  Widget build(BuildContext context) {
    final value = imageUrl.trim();
    if (value.isEmpty) {
      return const ColoredBox(
        color: Color(0xFFE9F1F6),
        child: Center(child: Text('Imagen de portada no disponible')),
      );
    }

    return RemoteImage(
      url: value,
      fit: fit,
      semanticLabel: semanticLabel,
      placeholder: const ColoredBox(
        color: Color(0xFFE9F1F6),
        child: Center(child: Text('Imagen de portada no disponible')),
      ),
    );
  }
}
