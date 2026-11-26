import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:donaty_movil/core/constants/campaign_colors.dart';

class DonationDefaultTextField extends StatelessWidget {
  final String label;
  final IconData icon;
  final TextEditingController? controller;
  final String value;
  final String placeholder;
  final bool readOnly;
  final bool enabled;
  final bool required;
  final int maxLines;
  final int? maxLength;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? helperText;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;

  const DonationDefaultTextField({
    super.key,
    required this.label,
    required this.icon,
    this.controller,
    this.value = '',
    this.placeholder = '',
    this.readOnly = false,
    this.enabled = true,
    this.required = false,
    this.maxLines = 1,
    this.maxLength,
    this.keyboardType,
    this.inputFormatters,
    this.helperText,
    this.validator,
    this.onChanged,
  });

  InputDecoration _decoration({required bool enabled}) => InputDecoration(
    labelText: '$label${required ? ' *' : ''}',
    labelStyle: const TextStyle(color: CampaignColors.muted, fontSize: 14),
    prefixIcon: Icon(icon, size: 20, color: CampaignColors.primaryDark),
    suffixIcon: readOnly
        ? const Icon(Icons.lock_outline, size: 18, color: CampaignColors.muted)
        : null,
    helperText: helperText,
    filled: true,
    fillColor: CampaignColors.surfaceContainer,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: CampaignColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: CampaignColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(
        color: CampaignColors.primaryDark,
        width: 1.5,
      ),
    ),
    disabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: CampaignColors.border),
    ),
    enabled: enabled,
  );

  @override
  Widget build(BuildContext context) {
    final isReadOnly = readOnly || controller == null;
    if (!isReadOnly) {
      return TextFormField(
        controller: controller,
        enabled: enabled,
        maxLines: maxLines,
        maxLength: maxLength,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        textCapitalization: TextCapitalization.sentences,
        validator: validator,
        onChanged: onChanged,
        decoration: _decoration(enabled: enabled),
      );
    }

    final displayValue = controller?.text ?? value;
    return InputDecorator(
      decoration: _decoration(enabled: false),
      child: Text(
        displayValue.trim().isEmpty ? placeholder : displayValue,
        style: TextStyle(
          color: displayValue.trim().isEmpty
              ? CampaignColors.muted
              : CampaignColors.primary,
          fontSize: 14,
        ),
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class DonationDefaultPhotoField extends StatelessWidget {
  final String title;
  final Widget image;
  final Widget? actions;
  final String? helperText;
  final bool readOnly;
  final double imageHeight;

  const DonationDefaultPhotoField({
    super.key,
    required this.title,
    required this.image,
    this.actions,
    this.helperText,
    this.readOnly = false,
    this.imageHeight = 190,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F4F7),
        border: Border.all(color: const Color(0xFF9AA6B2)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.photo_camera_outlined,
                size: 19,
                color: CampaignColors.primaryDark,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              if (readOnly)
                const Icon(
                  Icons.lock_outline,
                  size: 18,
                  color: CampaignColors.muted,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            key: const ValueKey('donation-photo-preview'),
            height: imageHeight,
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFF9AA6B2), width: 1.2),
              borderRadius: BorderRadius.circular(9),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: image,
            ),
          ),
          if (actions != null) ...[const SizedBox(height: 8), actions!],
          if (helperText != null) ...[
            const SizedBox(height: 4),
            Text(
              helperText!,
              style: const TextStyle(fontSize: 11, color: Color(0xFF718096)),
            ),
          ],
        ],
      ),
    );
  }
}
