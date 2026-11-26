# TAREA: arreglar clasificación persistente, entrega y PDF (modo autónomo)

Flutter (`donaty_movil`) + backend. **No hagas preguntas.** Explora el repo, implementa front y backend, corre `flutter analyze` y resume en máx. 5 líneas. Cambios mínimos. Si cambias backend o BD, indica reinicio y migración.

---

## 1. La clasificación NO persiste (bug)
Síntoma: la donación 1 se clasifica como "Peluches"; al clasificar la donación 2 el modal vuelve a decir "agregar producto" desde cero.

Causa probable: la clasificación vive solo en el estado del modal/pantalla y no se guarda ni se consulta.

Solución:
1. Persistir clasificaciones en backend: `Clasificacion { id, campanaId, puntoId, nombre }` y en cada donación `clasificacionId`.
2. Al abrir el modal "Marcar como clasificada", **cargar las clasificaciones existentes de esa campaña y ese punto** (mismo punto de recolección; otros puntos no).
3. El campo Producto: lista/autocompletado con las existentes (ej. "Peluches") + opción de crear nueva. Si elige una existente **no se crea otra**, se reutiliza el mismo `clasificacionId`.
4. Mostrar en la tabla del modal la clasificación elegida con su **total acumulado** (suma de cantidades de sus donaciones). Al clasificar otra, el total **se incrementa**.
5. Cantidad siempre solo lectura (la del donante). Solo el nombre es editable.
6. Tras guardar, recargar la lista para que la próxima apertura ya traiga las clasificaciones.
7. Todo por `id`, nunca por descripción (pueden repetirse).

## 2. Botón "Entregado" de los recolectores
- Cuando todas las donaciones de la campaña están en `en entrega`, **se deshabilita/oculta el botón Entregado en todos los recolectores** (ya no tiene sentido a nivel donación).
- La entrega pasa a hacerse a nivel campaña (punto 3).

## 3. Botón "Entregar donaciones" (solo recolector principal)
En la **tarjeta de campaña**, junto a **Detalles**, mostrar **Entregar donaciones** solo si:
- usuario = recolector principal,
- campaña **finalizada**,
- **todas** las donaciones en `en entrega` (contar por id).

Al presionarlo:
1. Abre formulario con datos de quien recibe (nombre, ID, institución, fecha; reutilizar campos existentes).
2. En **descripción** va la tabla de clasificación **en formato PDF**: una tabla por clasificación (ej. "Peluches"), una fila por donación (producto donado + cantidad, aunque se repitan) y **total de la clasificación** al final.
3. Guardar registro + PDF; donaciones → `entregada`.
4. Validar rol, finalización y estados en **backend**.

## 4. Vista del admin
- Si ya existe la entrega registrada, en la tarjeta de campaña del admin **reemplazar el botón "Actualizar" por "Ver PDF"**, que abre/descarga **ese mismo PDF** (más los datos del registro: quién entregó, quién recibe, fecha).
- Registro de solo lectura. Un solo generador de PDF compartido (puntos 3 y 4).
- Dependencias si faltan: `pdf`, `printing` (o `open_filex`/`url_launcher` para abrir).

---

## Reglas
- Archivos completos que compilen (modelos, DTOs, bloc, rutas, migraciones).
- Refrescar el estado tras cada acción para que la UI refleje el cambio.
- Mostrar el error real si una acción falla; no tragarlo.
- Si algo se necesita del backend me envias el promp para este 

# TAREA: corregir duplicados, clasificación/entrega y ubicación (modo autónomo)

Flutter (`donaty_movil`) + backend. **No hagas preguntas.** Explora el repo, implementa, corre `flutter analyze` y resume en máx. 5 líneas. Cambios mínimos. Después de cada bloque, verifica que compile.

---

## 1. Donaciones con la misma descripción deben funcionar
Una donación **sí puede** repetir descripción (y nombre) con otra. Hoy algo usa la descripción como identificador.

Buscar y corregir en front y backend todo uso de `description`/`descripcion`/nombre como clave:
- `Map` o `groupBy` indexado por descripción.
- `ValueKey(description)`, `firstWhere((d) => d.description == ...)`, `indexWhere`, `toSet()`, `distinct`.
- `unique`/índice único en BD o validación "ya existe" sobre descripción.
- Comparaciones `==` entre donaciones que no usen `id`.

Regla: **identificar siempre por `id`**. Dos donaciones iguales = dos filas separadas, cada una con su cantidad, estado, fotos y clasificación.

## 2. Clasificación y entrega (siguen fallando)
Revisar el flujo `recolectada → clasificada → en entrega → entregada` y corregir lo que falle:
- Al clasificar, guardar por **donación (id)**: `clasificacion`, `cantidad` (no editable). Nunca fusionar donaciones por descripción.
- Total por clasificación = **suma de cantidades** de las donaciones con esa clasificación y **mismo punto de recolección**.
- Autocompletado de clasificación: solo del mismo punto.
- Botón **Entregar donaciones** (junto a Detalles): solo recolector principal + campaña finalizada + **todas** en `en entrega`. Contar por id, no por descripción.
- PDF: una tabla por clasificación, una fila por donación (aunque repitan nombre), total al final.
- Validar rol y estados en backend; si una transición falla, mostrar el error real (no tragarlo).
- Revisar que el bloc/estado se **refresque** tras cada cambio (recargar lista al volver del modal y tras entregar).

## 3. Geolocalización cada 5 minutos
Causas típicas: `Timer.periodic` se detiene en segundo plano / pantalla bloqueada; `distanceFilter` evita updates si no se mueve; faltan permisos o servicio en primer plano; ahorro de batería de Android.

Implementar:
1. Envío **cada 5 min exactos** (intervalo, no solo por movimiento): enviar posición y `timestamp` aunque no haya cambiado.
2. Servicio en **primer plano** para que siga con app minimizada: `geolocator` con `AndroidSettings(foregroundNotificationConfig: ...)` o `flutter_background_service`. (`workmanager` no sirve: mínimo 15 min.)
3. Android `AndroidManifest.xml`: `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `ACCESS_BACKGROUND_LOCATION`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_LOCATION`, `POST_NOTIFICATIONS`; declarar el service con `foregroundServiceType="location"`.
4. Pedir permiso "siempre" y avisar al usuario que desactive la optimización de batería para la app.
5. Iniciar el servicio al comenzar la sesión/campaña activa y detenerlo al cerrar sesión o terminar.
6. Backend: guardar cada ubicación con su fecha; el mapa/seguimiento debe **leer la última** y refrescarse (polling o stream cada ≤5 min).
7. Manejar errores sin matar el timer (try/catch, reintentar en el siguiente ciclo).

---

## Reglas
- Entregar archivos completos que compilen (imports, modelos, bloc, DTOs, migraciones si hacen falta).
- Si falta una dependencia, agrégala a `pubspec.yaml`.
- Si el backend cambió, indicar que hay que **reiniciarlo/desplegarlo** y, si hay migración de BD, el comando.