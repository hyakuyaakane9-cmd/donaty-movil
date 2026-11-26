# TAREA: aplicar todas las correcciones (modo autónomo)

Proyecto Flutter (`donaty_movil`) + backend. **No hagas preguntas.** Explora el repo tú mismo (busca por nombre de clase/enum), asume lo razonable, implementa todo y al final di en máx. 5 líneas qué archivos cambiaste. Cambios mínimos, no refactorices lo demás, no rompas lo existente. Usa los nombres reales de estados/enums del proyecto.

Orden: **A → B → C → D**. Al terminar cada bloque compila (`flutter analyze`) y corrige errores antes de seguir.

---

## A. Tipos de pregunta del formulario de categoría
Archivo: `donation_category_admin_section.dart` (`_CategoryFormPage`) y el widget que **renderiza las preguntas al donante** (buscar el `switch` por tipo de campo).

Causa: `dropdown` está rotulado "Opción múltiple" y `multiSelect` "Casillas de selección"; `yesNo` cae al `default` (texto).

1. Renombrar etiquetas en `_questionTypes()` y `_typeItems()`:
   - `dropdown` → "Lista desplegable"
   - `multiSelect` → "Selección múltiple (casillas)"
2. En el `onChanged` del selector de tipo: al cambiar, resetear `options = []` y quitar `unit`, `min`, `max`.
3. En el render al donante, un caso por tipo, **sin `default` de texto**:
   - `yesNo` → 2 `RadioListTile` (Sí / No), sin texto ni "Otro".
   - `multiSelect` → `CheckboxListTile` por opción, valor `List<String>`.
   - `dropdown` → `DropdownButtonFormField`.
4. Verificar que el parser string→enum reconozca exactos `yesNo`, `multiSelect`, `dropdown`.

---

## B. Recolector: fotos y clasificación
Estados: `recolectada → clasificada → en entrega → entregada`.

1. **Marcar como recolectada**: exigir **1 a 2 fotos** (cámara/galería) antes de confirmar; guardarlas ligadas a la donación (front + backend).
2. **Marcar como clasificada** abre un modal con tabla de 2 columnas:
   - **Producto**: texto editable (clasificación, ej. "Peluches").
   - **Cantidad**: solo lectura (la del donante).
   - Al confirmar → estado `en entrega`.
   - Guardar por donación: `clasificacion`, nombre del donante (ej. "peluche de oso") y `cantidad`.
3. **Autocompletado por punto**: sugerir clasificaciones ya usadas por recolectores del **mismo punto de recolección**; al elegir una existente, su total **acumula** la cantidad. Recolectores de otro punto: no se comparten ni acumulan.

---

## C. Entrega (solo recolector principal)
1. En la tarjeta de campaña, junto a **Detalles**, mostrar botón **Entregar donaciones** solo si: usuario = recolector principal **y** campaña finalizada **y** todas las donaciones en `en entrega`.
2. Abre formulario de registro de entrega: datos de quien recibe (reutilizar campos existentes: nombre, ID, institución, fecha) + descripción.
3. La descripción lleva un **PDF** con una tabla por clasificación:
   - filas: producto donado (ej. "Peluche de oso") y cantidad,
   - al final **Total de la clasificación**.
4. Al guardar, donaciones → `entregada`.
5. Validar rol, estado de campaña y estados en **backend**.

---

## D. Vista del admin
- Con la entrega ya registrada, **quitar el botón Editar** y poner **Ver / Descargar PDF**.
- El PDF incluye **todos los datos del registro** (campaña, quién entregó, quién recibe, fecha, descripción) **más las tablas** por clasificación con totales.
- Reutilizar el mismo generador de PDF de C. Registro de solo lectura.

---

## Reglas finales
- La cantidad nunca se edita por el recolector.
- Entregar archivos completos y coherentes (imports, modelos, bloc, rutas, DTOs) para que compile.
- Si falta una dependencia (`image_picker`, `pdf`, `printing`), agrégala a `pubspec.yaml`.