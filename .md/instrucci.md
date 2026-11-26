# PROMPT PARA COPILOT — CORRECCIONES DEFINITIVAS DEL MÓVIL DONATY-EC

Necesito implementar las siguientes correcciones en el proyecto Flutter de Donaty-EC.

**IMPORTANTE:**
- Trabajar exclusivamente en el proyecto móvil Flutter.
- No modificar el backend ni la aplicación web.
- Revisar primero la implementación existente, modelos, servicios, widgets, rutas y estados.
- Reutilizar los componentes y contratos de API existentes.
- No inventar endpoints, campos, estados ni datos.
- No eliminar funcionalidades que ya funcionan.
- No modificar el flujo de estados de las donaciones.
- No ejecutar `flutter run` ni generar APK.
- Se permite ejecutar `flutter analyze` y pruebas.

## 1. CAMPAÑAS FINALIZADAS: NO OCULTAR LA CAMPAÑA NI SUS DONACIONES

Actualmente, cuando una campaña finaliza, se están ocultando o eliminando visualmente elementos que deben seguir disponibles.

Esto es incorrecto.

### Comportamiento esperado para el donante

Cuando una campaña finaliza:

- La campaña debe seguir apareciendo en la aplicación.
- Debe conservar su imagen de portada.
- Debe conservar su información, descripción, fechas y categorías.
- El donante debe poder ingresar al detalle de la campaña.
- El donante debe poder consultar sus donaciones relacionadas con esa campaña.
- No se deben borrar ni ocultar las donaciones existentes.
- No se debe reemplazar la imagen de la campaña por un mapa.

Al ingresar a una campaña finalizada, mostrar un mensaje informativo:

**«Esta campaña ha finalizado. Ya no se pueden registrar más donaciones.»**

El mensaje es informativo. No debe impedir que el usuario ingrese al detalle de la campaña ni que consulte sus donaciones anteriores.

### Restricción de registro

- Deshabilitar la opción de registrar nuevas donaciones.
- No permitir que se abra el formulario para registrar una nueva donación en esa campaña.
- No ocultar la campaña ni sus donaciones anteriores.
- No cambiar el estado de las donaciones existentes.

## 2. CAMPAÑAS INACTIVAS QUE TIENEN DONACIONES

Una campaña puede estar inactiva y aun así tener donaciones registradas.

En ese caso:

- La campaña debe seguir visible para los usuarios autorizados.
- Debe conservar su imagen e información.
- El usuario debe poder ingresar a la campaña.
- Debe poder consultar las donaciones que ya existen.
- No debe poder registrar nuevas donaciones.
- No deben eliminarse ni ocultarse las donaciones anteriores.

Mostrar un mensaje informativo:

**«Esta campaña está inactiva. No se pueden registrar más donaciones.»**

La campaña no debe desaparecer únicamente por estar inactiva.

## 3. CONSULTA DE DONACIONES EN CAMPAÑAS FINALIZADAS O INACTIVAS

Aunque una campaña esté finalizada o inactiva:

- Los usuarios deben poder consultar las donaciones que les corresponden.
- El donante debe poder consultar sus propias donaciones.
- El recolector debe poder consultar las donaciones que tiene o tuvo asignadas, respetando los permisos existentes.
- El administrador debe poder consultar la información correspondiente.
- No se deben eliminar registros históricos.
- No se deben modificar las asignaciones ni los estados solamente porque la campaña haya finalizado.

La restricción debe aplicarse al registro de nuevas donaciones, no a la consulta de las existentes.

## 4. IMAGEN DE CAMPAÑA Y MAPA EPN

Diferenciar correctamente los elementos:

### Imagen de la campaña

La imagen de portada de la campaña debe conservarse y mostrarse:

- En campañas activas.
- En campañas inactivas.
- En campañas finalizadas.
- En las tarjetas de campañas.
- En el detalle de campaña.

