# DONATY-EC — CORRECCIÓN INTEGRAL DEL FLUJO DEL RECOLECTOR Y DONANTE EN FLUTTER

Trabaja exclusivamente en el proyecto móvil:

`/Users/dam/Downloads/donaty-movil/donaty_movil`

Arquitectura actual: Clean Architecture, BLoC, Dio y GetIt.

Necesito que corrijas el flujo completo de recolección, evidencias, clasificación, entrega general, detalle de donación y trazabilidad.

**No modifiques el backend en esta tarea. No inventes endpoints ni estructuras JSON. Primero inspecciona los contratos reales disponibles y adapta Flutter a ellos.**

No hagas refactorizaciones generales. No elimines funcionalidades existentes para resolver los problemas.

---

## 1. FLUJO COMPLETO DEL RECOLECTOR

El flujo esperado es:

```text
DONACIÓN ASIGNADA
       |
       v
RECOLECTOR SELECCIONA "RECOLECTADA"
       |
       v
MODAL O FORMULARIO DE EVIDENCIAS
       |
       |-- Evidencias obligatorias
       |-- Sin fotos no se completa
       |
       v
DONACIÓN RECOLECTADA
       |
       v
RECOLECTOR SELECCIONA "CLASIFICADA"
       |
       v
PANTALLA DE CLASIFICACIÓN
       |
       |-- Nombre del producto
       |-- Agregar producto
       |-- Agregar más productos
       |-- Guardar clasificación
       |
       v
DONACIÓN EN CLASIFICACIÓN
       |
       v
CAMPAÑA FINALIZADA
       |
       |-- Recolector secundario:
       |      permanece en clasificación
       |
       |-- Recolector principal:
       |      puede acceder al registro de entrega
       |      cuando se cumplan las condiciones
       |
       v
REGISTRO DE ENTREGA GENERAL
       |
       |-- Datos obligatorios del receptor
       |-- Fecha
       |-- Evidencias finales
       |
       v
ENTREGA REGISTRADA
```

No cambies este flujo por uno más simple.

No conviertas la clasificación en una descripción de texto.

No permitas que la acción de entrega general aparezca para los recolectores secundarios.

---

## 2. BOTÓN "RECOLECTADA" Y EVIDENCIAS

Cuando el recolector seleccione `Recolectada`:

1. Debe abrirse el modal o formulario de evidencias que ya existe.
2. Debe permitir tomar o seleccionar las fotografías necesarias.
3. Las evidencias deben ser obligatorias.
4. No debe completarse la recolección si no se adjuntan las evidencias requeridas.
5. Al confirmar, se debe enviar la información al backend utilizando el contrato real.
6. Si el backend rechaza la operación, no muestres éxito ficticio.
7. Al completar correctamente, actualiza el estado de la donación.

No elimines el modal de evidencias.

No lo reemplaces por un simple botón que cambie el estado localmente.

No guardes las fotografías únicamente en caché o en rutas temporales.

---

## 3. BOTÓN "CLASIFICADA" Y REGISTRO DE PRODUCTOS

Al seleccionar `Clasificada`, debe abrirse la pantalla de clasificación.

No debe abrirse un modal con un campo de descripción.

La pantalla debe permitir registrar una tabla o lista de productos con:

- Nombre del producto.
- Los campos adicionales que realmente soporte el backend.
- Botón `Agregar producto`.
- Posibilidad de agregar varios productos.
- Posibilidad de corregir o eliminar una fila antes de guardar, si no contradice el flujo actual.
- Validaciones de campos obligatorios.
- Acción para guardar la clasificación.

La clasificación debe guardarse en el backend y quedar asociada a la campaña y al conjunto de donaciones correspondiente.

No uses datos estáticos.

No inventes cantidades ni campos que el backend no soporte.

Si el backend todavía no tiene el contrato de clasificación, no simules una integración funcional. Informa qué falta y conserva la pantalla preparada únicamente si eso no altera el flujo existente.

---

## 4. DIFERENCIA ENTRE RECOLECTOR PRINCIPAL Y SECUNDARIO

El rol de cada recolector se determina por su asignación al punto de recolección.

No por el nombre del usuario.

No por un rol global.

No por una propiedad general de la campaña.

### Recolector secundario

- Puede ejecutar las operaciones de recolección y clasificación que le corresponden.
- Puede consultar las donaciones asignadas.
- Puede consultar la clasificación y el PDF según permisos.
- No debe ver ni ejecutar el registro de entrega general.
- Después de clasificar, permanece en el flujo de clasificación.

### Recolector principal

