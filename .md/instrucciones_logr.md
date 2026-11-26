# AJUSTE (sesión móvil Flutter): "Clasificar productos recibidos" + Devolución

**No hagas preguntas.** Busca el modal por su título ("Clasificar productos recibidos") y el botón "Devolución". Cambios mínimos.

## Prueba obligatoria al final
`flutter analyze` sin errores, `git diff --stat`, y confirmar con `grep` que el widget editado es el que se usa en la ruta. Indicar: hot restart / `flutter run` de nuevo.

## 1. Modal "Clasificar productos recibidos"
Problema: aunque en una donación anterior de la campaña ya se ingresó "Peluches", el modal vuelve a pedir escribirlo.

Comportamiento correcto:
1. Al abrir, **cargar y esperar** (`await`) las clasificaciones ya creadas de la **campaña y el punto** del recolector (`GET /campanas/{campanaId}/clasificaciones?puntoId=`), y reconstruir la UI con el resultado (que no se pinte antes de que lleguen).
2. **Si existen clasificaciones**: mostrar un selector (dropdown o chips) con cada producto existente y su total acumulado (ej. "Peluches · 5"). El campo de texto **no** aparece por defecto.
3. Debajo, un botón **"+ Agregar otro producto"**; solo al presionarlo aparece el campo de texto para un nombre nuevo.
4. **Si no existe ninguna**: mostrar directamente el campo de texto.
5. Si la donación ya estaba clasificada, dejar preseleccionada su clasificación.
6. La cantidad es **solo lectura** (la del donante).
7. Guardar: existente → enviar `clasificacionId`; nuevo → enviar `nombre`. Luego recargar donaciones y clasificaciones.
8. Si el selector sigue saliendo vacío: imprimir la respuesta del endpoint y revisar que se consulte la campaña/punto correctos y que el backend ya devuelva las clasificaciones.

## 2. Botón "Devolución" → evidencias fotográficas
Flujo: el recolector presiona **Devolución** → se abre la pantalla/modal de **evidencias fotográficas** (tomar o subir, **mínimo 1, máximo 2 fotos**) → solo al confirmar con las fotos se ejecuta la acción y se guardan las fotos ligadas a la donación (`id`).
- Sin fotos, no se puede confirmar.
- Si "Devolución" es el mismo botón que "Marcar como recolectada", unificar para que haya un solo flujo con fotos.

## Reglas
- Identificar donaciones y clasificaciones siempre por `id`, nunca por descripción.
- Archivos completos que compilen.