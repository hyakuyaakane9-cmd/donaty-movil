# COPILOT — CORRECCIÓN DEFINITIVA DE CAMPAÑAS, RESPONSABLES Y VISIBILIDAD PARA DONANTES EN DONATY-EC

Necesito corregir el proyecto móvil Flutter de Donaty-EC.

**IMPORTANTE:**
- Trabajar exclusivamente en Flutter.
- No modificar el backend ni la aplicación web.
- Revisar primero los modelos, servicios, pantallas, rutas, controladores de estado y contratos de API existentes.
- Reutilizar la implementación actual.
- No inventar endpoints, campos, estados ni datos.
- No eliminar funcionalidades que ya funcionan.
- No modificar el flujo de estados de las donaciones.
- No ejecutar `flutter run` ni generar APK.
- Se permite ejecutar `flutter analyze` y pruebas.

## 1. IDENTIFICACIÓN DEL RECOLECTOR PRINCIPAL Y SECUNDARIO

Actualmente, en las tarjetas de campañas del recolector aparece un error al consultar los responsables.

La solución no consiste en ocultar el error ni en mostrar un mensaje técnico.

Lo que necesito es que la aplicación identifique correctamente el rol de cada recolector asignado a una campaña y a su punto de recolección.

### Comportamiento esperado

Cuando el recolector ingrese a una campaña:

- Debe saber si es recolector principal o secundario.
- Debe poder identificar quién es el recolector principal.
- Debe poder identificar quiénes son los recolectores secundarios.
- La información debe corresponder al punto de recolección al que pertenece.
- No mostrar responsables de otros puntos.
- No mostrar información de otra campaña.

Ejemplo:

**Punto A**

- María — Recolectora principal.
- Pedro — Recolector secundario.
- Juan — Recolector secundario.

María debe visualizar que es la principal y que Pedro y Juan son secundarios.

Pedro y Juan deben visualizar que María es la principal y que ellos son secundarios.

### Notificaciones de asignación

Cada recolector debe recibir una notificación informativa sobre su asignación y los responsables de su punto.

La notificación debe permitir identificar:

- Campaña.
- Punto de recolección.
- Recolector principal.
- Recolectores secundarios.
- Rol del usuario que recibe la notificación.

Utilizar los mecanismos de notificación existentes.

No simular notificaciones ni mostrar como enviado algo que no haya sido generado por el sistema real.

### Revisión de la consulta de responsables

Revisar por qué actualmente aparece un error 403 al consultar a los responsables.

No limitarse a quitar el texto de error.

Comprobar:

- Endpoint utilizado.
- Token enviado.
- Identificador de campaña.
- Identificador del punto.
- Permisos existentes.
- Estructura real de la respuesta.

Si Flutter está enviando parámetros incorrectos, corregirlos.

Si el backend no proporciona la información necesaria, documentar exactamente qué falta.

No mostrar excepciones técnicas dentro de la tarjeta de campaña.

## 2. IMAGEN DE CAMPAÑA OBLIGATORIA

La imagen de portada de una campaña es un elemento obligatorio de su presentación.

Actualmente, cuando una campaña finaliza, la imagen deja de aparecer y la tarjeta muestra un espacio vacío.

Esto es incorrecto.

### Comportamiento esperado

La imagen de portada debe seguir apareciendo:

- En campañas activas.
- En campañas inactivas.
- En campañas finalizadas.
- En las tarjetas de campañas.
- En el detalle de la campaña.
- Para los usuarios que todavía tienen permiso para consultar esa campaña.

La imagen no debe desaparecer únicamente porque cambió el estado de la campaña.

No reemplazar la imagen por:
- Un mapa.
- Un icono genérico.
- Un espacio vacío.
- Una tarjeta sin imagen.

Revisar si el problema se debe a que:
- Se filtran las campañas finalizadas antes de recuperar su imagen.
- La imagen se obtiene únicamente para campañas activas.
- El estado finalizado modifica incorrectamente el modelo de presentación.
- El widget deja de cargar la imagen cuando cambia el estado.
- La URL o referencia de imagen no se conserva.

Corregir la causa real.

Si la imagen existe, debe mostrarse.

No inventar una imagen ni utilizar otra campaña como sustituto.

## 3. VISIBILIDAD DE CAMPAÑAS FINALIZADAS PARA EL DONANTE

Esta regla es específica para el donante.

Una campaña finalizada debe seguir siendo visible para un donante únicamente si ese donante realizó al menos una donación en esa campaña.

### Caso A: el donante realizó una donación

Si el donante tiene una o más donaciones registradas en la campaña:

- La campaña debe seguir apareciendo.
- Debe conservar su imagen.
- Debe permitir ingresar al detalle.
- Debe permitir consultar la información de la campaña.
- Debe permitir consultar sus donaciones.
- Debe permitir consultar el historial y la trazabilidad de sus donaciones.
- No debe permitir registrar nuevas donaciones.

