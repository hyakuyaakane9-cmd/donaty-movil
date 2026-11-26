# CORRECCIÓN ESTRICTA DEL FRONTEND FLUTTER – ADMINISTRADOR, GESTIÓN E HISTORIAL

Necesito corregir la interfaz del administrador de Donaty-EC.

Hay errores que ya he solicitado corregir varias veces y siguen apareciendo. Esta vez debes inspeccionar la navegación, pantallas, widgets, BLoC, repositorios y servicios existentes antes de modificar nada.

**No quiero que inventes otra pantalla, cambies el diseño de otras secciones ni elimines filtros existentes. Implementa exactamente la siguiente estructura.**

## 1. UBICACIÓN DEL HISTORIAL

Actualmente aparece una pantalla de historial dentro del Home del administrador.

Eso está mal.

Quiero que:

- Elimines el acceso al historial del Home del administrador.
- El historial debe estar dentro de la sección Gestión.
- En Gestión debe existir el apartado Historial.
- No debe quedar una segunda pantalla de historial en el Home.
- No dupliques encabezados ni accesos.
- Conserva las demás funcionalidades del Home y de Gestión que no estén relacionadas con este cambio.

La navegación debe quedar así:

**Administrador**
- Home.
- Gestión.
  - Usuarios.
  - Campañas.
  - Historial.

El historial pertenece exclusivamente a Gestión.

## 2. PRIMERA PANTALLA: HISTORIAL DE ASIGNACIONES

Al entrar en Gestión > Historial debe aparecer una tabla con este formato y orden exacto:

| Nombre del recolector | Campaña | Fecha y hora de asignación | Acción |
|---|---|---|---|
| Nombre del recolector | Nombre de la campaña | Fecha y hora real | Ver detalles |

Requisitos:

- El nombre debe corresponder al recolector asignado.
- La campaña debe ser aquella a la que fue asignado.
- La fecha y hora deben ser las del momento real de la asignación.
- El botón debe llamarse **Ver detalles**.
- No reemplaces la fecha de asignación por la fecha de creación de la campaña.
- No agregues columnas que no he solicitado.
- Mantén la tabla dentro de una tarjeta blanca, siguiendo el estilo visual que ya utiliza el administrador.
- Cuida el ancho de las columnas y evita que el contenido se desborde.

Si un recolector participa en más de una campaña, sus asignaciones deben aparecer como registros independientes.

## 3. SEGUNDA PANTALLA: DETALLE DE LA ASIGNACIÓN

Al presionar **Ver detalles**, debe abrirse una pantalla de detalle correspondiente a la asignación seleccionada.

Esta pantalla debe tener:

### Barra de búsqueda

Debe permitir buscar por texto, especialmente por el nombre del donante y el nombre de la donación.

### Filtros

Debe tener dos filtros visibles:

- Categoría.
- Fecha de la donación.

El filtro de fecha debe permitir seleccionar el criterio o rango que soporte el backend. No inventes opciones que el servicio no admita.

La búsqueda y los filtros deben funcionar juntos, no deben sobrescribirse entre sí.

### Tabla de donaciones

Debe tener exactamente estas columnas y en este orden:

| Nombre del donante | Categoría | Nombre de la donación | Fecha de la donación | Acción |
|---|---|---|---|---|
| Nombre real | Categoría real | Nombre real | Fecha real | Ver donación |

Requisitos:

- Mostrar únicamente las donaciones relacionadas con la campaña y asignación seleccionadas.
- No mostrar donaciones de otros recolectores.
- No mostrar donaciones de otras campañas.
- No utilizar registros estáticos o datos de ejemplo.
- El botón de acción debe llamarse **Ver donación**.
- La tabla debe estar dentro de una tarjeta blanca.
- Mantén los encabezados visibles y las columnas correctamente distribuidas.
- Debe existir un estado de carga, estado vacío y manejo de errores.

