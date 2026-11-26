# DONATY-EC — Corrección integral de pantallas y flujo del rol RECOLECTOR en Flutter

Necesito corregir y completar el funcionamiento del rol RECOLECTOR en la aplicación móvil de Donaty-EC.

**IMPORTANTE:**
- Trabajar exclusivamente en el proyecto Flutter móvil.
- NO modificar la aplicación web.
- Revisar primero las pantallas, widgets, modelos, servicios, proveedores, controladores y rutas actuales.
- Mantener la arquitectura y el diseño existente.
- No crear pantallas duplicadas ni modificar funcionalidades que no estén relacionadas.
- No inventar endpoints ni campos.
- Coordinar los cambios con los contratos reales del backend.
- No ejecutar `flutter run` ni construir APK. Se permite `flutter analyze` y las pruebas existentes.

## 1. Campañas y categorías del recolector

Cuando el recolector ingrese a la sección de campañas:

- Mostrar únicamente las campañas a las que está asignado.
- No mostrar campañas en estado borrador.
- Mantener las tarjetas de campañas, no reemplazarlas por tablas.
- Al seleccionar una campaña, mostrar sus categorías.
- Dentro de las categorías debe estar disponible la opción **«Registrar donación»**.

Al ingresar al formulario de registro, recuperar los campos de información del donante que existían anteriormente.

No eliminar ni sustituir los campos existentes de identificación del donante.

El formulario debe permitir registrar:
- Información del donante.
- Categoría.
- Nombre del bien donado.
- Cantidad.
- Campaña correspondiente.

Verificar que los datos enviados coincidan con el contrato real del backend.

## 2. Punto de recolección

En el apartado «Punto de recolección» del recolector debe utilizarse la imagen estática `epn_map` del proyecto.

No sustituirla por OpenStreetMap.

- Mostrar la imagen de EPN.
- Mantener la ubicación del punto de recolección sobre el mapa según la información existente.
- Conservar el diseño y las referencias de edificios.
- No modificar el mapa de otras pantallas.

## 3. Historial de donaciones

En el historial de donaciones del recolector, la información debe presentarse correctamente.

La tabla o tarjeta de historial debe mostrar la imagen correspondiente a la donación.

Conservar los datos actuales de trazabilidad y evitar:
- Imágenes genéricas en lugar de la imagen real.
- Imágenes de otra donación.
- Filas duplicadas.
- Encabezados repetidos.
- Información que no corresponda al recolector.

Mantener el diseño de tarjetas y tablas que ya está definido para cada pantalla, sin convertir toda la sección en una tabla si actualmente utiliza tarjetas.

## 4. Evidencias fotográficas de recolección

Corregir el comportamiento del formulario de recolección.

Actualmente, al adjuntar varias fotografías aparece incorrectamente el mensaje «Debes adjuntar evidencia fotográfica de la recolección». Con una sola fotografía el comportamiento puede ser diferente.

Revisar:
- Selección múltiple de fotografías.
- Lista de archivos seleccionados.
- Conversión a multipart.
- Nombre del campo enviado.
- Servicio que consume el endpoint.
- Respuesta y errores del backend.
- Estado de carga y validación del formulario.

El recolector debe poder adjuntar las fotografías permitidas por el backend.

Mostrar las imágenes seleccionadas antes de enviar.
Permitir quitar una fotografía seleccionada si todavía no se ha enviado.
No mostrar el mensaje de evidencia faltante cuando existen archivos válidos seleccionados.
No avanzar el estado hasta recibir confirmación de que el backend guardó correctamente las evidencias.

No solucionar el problema limitando arbitrariamente el número de fotografías.

## 5. Clasificación: abrir un modal con tabla

Al entrar en la clasificación de una donación, debe abrirse un modal para registrar los productos recibidos.

No utilizar un formulario desordenado ni colocar todos los campos directamente en la pantalla principal.

El modal debe contener una tabla editable con estas columnas:

| Categoría | Producto | Nombre del bien donado | Cantidad |
|---|---|---|---|
| Enlatados | Atún | Atún en agua | 10 |
| Bebidas | Agua | Botella de agua | 5 |

La tabla es ilustrativa; los datos reales deben provenir de la donación y de lo que registre el recolector.

### Funcionamiento
- Permitir agregar filas con «Agregar producto».
- Permitir registrar varios productos.
- Permitir editar y eliminar filas antes de guardar.
- Validar que los campos obligatorios estén completos.
- Validar que las cantidades sean válidas.
- Guardar la clasificación asociada a la donación.
- Evitar duplicar registros al volver a abrir el modal.
- Mostrar los productos guardados cuando se consulte nuevamente la donación.

El nombre del bien donado debe conservar el nombre del producto que fue registrado originalmente en la donación, cuando corresponda. No confundirlo con la categoría ni con el tipo de producto.

La información clasificada debe quedar disponible para utilizarse en el detalle de la entrega general de la campaña.

## 6. Seguimiento y permisos de recolectores

Respetar la diferencia entre recolector principal y recolectores secundarios.

Tanto el principal como los secundarios pueden realizar las tareas que les corresponden durante la recolección y clasificación.

Sin embargo:

- Los recolectores secundarios no deben tener el botón de registro de entrega general.
- El recolector principal tampoco debe ver ese botón anticipadamente.
- Mientras la campaña siga activa, no debe aparecer.
- Mientras exista alguna donación que no esté en `en_entrega`, tampoco debe aparecer.
- No mostrar el botón en el detalle individual de cada donación.