Mostrar el mensaje:

«Esta campaña ha finalizado. Ya no se pueden registrar más donaciones».

El mensaje es informativo. No debe impedir la consulta.

### Caso B: el donante no realizó ninguna donación

Si la campaña finalizó y el donante no tiene ninguna donación registrada en ella:

- La campaña no debe aparecer en la lista de campañas disponibles para ese donante.
- No debe mostrarse como una campaña disponible para donar.
- No debe permitirse ingresar a registrar una nueva donación.
- No se deben mostrar campañas finalizadas sin relación con el donante.

No ocultar las campañas finalizadas de manera global.

La visibilidad debe depender de si el donante tiene una donación registrada en esa campaña.

### Caso C: campaña inactiva

Aplicar la misma regla de consulta según las donaciones existentes.

Si el donante tiene donaciones en la campaña:

- Puede consultar la campaña.
- Puede consultar sus donaciones.
- No puede registrar nuevas donaciones.

Si no tiene donaciones en la campaña:

- No debe aparecer como una campaña disponible para ese donante.

Mostrar el mensaje informativo correspondiente:

«Esta campaña está inactiva. No se pueden registrar más donaciones».

## 4. NO CONFUNDIR VISIBILIDAD DE CAMPAÑAS CON VISIBILIDAD DE DONACIONES

La campaña y las donaciones son elementos relacionados, pero no deben tratarse como si fueran lo mismo.

Una campaña puede estar finalizada y conservar donaciones registradas.

Por eso:

- No borrar donaciones.
- No ocultar donaciones existentes por el estado de la campaña.
- No eliminar la imagen de la campaña.
- No modificar los estados de las donaciones.
- No cambiar las asignaciones de los recolectores.
- No eliminar la trazabilidad.

La restricción de campaña finalizada debe impedir nuevas donaciones, no borrar el historial.

## 5. DETALLE DE LA CAMPAÑA

Cuando el donante tenga permiso para consultar una campaña finalizada:

- Mostrar la imagen de portada.
- Mostrar nombre y descripción.
- Mostrar fechas.
- Mostrar información del punto de recolección.
- Mostrar las categorías y demás información disponible.
- Mostrar sus donaciones existentes.
- Mostrar el mensaje de campaña finalizada.
- Deshabilitar la opción de registrar nuevas donaciones.

No mostrar el mapa geográfico de una donación en lugar de la imagen de portada.

La imagen de campaña, el plano estático de la EPN y el mapa geográfico de una donación son elementos diferentes.

## 6. CONSULTA DE DONACIONES DEL DONANTE

El donante debe poder consultar sus donaciones aunque la campaña haya finalizado o esté inactiva.

Mantener:

- Mis donaciones.
- Detalle de donaciones.
- Historial.
- Trazabilidad.
- Estados.
- Información de la campaña.
- Imágenes asociadas.

No filtrar las donaciones únicamente por el estado actual de la campaña.

La consulta debe recuperar las donaciones reales pertenecientes al usuario autenticado.

## 7. VALIDACIONES OBLIGATORIAS

Comprobar los siguientes casos:

### Recolectores

1. María es principal del punto A y visualiza su rol correctamente.
2. Pedro es secundario del punto A y visualiza su rol correctamente.
3. Pedro puede identificar a María como principal.
4. María puede identificar a Pedro como secundario.
5. Los recolectores de un punto no visualizan responsables de otro punto.
6. La consulta de responsables no muestra excepciones técnicas en la tarjeta.
7. La información corresponde a la campaña y punto correctos.

### Donantes

8. Una campaña activa sigue apareciendo según las reglas actuales.
9. Una campaña finalizada con donaciones del usuario sigue apareciendo.
10. La campaña finalizada conserva su imagen.
11. El donante puede consultar sus donaciones de una campaña finalizada.
12. El donante no puede registrar nuevas donaciones en una campaña finalizada.
13. Una campaña finalizada sin donaciones del usuario no aparece como disponible.
14. Una campaña inactiva con donaciones del usuario sigue siendo consultable.
15. Una campaña inactiva sin donaciones del usuario no aparece como disponible.
16. La imagen no desaparece al cambiar el estado de la campaña.
17. No se eliminan registros históricos.

## 8. INFORME FINAL

Al terminar, informar:

- Archivos modificados.
- Causa real del error 403.
- Cómo se identifica el rol principal o secundario.
- Cómo se muestran los responsables.
- Cómo se implementan las notificaciones.
- Por qué desaparecía la imagen de las campañas finalizadas.
- Cómo se corrigió la carga de la imagen.
- Cómo se determina si el donante puede ver una campaña finalizada.
- Pruebas ejecutadas y resultados.
- Limitaciones que dependan del backend.

**No ocultar errores sin corregir su causa. No eliminar imágenes ni donaciones existentes. No modificar el flujo de estados. No cambiar funcionalidades ajenas a lo solicitado.**