No reemplazar la imagen por el mapa.

### Punto de recolección de la campaña

Cuando se consulte la ubicación del punto de recolección de una campaña:

- Utilizar la imagen estática `epn_mapa`.
- Mostrar el punto correspondiente sobre el plano según la implementación existente.
- No sustituir el plano por un mapa de Flutter.
- No confundir esta ubicación con la ubicación geográfica concreta de una donación.

### Ubicación geográfica de la donación

El mapa de Flutter debe utilizarse para mostrar la ubicación concreta asociada a la donación y su código QR, utilizando las coordenadas reales guardadas.

No mezclar estas tres cosas:
- Imagen de portada.
- Plano estático `epn_mapa`.
- Mapa geográfico de Flutter.

## 5. UBICACIÓN DE RECOLECCIÓN DEL RECOLECTOR

Cuando el recolector registra una donación, la ubicación de recolección corresponde a su ubicación actual.

No debe ser solamente un campo de texto con coordenadas.

Comportamiento esperado:

- Mostrar el mapa de Flutter.
- Obtener la ubicación actual del recolector mediante los permisos existentes.
- Mostrar un marcador.
- Permitir confirmar la ubicación correspondiente.
- Guardar las coordenadas confirmadas.
- No guardar una ubicación inventada.
- No utilizar un texto como sustituto del mapa.

### Mapa bloqueado después de confirmar

Una vez que el recolector confirma el punto:

- El mapa debe quedar centrado en esa ubicación.
- El marcador debe permanecer en el punto confirmado.
- Deshabilitar el desplazamiento del mapa.
- Deshabilitar el zoom manual.
- Deshabilitar gestos que cambien la ubicación.
- No permitir que el usuario cambie accidentalmente las coordenadas.

El mapa debe continuar visible para consultar la ubicación.

Si existe un flujo autorizado para editar la ubicación, el cambio debe realizarse mediante ese flujo y volver a confirmarse antes de guardar.

No permitir que el mapa se mueva libremente después de confirmar el punto.

## 6. CÓDIGO QR: COPIA IMPRESA PARA EL DONANTE Y PARA LA DONACIÓN

Esta funcionalidad todavía no está implementada correctamente.

Necesito que el recolector pueda imprimir una copia del código QR de la donación.

**El QR debe generarse o recuperarse utilizando el código QR existente de la donación. No crear un QR diferente ni duplicar la donación.**

### Condición para mostrar el botón

El botón debe aparecer únicamente en las pantallas del recolector donde la donación cambia o ya se encuentra en el estado:

**«Recolectada»**

Revisar todas las pantallas donde se muestra o actualiza este estado.

- Cuando la donación llegue a «Recolectada», mostrar el botón para imprimir la copia del QR.
- Si la donación todavía no está recolectada, no mostrar el botón.
- Si la donación avanza a «Clasificada» o a un estado posterior, el botón debe dejar de mostrarse.
- No modificar los estados existentes.
- No mostrar este botón en las pantallas del donante ni en las del administrador.
- No crear un botón diferente para cada pantalla si se puede reutilizar el mismo componente.

### Documento para imprimir

Al presionar el botón, generar un PDF de impresión con dos partes en una misma hoja:

**PARTE SUPERIOR: COPIA PARA EL DONANTE**

Debe incluir:
- Logo existente de Donaty-EC.
- Nombre de la campaña.
- Código QR de la donación.
- Datos correspondientes al donante.
- Información necesaria para identificar la donación.

**PARTE INFERIOR: COPIA PARA COLOCAR EN LA DONACIÓN**

Debe incluir:
- El mismo logo de Donaty-EC.
- Nombre de la campaña.
- El mismo código QR de la donación.
- Datos correspondientes a la donación.
- Información necesaria para identificar los productos recibidos.

### Distribución del PDF