La disponibilidad debe depender de la información real que devuelve el backend, no de condiciones inventadas en Flutter.

## 7. Entrega general desde la tarjeta de campaña

Cuando se cumplan ambas condiciones:
1. La campaña haya finalizado.
2. Todas las donaciones de la campaña estén en estado `en_entrega`.

Al recolector principal debe aparecerle un botón **«Registrar entrega»** dentro de la tarjeta de la campaña.

Ese botón abre el formulario de entrega general.

El formulario debe permitir registrar:
- Nombres y apellidos de los responsables.
- Teléfono.
- Cargo o función.
- Descripción de los bienes entregados.
- Fecha de entrega.
- Fotografías de evidencia.

La descripción de los bienes debe mostrar la información que se ingresó en la clasificación:

- Categoría.
- Producto.
- Nombre del bien donado.
- Cantidad.

No volver a pedir al recolector que escriba manualmente los productos si ya se encuentran registrados en la clasificación. Mostrar los datos agrupados o detallados de manera clara para que pueda completar el registro de entrega.

El botón debe aparecer solamente al principal y solo cuando el backend confirme que se cumplen las condiciones.

Al guardar:
- Enviar la información al endpoint real del backend.
- Mostrar confirmación cuando el registro haya sido guardado.
- Evitar envíos duplicados.
- Actualizar la tarjeta de la campaña.
- No mostrar nuevamente el botón si la entrega ya fue registrada.

## 8. Detalle de donación: QR e impresión

Actualmente, en el detalle de donación del recolector no aparece el QR ni el botón de impresión.

Corregirlo.

Mostrar:
- Código de identificación de la donación.
- QR existente correspondiente a esa donación.
- Datos de la donación.
- Información del donante.
- Campaña.
- Categoría.
- Nombre del bien donado.
- Cantidad.
- Estado actual.

### Botón «Imprimir QR»

Mostrarlo únicamente cuando el estado de la donación sea `recolectada`.

Al pulsarlo:
1. Generar un PDF temporal en formato A5.
2. Colocar el nombre y logotipo de DONATY-EC.
3. Título «COMPROBANTE DE DONACIÓN».
4. Nombre de la Escuela Politécnica Nacional.
5. Estado de la donación.
6. Código de identificación.
7. QR existente, grande y centrado.
8. Nombre de la campaña.
9. Tipo de donación.
10. Nombre del donante.
11. Fecha de registro.
12. Fecha de recolección.
13. Nombre del recolector.
14. Pie de página «Comprobante generado por la plataforma Donaty-EC».

Al pulsar el botón, abrir directamente la opción de impresión o guardado del PDF.

No agregar una pantalla intermedia «Ver PDF».

No generar un QR nuevo ni modificar el existente.

Cuando la donación pase a `clasificada` o a un estado posterior, ocultar o deshabilitar el botón de impresión.

No afectar la lectura QR de los demás roles.

## 9. Actualización de datos y presentación

- Actualizar los estados después de cada operación exitosa.
- Evitar que el recolector tenga que salir y volver a entrar para ver los cambios.
- Mantener la sesión y la navegación actual.
- Mostrar errores reales y comprensibles.
- No mostrar mensajes técnicos como «backend».
- Utilizar indicadores de carga mientras se realizan operaciones.
- Evitar formularios que se desplacen de forma desordenada.
- Mantener consistencia visual con las tarjetas actuales.

## 10. Validación final

Probar los siguientes escenarios:

1. Recolector entra a sus campañas y no ve borradores.
2. Entra a una campaña y registra una donación con información del donante.
3. Consulta el punto de recolección y visualiza `epn_map`.
4. Consulta el historial y ve la imagen correcta de cada donación.
5. Adjunta una fotografía y registra la recolección.
6. Adjunta varias fotografías y registra la recolección sin errores.
7. Abre clasificación y registra varios productos en la tabla del modal.
8. Consulta nuevamente la donación y verifica que la clasificación persista.
9. El recolector secundario no puede registrar la entrega general.
10. El recolector principal no ve el botón mientras la campaña esté activa.
11. El principal tampoco ve el botón mientras existan donaciones fuera de `en_entrega`.
12. Cuando la campaña finaliza y todas las donaciones están en `en_entrega`, aparece «Registrar entrega» en la tarjeta de campaña del principal.
13. El principal registra la entrega general y los productos clasificados aparecen en su descripción.
14. El detalle de la donación muestra el QR existente.
15. El botón «Imprimir QR» genera el comprobante A5 y permite imprimirlo o guardarlo.
16. Al pasar a `clasificada`, el botón de impresión deja de estar disponible.

### Entrega
Al finalizar, informar:
- Archivos modificados.
- Pantallas corregidas.
- Servicios y modelos modificados.
- Dependencias agregadas, si las hubiera.
- Problemas encontrados.
- Pruebas ejecutadas.
- Diferencias de contrato detectadas con backend.

No ejecutar `flutter run` ni generar APK.
No modificar la aplicación web.
No realizar cambios ajenos a los requerimientos indicados.
Método	Ruta añadida
GET	/api/campanas/historial
GET	/api/campanas/:id/historial-recolector
GET	/api/campanas/:campaignId/entrega-general/estado
POST	/api/campanas/:campaignId/entrega-general
POST	/api/campanas/:campanaId/entrega
DELETE	/api/campanas/:campaignId/recolectores/:collectorId
GET	/api/donacion/:id