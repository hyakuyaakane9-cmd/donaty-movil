import 'package:flutter/material.dart';
import 'package:donaty_movil/core/utils/validators.dart';

const passwordMediumStrengthColor = Color(0xFFFFC107);

class PasswordStrengthIndicator extends StatelessWidget {
  final String password;

  const PasswordStrengthIndicator({super.key, required this.password});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rules = PasswordRules.evaluate(password);
    final score = rules.score;

    final Color color;
    final String label;
    if (score <= 2) {
      color = scheme.error;
      label = 'Débil';
    } else if (score <= 4) {
      color = passwordMediumStrengthColor;
      label = 'Media';
    } else {
      color = Colors.green;
      label = 'Fuerte';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (password.isNotEmpty) ...[
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: score / 5,
                    minHeight: 6,
                    color: color,
                    backgroundColor: scheme.surfaceContainerHighest,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(color: color, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        _RuleRow(ok: rules.minLength, text: 'Mínimo 8 caracteres'),
        _RuleRow(ok: rules.hasUpper, text: 'Una letra mayúscula'),
        _RuleRow(ok: rules.hasLower, text: 'Una letra minúscula'),
        _RuleRow(ok: rules.hasDigit, text: 'Un número'),
        _RuleRow(
          ok: rules.hasSpecial,
          text: 'Un símbolo (por ejemplo: ! @ # \$ %)',
        ),
      ],
    );
  }
}

class _RuleRow extends StatelessWidget {
  final bool ok;
  final String text;

  const _RuleRow({required this.ok, required this.text});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(
            ok ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 18,
            color: ok ? Colors.green : scheme.outline,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
