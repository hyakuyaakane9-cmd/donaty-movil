# Fix: tipos de pregunta (Flutter, `_CategoryFormPage`)

## Causa
1. **Nombres cruzados**: `dropdown` se muestra como "Opción múltiple" y `multiSelect` como "Casillas de selección". Quien elige "selección múltiple" termina con lista desplegable.
2. **Sí o no** (`yesNo`) no tiene widget propio en el render que ve el donante: cae al `default` (texto / "otro").
3. Al cambiar de tipo quedan `unit`, `min`, `max` y `options` del tipo anterior.

## Mapa correcto
| type | Etiqueta | Widget al donante |
|---|---|---|
| `dropdown` | Lista desplegable | `DropdownButtonFormField` |
| `multiSelect` | Selección múltiple (casillas) | `CheckboxListTile` por opción |
| `yesNo` | Sí o no | 2 `RadioListTile` (Sí / No), sin texto ni "Otro" |

## Cambios en este archivo

### 1. Etiquetas (en `_questionTypes()` y en `_typeItems()`)
```dart
('dropdown', 'Lista desplegable', Icons.arrow_drop_down_circle_outlined),
('multiSelect', 'Selección múltiple (casillas)', Icons.check_box_outlined),
```
```dart
DropdownMenuItem(value: 'dropdown', child: Text('Lista desplegable')),
DropdownMenuItem(value: 'multiSelect', child: Text('Selección múltiple (casillas)')),
```

### 2. Limpiar al cambiar de tipo (`onChanged` del `DropdownButtonFormField`)
```dart
setState(() {
  field['type'] = value;
  field['options'] = <Map<String, dynamic>>[];
  field.remove('unit');
  field.remove('min');
  field.remove('max');
});
```

### 3. "Permitir Otro" solo para `dropdown` y `multiSelect`
Ya queda así porque `_optionsEditor` solo se muestra con `hasOptions`; no tocar `yesNo`.

## Archivo que falta (donde está el bug visible)
Pasar el widget que **renderiza las preguntas al donante** (el que hace `switch` por `field.type`). Ahí aplicar:
```dart
switch (field.type) {
  case DonationFieldType.yesNo:       // 2 RadioListTile Sí/No
  case DonationFieldType.multiSelect: // CheckboxListTile por opción, guarda List<String>
  case DonationFieldType.dropdown:    // DropdownButtonFormField
  ...
}
```
- Cubrir **todos** los tipos del enum; sin `default` de texto.
- Verificar que el parser de `type` (string → enum) reconozca `yesNo` y `multiSelect` exactos.

## Entrega
Archivos completos listos para pegar, explicación máx. 3 líneas.