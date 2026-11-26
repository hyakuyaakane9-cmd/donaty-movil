# PROMPT PARA COPILOT — FLUJO DE RECOLECTORES Y ENTREGA GENERAL POR CAMPAÑA (DONATY-EC)

Necesito corregir e implementar el flujo de trabajo de los recolectores principales y secundarios en la aplicación móvil Flutter de Donaty-EC.

## ALCANCE

- Trabajar exclusivamente en Flutter.
- No modificar el backend ni la aplicación web.
- Revisar primero los modelos, servicios, controladores de estado, widgets, rutas y notificaciones existentes.
- Reutilizar los endpoints y modelos actuales.
- No inventar endpoints, campos, estados ni datos.
- No modificar las transiciones de estado de las donaciones, porque ya están implementadas.
- No eliminar funcionalidades que ya funcionan.
- No ejecutar `flutter run` ni generar APK.
- Se permite ejecutar `flutter analyze` y pruebas.

## 1. FUNCIONES DE LOS RECOLECTORES PRINCIPALES Y SECUNDARIOS

Los recolectores principales y secundarios deben poder realizar sus respectivas actividades dentro de la campaña y del punto de recolección al que están asignados.

Ambos roles deben poder realizar las actividades que les corresponden según sus permisos existentes, incluyendo:

- Consultar las donaciones asignadas.
- Realizar la recolección.
- Registrar las evidencias correspondientes.
- Clasificar los productos.
- Avanzar las donaciones por los estados existentes hasta llegar a «En entrega».

No limitar las actividades del recolector secundario únicamente por ser secundario.

La diferencia principal entre los dos roles es que el registro de la entrega general de la campaña corresponde exclusivamente al recolector principal.

No permitir que el recolector secundario registre la entrega general.

## 2. NOTIFICACIÓN DE RESPONSABLES

Cada recolector debe recibir información sobre la asignación de responsables de su punto de recolección.

Cuando se asignen los recolectores a una campaña o punto:

- El recolector principal debe conocer quién es el principal.
- Los recolectores secundarios deben conocer quién es el principal.
- El principal debe poder identificar a los secundarios asignados.
- Cada recolector debe poder identificar a los demás responsables de su punto.
- Mostrar los nombres correspondientes y el rol de cada persona.
- No mostrar identificaciones personales innecesarias.

La información debe aparecer en la campaña o sección de asignación correspondiente.

Además, utilizar el sistema de notificaciones existente para informar sobre la asignación de responsables.

No crear notificaciones ficticias ni mostrar como enviada una notificación que no haya sido generada por el sistema real.

Si el backend no entrega la información necesaria para identificar al principal y a los secundarios, indicar exactamente qué dato falta.

## 3. ACTIVIDADES DE LOS RECOLECTORES

Los recolectores principales y secundarios deben continuar realizando sus actividades normalmente.

Cada uno debe:

- Visualizar las donaciones que le corresponden.
- Consultar el detalle de las donaciones.
- Registrar la recolección cuando corresponda.
- Registrar las evidencias.
- Clasificar los productos.
- Avanzar las donaciones por los estados existentes.

No bloquear las actividades del secundario solamente porque la campaña esté próxima a finalizar.

La entrega general es una actividad posterior que depende de que todos los registros de la campaña estén preparados.

## 4. CONDICIÓN PARA HABILITAR LA ENTREGA GENERAL

La entrega general se registra una sola vez por campaña.

No debe registrarse una entrega general por cada donación.

El botón de entrega general solamente se habilita cuando se cumplen estas condiciones:

1. La campaña ha finalizado.
2. Todas las donaciones que corresponden a la campaña están en estado «En entrega».
3. El usuario autenticado es el recolector principal autorizado.

Revisar los estados reales existentes y utilizar exactamente el estado «En entrega».

No modificar las transiciones de estado.

Si existe una donación pendiente de recolección, clasificación o cualquier otra actividad previa, no habilitar la entrega general.

No habilitar el botón mientras la campaña siga activa.

No permitir que un recolector secundario acceda al formulario de entrega general.

## 5. NOTIFICACIÓN AL RECOLECTOR PRINCIPAL

Cuando la campaña haya finalizado y todas sus donaciones estén en «En entrega», el recolector principal debe recibir una notificación informativa.

Mensaje sugerido:

«La campaña ha finalizado y todas las donaciones están listas para la entrega general. Ya puedes registrar los datos de la persona que recibirá la donación».

La notificación debe:

- Llegar únicamente al recolector principal autorizado.
- Corresponder a la campaña correcta.
- No repetirse innecesariamente cada vez que se actualiza la pantalla.
- Permitir identificar la campaña.
- Llevar al principal a la tarjeta o detalle de la campaña correspondiente.

Utilizar las notificaciones existentes.

No simular una notificación si no existe soporte real. Si depende del backend, documentar la dependencia.

## 6. BOTÓN ENTREGA EN LA TARJETA DE CAMPAÑA

En la pantalla de campañas del recolector principal, cuando se cumplan las condiciones de entrega general, mostrar un botón:

**Entrega**

Este botón debe aparecer junto al botón:

**Detalle**

Ejemplo visual:

<box border radius="lg" padding={3} gap={3}>
  <row align="center" justify="between">
    <text weight="semibold">Campaña Navidad EPN</text>
    <badge color="success">Finalizada</badge>
  </row>
  <text color="secondary" size="sm">Todas las donaciones están listas para la entrega general.</text>
  <row gap={2}>
    <box flex="1">
      <button block variant="outline" color="secondary">Detalle</button>
    </box>
    <box flex="1">
      <button block>Entrega</button>
    </box>
  </row>
</box>

El ejemplo es únicamente una referencia de distribución visual. Mantener los componentes y estilos reales del proyecto.

Reglas:

- El botón Entrega solamente aparece para el recolector principal.
- Debe estar junto al botón Detalle de la campaña.
- Debe habilitarse únicamente cuando la campaña haya finalizado y todas las donaciones estén en «En entrega».
- No mostrarlo en las tarjetas de los secundarios.
- No mostrarlo en cada donación individual.
- No duplicar el botón en distintas secciones.
- No reemplazar el botón Detalle.
- Si las condiciones no se cumplen, conservar la tarjeta normal de la campaña.

## 7. FORMULARIO DE ENTREGA GENERAL

Al presionar el botón Entrega, el recolector principal debe acceder al formulario de registro de la entrega general.

El formulario debe permitir registrar los datos de la persona que recibe la donación.

Revisar los campos que ya existen en el proyecto y conservarlos.

El formulario debe incluir los datos que ya están definidos para la entrega, como:

- Nombres de quien recibe.
- Apellidos de quien recibe.
- Teléfono.
- Cargo o función.
- Descripción de los productos entregados.
- Fecha de entrega.
- Fotografías de evidencia.

No inventar campos nuevos si ya existe una estructura implementada.

La entrega debe estar relacionada con la campaña correspondiente.

Al guardar:

- Validar los campos obligatorios.
- Enviar la información mediante el servicio real existente.
- Mostrar el resultado de la operación.
- Evitar registros duplicados.
- No marcar la entrega como realizada si el guardado falla.
- No cambiar individualmente los estados de las donaciones desde este formulario.
- No permitir que el recolector secundario registre la entrega general.

## 8. DETALLE DE LA ENTREGA

Después de registrar la entrega general, debe existir una forma de consultar su detalle.

El detalle debe permitir visualizar:

- Campaña correspondiente.
- Datos de quien recibe.
- Fecha de entrega.
- Descripción de los productos entregados.
- Fotografías de evidencia.
- Tabla de productos clasificados y cantidades.
- PDF correspondiente a la entrega.

La entrega general debe estar relacionada con la campaña y no repetirse por cada donación.

No mostrar datos de otra campaña ni duplicar cantidades.

## 9. ACTUALIZACIÓN Y CONSISTENCIA

Revisar cómo se actualizan las campañas y donaciones actualmente.

Cuando cambien los estados de las donaciones:

- Actualizar la información de la campaña.
- Comprobar si ya se cumplen las condiciones de entrega general.
- Actualizar la tarjeta del recolector principal.
- Mostrar el botón Entrega cuando corresponda.
- No obligar al usuario a cerrar sesión ni reiniciar la aplicación.
- Utilizar el mecanismo de actualización existente.

Si se utiliza actualización periódica, respetar la implementación actual y evitar solicitudes duplicadas innecesarias.

No mostrar una condición de entrega cumplida si los datos reales todavía no la cumplen.

## 10. SEGURIDAD Y PERMISOS

La interfaz debe respetar los permisos reales.

- Solo el recolector principal puede registrar la entrega general.
- El secundario no puede registrar la entrega general.
- No basta con ocultar el botón: las operaciones deben respetar la autorización del backend.
- No permitir que la interfaz cambie el rol del recolector.
- No permitir que el usuario se identifique como principal modificando datos locales.

Si el backend no proporciona la autorización o información necesaria, documentar exactamente qué falta. No simular la autorización.

## 11. PRUEBAS

Comprobar estos escenarios:

1. El principal puede realizar sus actividades normales.
2. Los secundarios pueden realizar sus actividades normales.
3. Cada recolector puede identificar al principal y a los secundarios asignados.
4. Una campaña activa no habilita la entrega general.
5. Una campaña finalizada con donaciones pendientes no habilita la entrega general.
6. Una campaña finalizada con todas las donaciones en «En entrega» habilita la entrega general.
7. La notificación llega al principal autorizado.
8. El botón Entrega aparece junto a Detalle en la tarjeta de campaña del principal.
9. El botón no aparece para los secundarios.
10. El principal puede registrar los datos de quien recibe la donación.
11. El secundario no puede registrar la entrega general.
12. El detalle de la entrega permite consultar los datos y el PDF.
13. No se duplican registros de entrega.
14. No se alteran los estados individuales de las donaciones.

## 12. INFORME FINAL

Al terminar, indicar:

- Archivos modificados.
- Cómo se diferencian las actividades del principal y los secundarios.
- Cómo se muestra la información de los responsables.
- Cómo se determina que todas las donaciones están en «En entrega».
- Cómo se genera la notificación al principal.
- Cómo se muestra el botón Entrega.
- Cómo se registra la información de quien recibe.
- Pruebas ejecutadas y resultados.
- Limitaciones que dependan del backend.

No modificar funcionalidades ajenas a lo solicitado. No cambiar el flujo de estados existente. No eliminar funcionalidades que ya funcionan.