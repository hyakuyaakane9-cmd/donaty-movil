import 'package:flutter/material.dart';

class LabeledDetailText extends StatelessWidget {
  final String label;
  final String value;

  const LabeledDetailText({
    super.key,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: '$label: ',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        TextSpan(text: value),
      ],
    ),
  );
}
