import 'package:flutter/material.dart';

class DonatyAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String subtitle;
  final Widget? leading;
  final List<Widget>? actions;
  final bool automaticallyImplyLeading;
  final bool centerTitle;

  const DonatyAppBar({
    super.key,
    required this.title,
    required this.subtitle,
    this.leading,
    this.actions,
    this.automaticallyImplyLeading = true,
    this.centerTitle = false,
  });

  @override
  Size get preferredSize => const Size.fromHeight(76);

  @override
  Widget build(BuildContext context) {
    final normalizedLeading = _leadingForRoute(context);
    return AppBar(
      toolbarHeight: preferredSize.height,
      backgroundColor: const Color(0xFF2B3440),
      foregroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: centerTitle,
      automaticallyImplyLeading: false,
      leading: normalizedLeading,
      actions: actions,
      titleSpacing: normalizedLeading == null ? 16 : 0,
      title: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: centerTitle
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.78),
              fontSize: 12,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  Widget? _leadingForRoute(BuildContext context) {
    final routeLeading = leading;
    if (routeLeading is IconButton && routeLeading.icon is Icon) {
      final icon = routeLeading.icon as Icon;
      if (icon.icon == Icons.arrow_back ||
          icon.icon == Icons.arrow_back_ios ||
          icon.icon == Icons.arrow_back_ios_new) {
        return DonatyBackButton(
          onPressed: routeLeading.onPressed,
          tooltip: routeLeading.tooltip ?? 'Volver',
        );
      }
    }

    if (routeLeading == null &&
        automaticallyImplyLeading &&
        (ModalRoute.of(context)?.canPop ?? false)) {
      return const DonatyBackButton();
    }
    return routeLeading;
  }
}

class DonatyBackButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String tooltip;

  const DonatyBackButton({super.key, this.onPressed, this.tooltip = 'Volver'});

  @override
  Widget build(BuildContext context) {
    final color =
        IconTheme.of(context).color ?? Theme.of(context).iconTheme.color;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
      icon: Icon(Icons.arrow_back, size: 24, color: color),
      style: IconButton.styleFrom(
        foregroundColor: color,
        padding: EdgeInsets.zero,
        shape: const RoundedRectangleBorder(),
      ),
    );
  }
}