- Puede ejecutar las operaciones que le corresponden.
- Puede consultar las donaciones del punto que tiene a cargo.
- Puede consultar la clasificación.
- Cuando la campaña haya finalizado y se cumplan las condiciones de entrega, debe aparecer la acción de registro de entrega general.

No habilites el registro general para el principal antes de que todas las donaciones correspondientes estén en `en_entrega`.

La condición debe verificarse con información actualizada del backend, no solamente con un valor local.

No confundas los principales de diferentes puntos de una misma campaña.

---

## 5. REGISTRO DE ENTREGA GENERAL

Al habilitarse la entrega general para el recolector principal:

1. Debe aparecer el botón de entrega en la pantalla correspondiente.
2. Al seleccionarlo, debe abrirse el formulario de registro existente.
3. El formulario debe solicitar todos los campos obligatorios.
4. Debe permitir registrar el receptor.
5. Debe permitir registrar la fecha, según el contrato.
6. Debe permitir adjuntar las evidencias finales.
7. Debe validar que los campos obligatorios estén completos.
8. Debe enviar los datos mediante el formato multipart que espera el backend.
9. Debe mostrar el resultado real de la operación.
10. Después de registrar correctamente, debe actualizar el estado y la información visible.

No permitas registros incompletos.

No permitas que el recolector secundario acceda a esta pantalla.

No cambies la asignación de las donaciones.

No inventes el formato de los campos ni los nombres de las evidencias.

---

## 6. PDF DE CLASIFICACIÓN

La clasificación debe estar disponible como PDF según el rol.

### Administrador y recolectores autorizados

Deben poder consultar el PDF de la tabla de clasificación.

No debe aparecer un texto de descripción en lugar del documento.

Utiliza el endpoint real de consulta o descarga que exista en el backend.

No generes un PDF ficticio a partir de datos incompletos.

### Donante

El donante no debe visualizar el PDF interno de clasificación.

Al donante le debe aparecer el registro de entrega que le corresponde, junto con las evidencias fotográficas finales.

No expongas la clasificación interna de otros donantes.

---

## 7. DETALLE DE DONACIÓN

La pantalla `Ver detalle de donación` debe mostrar exclusivamente:

- Los datos que el donante registró al crear la donación.
- El código QR correspondiente.

No debe mostrar:

- Mapas.
- Ubicación del recolector.
- Coordenadas GPS.
- Información del seguimiento operativo.
- Información de otras donaciones.

No confundas el detalle de la donación con la pantalla de trazabilidad.

Revisa el modelo y el endpoint actual para identificar qué campos fueron registrados por el donante.

No inventes campos ni reemplaces valores ausentes por información ficticia.

El código QR debe corresponder a la donación seleccionada.

---

## 8. TRAZABILIDAD Y UBICACIÓN DEL RECOLECTOR

La trazabilidad debe mostrar el historial de estados y eventos de la donación.

El código QR debe estar disponible en esta sección según el flujo actual.

El mapa debe reflejar la ubicación real del recolector cuando corresponda.

Actualmente el mapa no está mostrando correctamente la ubicación del recolector. Investiga:

- De dónde se obtiene la ubicación.
- Qué endpoint utiliza.
- Qué identificador envía.
- Si utiliza la ubicación del punto en lugar de la ubicación del recolector.
- Si la respuesta se actualiza.
- Si la pantalla conserva una ubicación anterior.
- Si el mapa está usando coordenadas de prueba.
- Si la ubicación corresponde al recolector asignado a la donación.

Corrige la causa real.

No muestres una ubicación estática como si fuera actual.

No inventes coordenadas.

No cambies el GPS ni la geocerca como solución general.

No modifiques las validaciones legítimas de ubicación que corresponden a las operaciones de recolección.

---

## 9. ADMINISTRACIÓN — GESTIÓN E HISTORIAL

En la sección Gestión de Administración deben aparecer:

- Usuarios.
- Campañas.
- Historial.

La opción `Recolectores` está de más como sección independiente para el flujo solicitado. La funcionalidad de consulta debe estar dentro de `Historial`.

No elimines la información de recolectores.

Reorganiza la navegación para que el historial permita:

1. Buscar por nombre del recolector.
2. Mostrar el nombre del recolector.
3. Mostrar las campañas asociadas a ese recolector en una tabla.
4. Seleccionar una campaña.
5. Mostrar las donaciones asignadas a ese recolector en esa campaña.
6. Mostrar si fue principal o secundario en el punto correspondiente.
7. Mostrar los datos de cada donación.
8. Permitir abrir el detalle completo.
9. Permitir consultar la clasificación y su PDF según permisos.
10. Conservar la búsqueda y el filtro por período académico.