- Una sola hoja.
- Dos secciones de tamaño similar, aproximadamente 50 % para cada copia.
- Separación visual clara entre ambas partes.
- La parte superior corresponde al donante.
- La parte inferior corresponde a la donación física.
- Ambas partes deben contener el mismo QR.
- No generar dos códigos QR distintos.
- No generar dos hojas separadas.
- No eliminar esta funcionalidad después de implementarla.

### Logo

Utilizar el logo existente que está dentro de los assets, debajo de la carpeta o recurso identificado como `portada` en el proyecto.

Antes de implementarlo:
- Revisar el nombre real del asset.
- Verificar que esté declarado correctamente en `pubspec.yaml`.
- Reutilizar el logo existente.
- No crear un logo nuevo ni utilizar una imagen de reemplazo.

### Impresión

Al presionar el botón:

- Generar el PDF.
- Abrir el flujo de impresión disponible en Flutter.
- Permitir guardar o compartir el PDF cuando corresponda.
- No obligar al usuario a navegar a una pantalla adicional únicamente para visualizar el PDF.
- Mantener el documento disponible para su impresión.

No eliminar ni modificar esta funcionalidad en futuras correcciones.

## 7. DÍAS DE ATENCIÓN: TODA LA SEMANA

En la configuración de los días de atención de las campañas:

Actualmente aparecen opciones separadas para sábado y domingo.

Cambiar la presentación para que exista una opción:

**«Toda la semana»**

Comportamiento esperado:

- Mostrar la opción «Toda la semana».
- Al seleccionarla, incluir todos los días de atención.
- Evitar que el usuario tenga que marcar sábado y domingo por separado.
- Mantener la compatibilidad con los datos que actualmente utiliza el formulario.
- Revisar cómo se guardan y recuperan los días de atención.
- No cambiar las fechas ni los horarios de atención.
- No modificar el funcionamiento de las campañas que ya tienen días guardados.

Si se selecciona «Toda la semana», la información debe recuperarse correctamente al volver a editar la campaña.

## 8. VALIDACIONES FINALES

Verificar:

1. Una campaña finalizada sigue apareciendo con su imagen.
2. El donante puede ingresar a una campaña finalizada.
3. El mensaje de campaña finalizada aparece correctamente.
4. No se pueden registrar nuevas donaciones en campañas finalizadas.
5. Una campaña inactiva con donaciones sigue siendo visible.
6. El mensaje de campaña inactiva aparece correctamente.
7. Las donaciones anteriores siguen siendo consultables.
8. El mapa de ubicación del recolector aparece en el formulario.
9. La ubicación confirmada no puede moverse accidentalmente.
10. El mapa geográfico aparece en el detalle del QR de la donación.
11. El plano estático `epn_mapa` continúa utilizándose para el punto de campaña.
12. El botón de impresión aparece en el recolector cuando corresponde el estado «Recolectada».
13. El botón desaparece cuando la donación avanza a «Clasificada» o a un estado posterior.
14. El PDF contiene dos copias en una sola hoja.
15. Ambas copias contienen el mismo QR.
16. Se utiliza el logo real de los assets.
17. La opción «Toda la semana» guarda y recupera correctamente los días de atención.

## 9. INFORME FINAL

Al terminar, indicar:

- Archivos modificados.
- Cambios realizados en campañas finalizadas e inactivas.
- Cómo se conservan las imágenes y donaciones anteriores.
- Cómo se implementó el mapa de ubicación del recolector.
- Cómo se bloqueó el mapa después de confirmar.
- Cómo se implementó la impresión del QR.
- Nombre real del asset del logo utilizado.
- Cómo se distribuyeron las dos copias en el PDF.
- Cómo se implementó «Toda la semana».
- Pruebas ejecutadas y resultados.
- Cualquier limitación que dependa del backend.

**No ocultar campañas ni donaciones existentes. No eliminar la impresión del QR. No modificar el flujo de estados. No cambiar funcionalidades ajenas a estos requerimientos.**