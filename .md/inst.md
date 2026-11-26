# PROMPT ESTRICTO PARA COPILOT — ADAPTAR FLUTTER AL BACKEND ACTUAL DE DONATY-EC

Trabaja exclusivamente en el proyecto Flutter móvil:

`/Users/dam/Downloads/donaty-movil/donaty_movil`

El backend ya realizó cambios en las rutas y consultas. Necesito que adaptes el móvil a **los contratos que se detallan aquí**, sin modificar el backend.

## 1. REGLAS OBLIGATORIAS

Antes de modificar código:

1. Revisa la estructura actual del proyecto Flutter.
2. Identifica las pantallas, BLoC, eventos, estados, repositorios, modelos y servicios relacionados con:
   - Gestión de recolectores.
   - Campañas.
   - Historial.
   - Detalle de donaciones.
   - Entrega general de una campaña.
3. Revisa cómo se realizan actualmente las peticiones Dio y cómo se envía el JWT.
4. Revisa las respuestas reales que el backend devuelve. No inventes estructuras JSON, nombres de campos ni datos.
5. Reutiliza los componentes visuales y la arquitectura existentes.

**No hagas refactorizaciones generales. No reemplaces BLoC por otra solución. No modifiques autenticación, permisos, GPS, geocercas ni funcionalidades que no estén relacionadas con esta solicitud.**

No elimines funcionalidades existentes para resolver un problema nuevo.

---

## 2. CONTRATOS ACTUALES DEL BACKEND

Adapta Flutter a las siguientes rutas:

### A. Buscar recolectores — Administración

`GET /api/admin/recolectores?q=&status=&page=&limit=`

- Es una consulta exclusiva de administración.
- Conserva la búsqueda de recolectores.
- Debe permitir identificar al recolector y consultar sus asignaciones por punto.
- El backend ahora incluye `asignacionesPuntos`, con información de campaña, punto y rol principal o secundario.
- No inventes propiedades para representar las asignaciones. Inspecciona la respuesta real y crea o adapta el modelo correspondiente.

### B. Campañas del recolector

`GET /api/campanas?q=&periodoAcademico=`

- El backend determina la identidad del recolector a partir del JWT.
- Solo devuelve campañas con puntos actualmente asignados al recolector autenticado.
- No envíes un `recolectorId` inventado o innecesario para esta consulta.
- Conserva la búsqueda por nombre de campaña.
- Conserva el filtro por período académico.
- Los filtros deben poder utilizarse por separado o juntos.
- No filtres únicamente por campañas activas desde Flutter si el backend ya determina cuáles corresponden al recolector.

### C. Historial general de campañas

`GET /api/campanas/historial?q=&periodoAcademico=&campanaId=&estado=&recolectorId=`

- Administración puede indicar el `recolectorId` que desea consultar.
- El recolector consulta con su identidad del JWT.
- `recolectorId` solo debe enviarse cuando corresponda a la consulta administrativa.
- Conserva la búsqueda, el filtro por período académico y el filtro por estado.
- Si existe un filtro de campaña, conserva también ese filtro.
- No elimines filtros que ya existan en la pantalla.

### D. Historial de donaciones de una campaña

`GET /api/campanas/:id/historial-recolector?q=&periodoAcademico=&estado=&recolectorId=`

- Para administración, el `recolectorId` es obligatorio.
- Para el recolector, la identidad se obtiene del JWT.
- El backend de administración considera el historial de asignaciones.
- El recolector consulta sus donaciones asignadas según las reglas actuales del backend.
- Conserva búsqueda, período académico y estado.
- No mezcles el historial general con el historial específico de una campaña.

### E. Detalle completo de donación

`GET /api/donacion/:id`

- Utiliza esta ruta para consultar el detalle completo de una donación.
- Revisa el controlador y la respuesta real antes de adaptar el modelo.
- Reutiliza el componente de detalle que ya exista en Flutter.
- No construyas una pantalla con información reducida si ya existe una pantalla que presenta el detalle completo.
- Respeta los permisos que aplica el backend.

### F. Entrega general de campaña

