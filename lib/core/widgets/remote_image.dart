import 'package:flutter/material.dart';
import 'package:donaty_movil/core/constants/api_constants.dart';

String resolveImageUrl(String? url) {
  final value = url?.trim() ?? '';
  if (value.isEmpty) return '';

  final uri = Uri.tryParse(value);
  if (uri == null) return '';
  if (uri.hasScheme) {
    return (uri.scheme == 'http' || uri.scheme == 'https') &&
            uri.host.isNotEmpty
        ? uri.toString()
        : '';
  }

  try {
    return Uri.parse(ApiConstants.baseUrl).resolveUri(uri).toString();
  } on FormatException {
    return '';
  }
}

class RemoteImage extends StatefulWidget {
  final String? url;
  final BoxFit fit;
  final FilterQuality filterQuality;
  final String semanticLabel;
  final Map<String, String>? headers;
  final Widget? placeholder;

  const RemoteImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.filterQuality = FilterQuality.medium,
    this.semanticLabel = '',
    this.headers,
    this.placeholder,
  });

  @override
  State<RemoteImage> createState() => _RemoteImageState();
}

class _RemoteImageState extends State<RemoteImage> {
  int _retry = 0;

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = resolveImageUrl(widget.url);
    if (resolvedUrl.isEmpty) {
      if (widget.url?.trim().isNotEmpty == true) {
        debugPrint('IMG ERROR url=${widget.url} error=URL de imagen no válida');
      }
      return widget.placeholder ??
          const Center(child: Icon(Icons.broken_image_outlined));
    }

    return Image.network(
      resolvedUrl,
      key: ValueKey('$resolvedUrl-$_retry'),
      headers: widget.headers,
      fit: widget.fit,
      filterQuality: widget.filterQuality,
      semanticLabel: widget.semanticLabel.isEmpty ? null : widget.semanticLabel,
      loadingBuilder: (_, child, progress) => progress == null
          ? child
          : const Center(child: CircularProgressIndicator()),
      errorBuilder: (_, error, _) {
        debugPrint('IMG ERROR url=$resolvedUrl error=$error');
        return Center(
          child: TextButton.icon(
            onPressed: () => setState(() => _retry++),
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
          ),
        );
      },
    );
  }
}