No elimines la barra de búsqueda.

No elimines el filtro por período académico.

No reemplaces las tablas administrativas existentes por listas sin que sea necesario.

El rol principal/secundario debe corresponder al punto de recolección, no a toda la campaña.

---

## 10. DISEÑO DE MIS CAMPAÑAS Y DONACIONES

Las pantallas de Mis campañas y donaciones del recolector continúan mostrando tablas, pero deben utilizar el diseño de tarjetas que tiene Administración como referencia.

Revisa las pantallas administrativas actuales y reutiliza sus componentes.

No inventes un diseño diferente.

Debe mantenerse:

- Distribución visual de Administración.
- Tarjetas.
- Encabezados.
- Colores.
- Espaciado.
- Botones.
- Búsqueda.
- Filtro por período académico.
- Detalle de donación.

La diferencia funcional es que el recolector solamente ve las campañas y donaciones que le corresponden.

No elimines la búsqueda.

No elimines los filtros.

No muestres campañas de otros recolectores.

---

## 11. ACTUALIZACIÓN DE DATOS

Cuando una donación cambie de estado:

- Actualiza la información de la pantalla.
- Actualiza la clasificación.
- Actualiza la condición de entrega general.
- Actualiza la trazabilidad.
- Evita que el usuario tenga que cerrar sesión o reiniciar la aplicación.
- No uses datos locales desactualizados para habilitar una operación.

Reutiliza los mecanismos actuales del proyecto.

No agregues temporizadores innecesarios.

No dupliques peticiones.

---

## 12. RESTRICCIONES TÉCNICAS

Mantén:

- Clean Architecture.
- BLoC.
- Dio.
- GetIt.
- Los modelos existentes cuando sean válidos.

No pongas peticiones HTTP directamente en widgets si el proyecto ya utiliza repositorios.

No modifiques el backend.

No inventes rutas.

No inventes campos.

No uses datos estáticos en producción.

No cambies funcionalidades del donante que no estén relacionadas con esta solicitud.

No elimines validaciones legítimas.

No hagas refactorizaciones generales.

---

## 13. PRUEBAS OBLIGATORIAS

Verifica:

1. Evidencias obligatorias al recolectar.
2. No se completa la recolección sin evidencias.
3. La clasificación abre una pantalla de productos.
4. Se puede agregar más de un producto.
5. La clasificación se persiste.
6. El secundario no puede realizar la entrega general.
7. El principal no puede abrir el registro si faltan donaciones por llegar a `en_entrega`.
8. El principal puede abrirlo cuando todas las donaciones correspondientes están en `en_entrega`.
9. La entrega general solicita todos los datos obligatorios.
10. El PDF se muestra a los roles autorizados.
11. El donante no puede consultar el PDF interno.
12. El donante ve sus datos de entrega y las evidencias finales.
13. El detalle de donación muestra los datos del donante y el QR, sin mapa.
14. La trazabilidad muestra el QR y la ubicación correcta cuando corresponde.
15. Gestión administrativa tiene Usuarios, Campañas e Historial.
16. El historial muestra las campañas y donaciones asociadas al recolector.
17. Se indica principal/secundario por punto.
18. Mis campañas y donaciones utilizan el diseño de tarjetas de Administración.
19. Se conserva búsqueda y filtro por período.
20. No se alteraron las validaciones legítimas de GPS, geocerca y permisos.

Ejecuta:

- `flutter analyze`
- Las pruebas existentes relacionadas con estas funcionalidades.
- Pruebas nuevas o adaptadas para las reglas críticas.

No afirmes que una prueba pasó si no la ejecutaste.

---

## 14. INFORME FINAL

Al terminar, informa:

- Archivos Flutter modificados.
- Pantallas corregidas.
- Cómo funciona el flujo de recolección y evidencias.
- Cómo funciona la clasificación por productos.
- Cómo se diferencia principal y secundario por punto.
- Cuándo aparece el registro de entrega general.
- Cómo se consulta el PDF.
- Qué ve el donante y qué ve el administrador/recolector.
- Qué se corrigió en detalle de donación.
- Qué se corrigió en trazabilidad y ubicación.
- Cómo quedó Gestión administrativa.
- Resultado de `flutter analyze`.
- Resultado de las pruebas.
- Qué limitaciones reales quedan pendientes por falta de contrato backend.

**No entregues solamente una explicación. Corrige el código. No declares la tarea terminada mientras las pantallas sigan descuadradas, la clasificación no permita productos o la entrega general se habilite incorrectamente.**