El backend agregó:

`POST /api/campanas/:campanaId/entrega`

También conserva:

`POST /api/campanas/:campaignId/entrega-general`

Para la nueva integración móvil, utiliza la ruta nueva, siempre que el código backend confirme que está disponible en el entorno configurado.

Contrato reportado:

- Solo recolector principal.
- `multipart/form-data`.
- Campo `receptor`.
- Campo opcional `fechaEntrega`.
- Hasta 10 evidencias.
- Las evidencias se pueden enviar como `imagen` o `imagenes`, según el contrato real del controlador.

Antes de implementar, inspecciona cómo espera el backend los archivos y los campos multipart. No adivines el nombre ni el formato.

La entrega debe conservar la autorización del recolector principal, validar las donaciones en estado `en_entrega` y respetar las restricciones de unicidad por campaña.

No cambies el recolector asignado a cada donación.

---

## 3. PANTALLA DE ADMINISTRACIÓN — GESTIÓN DE RECOLECTORES

En la sección Gestión de administración:

1. Conserva la barra de búsqueda de recolectores.
2. No elimines la búsqueda por nombre.
3. Al seleccionar un recolector, muestra sus campañas y asignaciones usando las consultas actuales del backend.
4. Mantén el filtro por período académico.
5. La búsqueda y el filtro por período deben funcionar de forma independiente y combinada.
6. Al seleccionar una campaña, muestra las donaciones correspondientes a ese recolector y campaña.
7. Cada donación debe permitir abrir su detalle completo.
8. No mezcles donaciones de distintos recolectores.
9. No elimines las asignaciones por punto que ahora devuelve el backend.

Si el backend devuelve asignaciones históricas, deben respetarse las reglas de la consulta administrativa. No las conviertas en asignaciones actuales desde Flutter.

---

## 4. PANTALLA DEL RECOLECTOR — MIS CAMPAÑAS

El recolector debe tener una pantalla de campañas que:

- Muestre únicamente las campañas que le corresponden según el backend.
- Mantenga la barra de búsqueda.
- Mantenga el filtro por período académico.
- Permita aplicar búsqueda y período simultáneamente.
- Muestre los datos de campaña que realmente estén disponibles en la respuesta.
- No incluya campañas de otros recolectores.
- No utilice listas estáticas ni datos de prueba en producción.

Al seleccionar una campaña:

1. Consulta `GET /api/campanas/:id/historial-recolector`.
2. Muestra las donaciones relacionadas con esa campaña.
3. Conserva la búsqueda, período y estado, si están disponibles en esa pantalla.
4. Permite abrir el detalle completo mediante `GET /api/donacion/:id`.
5. Respeta la identidad del recolector autenticado.

No reutilices el `recolectorId` de una pantalla administrativa para hacer las consultas del recolector.

---

## 5. HISTORIAL GENERAL Y POR CAMPAÑA

El historial general y el historial de una campaña tienen propósitos distintos.

- No los combines en una sola consulta si eso altera su funcionamiento.
- No dupliques encabezados.
- No elimines la barra de búsqueda.
- No elimines el filtro por período académico.
- Conserva los filtros de estado y campaña donde correspondan.
- Mantén el diseño que ya existe en el proyecto.
- Cuando el usuario seleccione una campaña, debe poder consultar su historial específico.

Si una respuesta no contiene período académico, muestra el dato como no disponible. El backend devuelve `null` cuando no existe un período almacenado; **no deduzcas ni inventes el período**.

---

## 6. CLASIFICACIÓN, PRODUCTOS Y CANTIDADES

El reporte del backend indica expresamente que todavía no existen:

- Entidades de clasificación por producto.
- Rutas de clasificación por producto.
- Inventario consolidado.
- Un dato contractual que represente cantidades realmente entregadas.

Por tanto:

- No inventes una pantalla de inventario funcional basada en datos inexistentes.
- No calcules cantidades entregadas sumando `metadata.cantidad`.
- No presentes `cantidadTotalBienes: null` como cero.
- No muestres cantidades ficticias.
- No cambies el flujo de clasificación actual para simular que el backend ya soporta inventario.

