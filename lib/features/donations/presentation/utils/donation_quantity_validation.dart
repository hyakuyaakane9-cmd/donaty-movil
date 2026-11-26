String? validateDonationQuantity(String? value, {int? maximum}) {
  final raw = value?.trim() ?? '';
  if (!RegExp(r'^\d+$').hasMatch(raw)) {
    return 'Ingresa una cantidad entera mayor que cero';
  }

  final quantity = int.tryParse(raw);
  if (quantity == null || quantity <= 0) {
    return 'Ingresa una cantidad entera mayor que cero';
  }

  if (maximum != null && quantity > maximum) {
    return 'Has alcanzado el máximo de $maximum productos permitidos por '
        'donación. Para registrar los productos restantes, crea una nueva '
        'donación.';
  }

  return null;
}
