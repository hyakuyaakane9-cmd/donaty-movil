# CORRECCIÓN URGENTE — OPERACIONES DEL RECOLECTOR, CAMPAÑAS, DONACIONES Y REGISTRO DE ENTREGA GENERAL

Trabaja exclusivamente en el proyecto Flutter móvil:

`/Users/dam/Downloads/donaty-movil/donaty_movil`

Estoy solicitando correcciones concretas. **No hagas cambios por tu cuenta en funcionalidades que no te pedí. No elimines validaciones para hacer que algo funcione. No cambies el diseño de Administración.**

Antes de modificar código, revisa las pantallas actuales, sus BLoC, repositorios, modelos, rutas de navegación y condiciones que controlan las operaciones del recolector.

## 1. DESBLOQUEAR LAS OPERACIONES DEL RECOLECTOR

Actualmente las operaciones del recolector están quedando bloqueadas.

Investiga exactamente qué condición está provocando el bloqueo. No te limites a cambiar botones de `disabled` a `enabled`.

Revisa:

- Condiciones de habilitación de botones.
- Validaciones de estado de las donaciones.
- Validaciones de rol principal y secundario.
- Validaciones de asignación.
- Guards de navegación.
- Condiciones de carga o errores que dejan la pantalla bloqueada.
- Estados del BLoC que impiden ejecutar acciones.
- Condiciones relacionadas con geocerca, únicamente si realmente están bloqueando una operación que no debería depender de ella.

Corrige la condición incorrecta que está bloqueando las operaciones.

**No elimines las validaciones legítimas del backend ni las restricciones necesarias para recoger o entregar donaciones.**

No modifiques el cálculo de GPS, ubicación, geocerca ni permisos de ubicación como solución general.

Al finalizar, informa cuál era la condición exacta que bloqueaba las operaciones y qué corregiste.

## 2. MIS CAMPAÑAS — MISMO DISEÑO QUE ADMINISTRACIÓN

La pantalla de campañas del recolector continúa mostrando una tabla. Eso está mal.

Quiero que utilices como referencia directa el diseño que ya tiene Administración para mostrar campañas.

No inventes un diseño nuevo. Busca la pantalla de Administración y reutiliza sus componentes visuales o replica fielmente su estructura en la pantalla del recolector.

Debe conservar:

- El mismo diseño de tarjetas que Administración.
- La misma distribución visual.
- La misma presentación de la información.
- La misma estructura de botones y acciones.
- El mismo estilo de encabezados, espacios, colores y detalles.
- La barra de búsqueda.
- El filtro por período académico.

**No elimines la barra de búsqueda. No elimines el filtro por período académico. No reemplaces las tarjetas por tablas.**

La diferencia funcional es que el recolector únicamente debe visualizar las campañas que le corresponden según el backend.

Utiliza:

`GET /api/campanas?q=&periodoAcademico=`

El backend obtiene la identidad del recolector desde el JWT y restringe las campañas a sus asignaciones vigentes.

No envíes una identidad inventada ni muestres campañas de otros recolectores.

## 3. DONACIONES DE UNA CAMPAÑA — MISMO DISEÑO QUE ADMINISTRACIÓN

Cuando el recolector selecciona una campaña, la pantalla de donaciones también continúa mostrando una tabla.

Corrige esto.

Utiliza como referencia la pantalla de Administración que muestra las donaciones de una campaña. La pantalla del recolector debe conservar ese mismo diseño visual.

No hagas una tabla simplificada para el recolector.

Debe mantener:

- La misma estructura de tarjetas que Administración.
- La misma distribución de información.
- Los mismos elementos visuales y acciones disponibles para esa vista.
- La búsqueda, si está presente en la pantalla administrativa de referencia.
- Los filtros que correspondan a esa pantalla.
- La acción de consultar el detalle completo de una donación.

Consulta las donaciones de la campaña seleccionada mediante:

`GET /api/campanas/:id/historial-recolector`

Para el recolector, el backend utiliza su identidad del JWT.

Al abrir el detalle de una donación, utiliza:

`GET /api/donacion/:id`

No muestres donaciones que no correspondan al recolector autenticado.

No elimines campos del detalle completo ni sustituyas información por valores ficticios.

## 4. REGISTRO DE ENTREGA GENERAL — RECOLECTOR PRINCIPAL

Esta es una condición funcional obligatoria.

Cuando el recolector sea el **recolector principal de la campaña**, debe poder acceder al registro de entrega general de esa campaña únicamente cuando **todas las donaciones correspondientes estén en estado `en_entrega`**.

La condición debe comprobarse sobre el conjunto completo de donaciones que corresponde a esa campaña y al flujo de entrega general.

No basta con que una sola donación esté en `en_entrega`.

No basta con que la mayoría esté en `en_entrega`.