Si alguna pantalla móvil depende de esos datos, conserva lo que sí funciona y reporta claramente qué parte no puede integrarse con el contrato actual.

---

## 7. DISEÑO Y COMPORTAMIENTO

Respeta el diseño actual de Donaty-EC.

- Mantén las tarjetas blancas y encabezados azules donde ya se utilizan.
- Mantén la barra de búsqueda visible.
- Mantén el filtro por período académico visible.
- No conviertas tablas existentes en listas ni listas existentes en tablas sin que sea necesario.
- No cambies el diseño de otras pantallas.
- No dupliques encabezados ni títulos.
- No hagas que la pantalla se mueva o cambie de tamaño innecesariamente al cargar información.
- Incluye estados de carga, error y lista vacía.
- Evita que una respuesta anterior sobrescriba los resultados de una búsqueda más reciente.
- Evita peticiones duplicadas al cambiar filtros.
- No ocultes errores del backend ni los reemplaces por datos ficticios.

---

## 8. GPS, UBICACIÓN Y GEOCERCAS

El reporte del backend indica que las consultas de historial no pasan por el middleware de geocerca.

Por eso:

- No modifiques el cálculo de geocerca.
- No modifiques el seguimiento GPS.
- No cambies la ubicación del recolector.
- No cambies permisos de ubicación.
- No agregues restricciones de geocerca a las consultas de historial.
- Si existe una validación de navegación en Flutter que impide consultar campañas o historial durante pruebas, inspecciónala y modifica únicamente esa validación si realmente es la causa.
- No elimines las restricciones geográficas que sí correspondan a acciones operativas como recoger o entregar donaciones.

---

## 9. ARQUITECTURA Y CALIDAD

Mantén la arquitectura actual:

- Clean Architecture.
- BLoC.
- Dio.
- GetIt.
- Modelos y repositorios existentes.

Realiza los cambios en las capas correspondientes:

- Modelos y DTO.
- Data sources.
- Repositorios.
- Casos de uso, si el proyecto los utiliza.
- BLoC, eventos y estados.
- Pantallas y widgets.

No pongas llamadas HTTP directamente dentro de widgets si el proyecto ya tiene una capa de repositorio.

No agregues dependencias nuevas si no son necesarias.

No modifiques el backend.

No cambies contratos que no estén descritos aquí.

---

## 10. PRUEBAS OBLIGATORIAS

Después de implementar:

1. Ejecuta `flutter analyze`.
2. Ejecuta las pruebas existentes relacionadas con campañas, recolectores, historial y detalle.
3. Agrega o adapta pruebas para:
   - Búsqueda de recolectores.
   - Consulta de campañas del recolector autenticado.
   - Filtro por período académico.
   - Búsqueda y período aplicados simultáneamente.
   - Historial administrativo por recolector.
   - Historial del recolector por campaña.
   - Apertura del detalle completo de donación.
   - Manejo de `null` en período académico.
   - Manejo de errores, carga y resultados vacíos.
   - Entrega general con multipart y evidencias, si esa funcionalidad se encuentra en el alcance actual de la pantalla.
4. No afirmes que una prueba pasó si no la ejecutaste.
5. No afirmes que la integración con MongoDB o el servidor real fue comprobada si solo se realizaron pruebas unitarias o mocks.

---

## 11. INFORME FINAL

Al terminar, informa:

- Archivos Flutter modificados.
- Pantallas modificadas.
- Endpoints integrados.
- Parámetros enviados en cada consulta.
- Modelos adaptados.
- Cómo se conservaron la búsqueda y el filtro por período académico.
- Cómo se separó el historial general del historial por campaña.
- Cómo se abre el detalle completo.
- Si se integró la entrega general y qué formato multipart utiliza.
- Resultado real de `flutter analyze`.
- Resultado real de las pruebas.
- Cualquier funcionalidad que no pudo implementarse porque el backend aún no tiene el contrato correspondiente.

**No digas que todo está terminado si hay partes pendientes. No ocultes errores. No hagas cambios adicionales fuera de esta solicitud.**