## 4. DETALLE DE LA DONACIÓN

Al presionar **Ver donación**, debe abrirse la ventana o pantalla de detalle de la donación seleccionada.

Debe reutilizar el detalle existente de donaciones, siempre que sea compatible.

Debe mostrar la información real de esa donación, sin sustituirla por otra ni abrir el detalle de la campaña completa.

No agregues información que no corresponda a esa donación.

## 5. CORRECCIÓN DE LA CREACIÓN DE CAMPAÑAS

También debes revisar la interfaz de creación y edición de campañas.

Actualmente puedo indicar que un punto necesita dos recolectores y seleccionar un recolector principal, pero al enviar la información aparece un mensaje de que faltan dos recolectores.

La lógica correcta es:

- Si se necesitan dos recolectores y ya seleccioné uno como principal, falta solamente uno secundario.
- Si se necesitan tres y ya seleccioné uno como principal, faltan dos secundarios.
- El principal cuenta como parte de la cantidad requerida.
- No dupliques al principal en la lista de secundarios.
- Cada punto debe gestionar sus propios recolectores.

El horario se configura en la campaña. Los puntos deben utilizar ese horario, sin pedir al administrador que vuelva a introducirlo para cada punto.

No hagas una validación distinta en Flutter que contradiga al backend. Utiliza el contrato real de la API.

## 6. DISEÑO Y COMPORTAMIENTO

- Mantén la identidad visual actual del administrador.
- Las tablas deben estar dentro de tarjetas blancas.
- No conviertas las tablas en listas o tarjetas si esta solicitud pide tablas.
- No elimines la barra de búsqueda.
- No elimines filtros.
- No cambies los nombres de las columnas.
- No agregues botones innecesarios.
- No dupliques pantallas.
- Mantén navegación coherente y botón para regresar.
- No modifiques pantallas de donante ni recolector.

## 7. CONEXIÓN CON BACKEND

Antes de implementar, revisa los endpoints y contratos reales del backend.

- No inventes rutas.
- No inventes parámetros.
- No supongas nombres de campos.
- No uses datos locales ficticios para simular resultados.
- Conecta la búsqueda y los filtros con los parámetros que realmente soporte la API.
- Si el backend todavía no entrega un dato necesario, informa qué falta; no lo reemplaces con información falsa.
- Respeta los patrones existentes de BLoC, repositorios, casos de uso y servicios.

## 8. PRUEBAS Y VERIFICACIÓN VISUAL

Comprueba:

1. El Home ya no muestra el historial.
2. Gestión contiene el apartado Historial.
3. La primera tabla presenta las cuatro columnas solicitadas.
4. Ver detalles abre la asignación correcta.
5. La segunda pantalla presenta la barra de búsqueda.
6. Se muestran los filtros de categoría y fecha.
7. La segunda tabla presenta las cinco columnas solicitadas.
8. La búsqueda funciona.
9. Los filtros funcionan individualmente y combinados.
10. Ver donación abre el detalle correcto.
11. La cantidad de recolectores se valida contando al principal.
12. El horario de los puntos se hereda de la campaña.
13. No se rompieron las demás pantallas de Gestión.

Ejecuta `flutter analyze` y las pruebas disponibles. Si puedes ejecutar la aplicación, verifica visualmente ambas pantallas y la navegación.

## 9. INFORME FINAL

Indica:

- Archivos modificados.
- Pantallas modificadas.
- Cómo quedó la navegación.
- Capturas o descripción verificable del resultado visual.
- Endpoints y parámetros utilizados.
- Cómo funcionan búsqueda y filtros.
- Resultado real de `flutter analyze`.
- Resultado real de las pruebas.
- Errores pendientes.

**IMPORTANTE:** No me entregues únicamente una explicación ni una propuesta. Realiza los cambios. No marques como terminado si la tabla sigue teniendo columnas incorrectas, si el historial sigue en Home o si los filtros no funcionan.