No habilites el registro mientras exista alguna donación correspondiente en otro estado.

### Comportamiento esperado

- Si el recolector es secundario, no debe aparecerle la acción de registro de entrega general.
- Si el recolector es principal y todavía hay donaciones que no están en `en_entrega`, el registro debe permanecer bloqueado.
- Si el recolector es principal y todas las donaciones correspondientes están en `en_entrega`, debe habilitarse la acción para abrir el registro de entrega general.
- Al seleccionar esa acción, debe abrirse la pantalla o formulario de registro de entrega general que ya exista en el proyecto.
- No crees una pantalla duplicada si ya existe.
- No permitas que el usuario abra el registro antes de cumplir la condición.
- Si el estado cambia mientras la pantalla está abierta, actualiza la condición con la información más reciente.
- No dependas únicamente de un estado guardado localmente que pueda estar desactualizado.

Antes de implementar esta condición, revisa cómo el backend identifica al recolector principal y cómo relaciona las donaciones con la campaña. Utiliza los campos reales. No inventes propiedades.

## 5. INTEGRACIÓN CON LA ENTREGA GENERAL DEL BACKEND

El backend reportó la ruta:

`POST /api/campanas/:campanaId/entrega`

También conserva:

`POST /api/campanas/:campaignId/entrega-general`

Inspecciona la integración existente y utiliza el contrato real de la ruta nueva.

El reporte indica que la operación:

- Requiere recolector principal.
- Recibe `multipart/form-data`.
- Incluye `receptor`.
- Puede incluir `fechaEntrega`.
- Admite hasta 10 evidencias.
- Puede utilizar `imagen` o `imagenes`, según el controlador.

No inventes el formato multipart. Verifica cómo lo espera el backend y adapta Flutter a ese formato.

No cambies la asignación de cada donación.

No elimines las validaciones de autorización.

No simules una entrega exitosa si el backend devuelve un error.

## 6. ACTUALIZACIÓN DE ESTADOS Y RECARGA

La pantalla debe reflejar el estado actual de las donaciones.

Cuando una donación cambie de estado:

- Actualiza la información visible.
- Vuelve a evaluar si todas las donaciones están en `en_entrega`.
- Habilita o bloquea el registro general según la condición real.
- Evita que la pantalla siga mostrando información antigua.
- No agregues una recarga manual obligatoria si ya existe un mecanismo de actualización en el proyecto.
- No agregues temporizadores innecesarios ni peticiones duplicadas.

Si el proyecto utiliza actualización al volver a la pantalla, BLoC o un mecanismo existente, reutilízalo.

## 7. NO MODIFICAR

No modifiques:

- El diseño de Administración.
- La autenticación.
- Los permisos generales.
- El cálculo de GPS.
- La geocerca.
- El flujo de asignación de recolectores.
- Los modelos del backend.
- Las rutas del backend.
- Las funcionalidades de donantes.
- Las funcionalidades que no estén relacionadas con esta solicitud.

No hagas refactorizaciones generales.

No cambies la arquitectura actual de Flutter.

No elimines funcionalidades para evitar errores.

## 8. PRUEBAS OBLIGATORIAS

Comprueba como mínimo:

1. El recolector puede ejecutar las operaciones que le corresponden.
2. Mis campañas utiliza el diseño de tarjetas de Administración.
3. La pantalla de donaciones utiliza el diseño de Administración.
4. La búsqueda continúa funcionando.
5. El filtro por período académico continúa funcionando.
6. Un recolector secundario no puede abrir el registro de entrega general.
7. Un recolector principal no puede abrirlo si una o más donaciones todavía no están en `en_entrega`.
8. Un recolector principal puede abrirlo cuando todas las donaciones correspondientes están en `en_entrega`.
9. La condición se actualiza cuando cambian los estados.
10. La entrega general utiliza el contrato real del backend.
11. No se alteraron las validaciones legítimas de GPS, geocerca, permisos o asignación.

Ejecuta `flutter analyze` y las pruebas relacionadas.

No afirmes que una prueba pasó si no la ejecutaste.

## 9. INFORME FINAL OBLIGATORIO

Al terminar, indica:

- Qué condición estaba bloqueando las operaciones del recolector.
- Qué archivos modificaste.
- Qué pantallas corregiste.
- Cómo reutilizaste el diseño de Administración.
- Cómo verificas que el recolector sea principal.
- Cómo verificas que todas las donaciones estén en `en_entrega`.
- Cómo se abre el registro de entrega general.
- Qué endpoint y formato multipart utiliza.
- Resultado real de `flutter analyze`.
- Resultado real de las pruebas.
- Cualquier limitación que todavía exista.

**No me entregues únicamente una explicación. Realiza los cambios en el código. No des por terminado el trabajo mientras las pantallas sigan usando tablas o el registro general se habilite con una condición incorrecta.**