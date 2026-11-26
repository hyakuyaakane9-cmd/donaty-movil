Necesito adaptar el registro e inicio de sesión de Donaty-EC para permitir que una misma persona tenga dos cuentas independientes con el mismo correo electrónico, pero con roles diferentes.

Ejemplo:
- Cuenta de RECOLECTOR: usuario@epn.edu.ec.
- Cuenta de DONANTE: usuario@epn.edu.ec.

**REGISTRO:**

1. Revisar las validaciones locales del correo electrónico.
2. No bloquear el registro únicamente porque el correo ya fue utilizado.
3. Permitir enviar el registro al backend cuando el correo exista con otro rol.
4. Mantener la validación para impedir duplicados del mismo correo y rol, mostrando el mensaje correspondiente del backend.
5. No modificar la estructura visual actual innecesariamente.

**INICIO DE SESIÓN:**

1. Permitir seleccionar el rol con el que se desea iniciar sesión: DONANTE o RECOLECTOR.
2. Enviar al backend el correo, contraseña y rol seleccionado.
3. Recibir y almacenar la sesión correspondiente a la cuenta seleccionada.
4. Mantener independientes los datos de sesión de ambas cuentas.
5. No mezclar perfiles, historiales ni permisos.
6. Garantizar que el cierre de sesión y el cambio de cuenta no reutilicen información de la cuenta anterior.

**IMPORTANTE:**
- Adaptarse al contrato real de los endpoints del backend.
- No inventar parámetros ni endpoints.
- No modificar funcionalidades que no estén relacionadas.
- Revisar los servicios de autenticación, modelos, validaciones y almacenamiento de sesión.
- No ejecutar flutter run ni generar APK.

Al finalizar, indicar los archivos modificados y las pruebas realizadas.
# DONATY-EC — HISTORIAL DE ADMINISTRADOR (FLUTTER)

## OBJETIVO

Implementar en Flutter el nuevo apartado de HISTORIAL del administrador para consultar recolectores, donantes, campañas asociadas y donaciones.

El trabajo debe limitarse al módulo de historial del administrador.

Antes de modificar, inspeccionar:
- Pantallas actuales de historial.
- Servicios HTTP.
- Modelos de usuarios.
- Modelos de campañas.
- Modelos de donaciones.
- Componentes reutilizables.
- Sistema actual de navegación.
- Estilos visuales existentes.

No modificar pantallas ajenas a esta funcionalidad.

## 1. ESTRUCTURA PRINCIPAL

Dentro del apartado HISTORIAL del administrador incorporar dos opciones:

1. RECOLECTORES.
2. DONANTES.

Se puede utilizar pestañas o botones de navegación, respetando el diseño actual de Donaty-EC.

Cada opción debe cargar su propio listado y sus propios filtros.

No mezclar recolectores con donantes en una sola tabla.

## 2. VISTA DE RECOLECTORES

Mostrar una tabla con:

- Nombre completo.
- Correo electrónico.
- Facultad o carrera.
- Campañas asociadas.
- Donaciones asignadas.
- Donaciones recolectadas.
- Estado de cuenta.
- Acción DETALLE.

Incorporar barra de búsqueda por nombre, apellido y correo.

Incorporar filtros:
- Campaña.
- Período académico.
- Estado de cuenta.
- Rol desempeñado.
- Fechas de participación.

Al pulsar DETALLE, abrir una vista específica del recolector.

### Detalle del recolector

Mostrar:

**Datos del recolector**
- Nombre completo.
- Correo.
- Información académica.
- Estado de cuenta.

**Campañas asociadas**

Mostrar las campañas en las que ha participado, tanto actuales como históricas.

Cada campaña debe mostrar:
- Nombre.
- Período académico.
- Fecha de participación.
- Rol: principal o secundario.
- Estado de participación.
- Cantidad de donaciones gestionadas.

Al seleccionar una campaña, mostrar las donaciones correspondientes a la participación del recolector.

No mostrar como gestionadas donaciones que únicamente estuvieron asignadas pero que el recolector no llegó a gestionar.

## 3. VISTA DE DONANTES

Mostrar una tabla con:

- Nombre completo.
- Correo electrónico.
- Facultad o carrera.
- Campañas asociadas.
- Total de donaciones.
- Última donación.
- Acción DETALLE.

Incorporar una barra de búsqueda visible por:
- Nombre.
- Apellido.
- Correo electrónico.

Filtros:
- Campaña.
- Período académico.
- Tipo de donación.
- Estado de donación.
- Rango de fechas.

Los filtros deben poder combinarse y limpiarse.

### Detalle del donante

Al seleccionar un donante, abrir una vista con:

**Información personal**
- Nombre completo.
- Correo.
- Información académica disponible.

**Campañas asociadas**

Mostrar únicamente las campañas en las que el donante tenga al menos una donación registrada.

Cada campaña debe presentarse en una tarjeta o bloque con:
- Nombre de campaña.
- Período académico.
- Fecha de participación.
- Cantidad de donaciones.
- Estado de participación, si existe.

Al seleccionar una campaña, navegar al listado de donaciones de ese donante dentro de esa campaña.

## 4. TARJETAS DE DONACIONES

Las donaciones deben mostrarse mediante TARJETAS, no mediante tablas.

Cada tarjeta debe incluir:

- Código de donación.
- Tipo de donación.
- Descripción.
- Fecha de registro.
- Estado actual.
- Punto de recolección, cuando corresponda.
- Recolector asignado, cuando corresponda.

Incluir acción VER DETALLE.

### Detalle de donación

Mostrar:
- Información general.
- Datos de la campaña.
- Datos del donante.
- Datos del recolector.
- Productos y cantidades, si es una donación física.
- Información de entrega, si existe.
- Trazabilidad de estados.

### Trazabilidad visual

Representar los cambios de estado mediante una línea de tiempo.

Cada movimiento debe mostrar:
- Estado.
- Fecha y hora.
- Responsable.
- Observación, cuando exista.

Consumir los datos reales del backend. No generar estados ficticios ni completar fechas inexistentes.

## 5. BÚSQUEDA Y FILTROS

La búsqueda debe consultar el backend.

No descargar toda la base de datos para filtrar localmente.

Implementar:
- Búsqueda con retraso controlado para evitar peticiones excesivas.
- Filtros combinables.
- Botón para limpiar filtros.
- Paginación.
- Ordenamiento cuando esté disponible.
- Conservación de filtros al navegar dentro de una misma consulta, cuando corresponda.

Evitar realizar peticiones duplicadas por cada reconstrucción del widget.

## 6. DISEÑO VISUAL

Mantener la identidad visual actual de Donaty-EC.

Requisitos:
- Encabezados de tablas azules.
- Tablas para listados de recolectores y donantes.
- Tarjetas para campañas y donaciones.
- Barra de búsqueda claramente visible.
- Filtros ordenados.
- Botones de detalle consistentes.
- Indicadores de carga.
- Mensajes de error comprensibles.
- Estados vacíos cuando no existan registros.
- Diseño adaptable a diferentes tamaños de pantalla.

No rediseñar todo el módulo administrativo.

Reutilizar componentes existentes siempre que sea posible.

## 7. NAVEGACIÓN

La navegación esperada es:

HISTORIAL
│
├── RECOLECTORES
│   ├── Tabla de recolectores
│   └── Detalle del recolector
│       ├── Datos personales
│       ├── Campañas asociadas
│       └── Donaciones gestionadas
│
└── DONANTES
    ├── Tabla de donantes
    └── Detalle del donante
        ├── Datos personales
        └── Campañas asociadas
            └── Donaciones
                └── Detalle y trazabilidad

Implementar navegación de regreso sin perder innecesariamente los filtros y la página seleccionada.

## 8. INTEGRACIÓN CON BACKEND

Utilizar exclusivamente los endpoints y contratos entregados por el backend.

Revisar:
- Rutas.
- Parámetros.
- Respuestas JSON.
- Paginación.
- Filtros.
- Manejo de errores.

Crear o adaptar los servicios y modelos necesarios.

No inventar endpoints ni propiedades JSON.

No utilizar información de prueba en producción.

Si algún endpoint no está disponible, informar qué operación falta en lugar de simular resultados.

## 9. PRUEBAS

Comprobar:
- Navegación entre recolectores y donantes.
- Carga de tablas.
- Búsqueda.
- Filtros combinados.
- Paginación.
- Detalle de usuarios.
- Campañas asociadas.
- Tarjetas de donaciones.
- Trazabilidad.
- Estados vacíos.
- Manejo de errores del servidor.
- Correcta actualización de datos.

## 10. RESTRICCIONES

- Trabajar exclusivamente en FLUTTER.
- No modificar backend.
- No modificar frontend web.
- No alterar autenticación.
- No cambiar roles ni permisos.
- No modificar el flujo de donaciones.
- No eliminar funcionalidades existentes.
- No ejecutar flutter run.
- No generar APK.
- No realizar compilaciones innecesarias.

Se permite ejecutar análisis estático y pruebas específicas relacionadas con los archivos modificados.

## ENTREGA

Informar:
1. Archivos modificados.
2. Pantallas creadas o modificadas.
3. Servicios y modelos utilizados.
4. Endpoints consumidos.
5. Pruebas ejecutadas.
6. Funcionalidades pendientes por falta de endpoints.

El resultado debe integrarse con la arquitectura actual de Donaty-EC sin afectar los demás módulos.
# DONATY-EC — SESIÓN PERSISTENTE, MODO OFFLINE Y SINCRONIZACIÓN AUTOMÁTICA (FLUTTER)

## OBJETIVO GENERAL

Implementar en la aplicación móvil Donaty-EC un sistema de sesión persistente y funcionamiento offline-first.

La aplicación debe mantener la sesión aunque el usuario cierre la aplicación, siempre que no hayan transcurrido 30 minutos de inactividad.

Además, debe permitir continuar utilizando las funcionalidades compatibles sin conexión a internet, guardando localmente los datos y sincronizando las operaciones pendientes cuando vuelva la conexión.

IMPORTANTE:
Primero inspeccionar la arquitectura actual de autenticación, almacenamiento, navegación, servicios HTTP y persistencia local.

No reemplazar componentes que ya funcionen correctamente.

## 1. SESIÓN PERSISTENTE

Implementar una sesión persistente que almacene de forma segura:

- Token de autenticación.
- ID del usuario.
- Rol activo.
- Datos mínimos del usuario necesarios para recuperar la sesión.
- Fecha y hora de última actividad.
- Fecha y hora de expiración por inactividad.

Utilizar el almacenamiento seguro disponible en el proyecto o integrar uno compatible si no existe.

No almacenar contraseñas en texto plano.

### Comportamiento requerido

A. Cuando el usuario inicia sesión:
- Guardar la sesión de forma persistente.
- Guardar el token.
- Registrar la última actividad.
- Dirigirlo a su pantalla principal según su rol.

B. Cuando el usuario cierra la aplicación:
- No cerrar sesión automáticamente.
- Conservar los datos de autenticación.
- Recuperar la sesión al abrir nuevamente la aplicación.
- Comprobar cuánto tiempo ha transcurrido desde la última interacción.

C. Cuando el usuario vuelve a abrir la aplicación:
- Si han transcurrido menos de 30 minutos de inactividad, permitir el acceso sin solicitar nuevamente sus credenciales.
- Si han transcurrido 30 minutos o más, cerrar la sesión y solicitar autenticación.
- Si no existe conexión, permitir recuperar el acceso local cuando la sesión no haya vencido.

D. Si el usuario cierra sesión manualmente:
- Eliminar las credenciales locales de la sesión.
- Limpiar los datos temporales de autenticación.
- No eliminar operaciones pendientes de sincronización.
- Asociar esas operaciones a la cuenta que las creó para evitar que se mezclen con otra cuenta.

## 2. CONTROL DE INACTIVIDAD DE 30 MINUTOS

Implementar un controlador centralizado de inactividad.

La inactividad debe medirse desde la última interacción real del usuario.

Considerar:
- Toques en pantalla.
- Pulsaciones.
- Acciones de navegación.
- Interacciones con formularios.
- Acciones relevantes dentro de la aplicación.

Cada interacción válida debe actualizar la última actividad.

No actualizar el tiempo por:
- Peticiones HTTP automáticas.
- Actualizaciones de datos en segundo plano.
- Reconstrucciones de widgets.
- Sincronizaciones automáticas.

### Reglas

- Límite: 30 minutos.
- Al llegar al límite, cerrar la sesión.
- El temporizador debe funcionar aunque la aplicación pase a segundo plano.
- Al regresar de segundo plano, calcular el tiempo real transcurrido.
- No depender exclusivamente de un Timer que desaparezca cuando se cierra la aplicación.
- Persistir la fecha de última actividad para comprobarla al reiniciar.

Evitar que varias pantallas creen temporizadores independientes.

Debe existir un único controlador global de sesión.

## 3. FUNCIONAMIENTO SIN INTERNET

Implementar arquitectura offline-first.

La aplicación no debe expulsar al usuario ni redirigirlo al login simplemente porque perdió internet.

### Lectura de datos

Cuando exista conexión:
- Consultar el backend.
- Actualizar la base de datos local.
- Mostrar los datos actualizados.

Cuando no exista conexión:
- Consultar la base de datos local.
- Mostrar los últimos datos descargados.
- Permitir navegar por las pantallas cuyos datos estén disponibles.
- Mostrar un indicador de que se está trabajando sin conexión.

La interfaz debe funcionar con datos locales y no depender directamente de respuestas HTTP para renderizar cada pantalla.

## 4. REGISTRO DE OPERACIONES SIN CONEXIÓN

Cuando el usuario realice una operación sin internet:

1. Validar localmente los campos obligatorios.
2. Guardar la información en la base de datos local.
3. Generar un identificador único local para la operación.
4. Marcar el registro como PENDIENTE DE SINCRONIZACIÓN.
5. Mostrar el resultado localmente.
6. Incorporarlo a la cola de sincronización.

No perder la información al cerrar la aplicación o reiniciar el dispositivo.

Considerar las operaciones de:
- Registro de donaciones.
- Edición de información permitida.
- Actualizaciones permitidas según el rol.
- Registro de puntos de recolección.
- Información de clasificación.
- Evidencias fotográficas.
- Otras operaciones que actualmente permitan los módulos existentes.

No permitir operaciones offline que requieran validaciones críticas del servidor y que no puedan garantizarse localmente. En esos casos, conservar un borrador pendiente de validación.

## 5. COLA DE SINCRONIZACIÓN

Crear o adaptar un servicio centralizado de sincronización.

Cada operación pendiente debe almacenar:

- ID local de operación.
- ID de usuario que la creó.
- Rol que la creó.
- Tipo de operación.
- Endpoint o acción correspondiente.
- Datos necesarios.
- Fecha de creación.
- Estado de sincronización.
- Número de intentos.
- Mensaje del último error.

Estados:
- PENDIENTE.
- ENVIANDO.
- SINCRONIZADO.
- ERROR.
- REQUIERE VALIDACIÓN.

### Sincronización automática

Cuando se recupere internet:

1. Detectar conectividad.
2. Consultar las operaciones pendientes.
3. Procesarlas en un orden que respete sus dependencias.
4. Enviar los datos al backend.
5. Esperar la confirmación del servidor.
6. Marcar como sincronizado únicamente cuando exista confirmación.
7. Actualizar el registro local con el identificador definitivo del servidor.
8. Mantener los registros que hayan fallado para reintentar posteriormente.

No borrar operaciones pendientes cuando una petición falle.

Evitar duplicar registros si una petición se envía varias veces.

Implementar reintentos controlados y evitar ciclos de peticiones continuos.

## 6. SINCRONIZACIÓN DE EVIDENCIAS

Las fotografías y archivos deben mantenerse localmente hasta confirmar su recepción por el backend.

Considerar:
- Ruta local del archivo.
- Identificador de la operación relacionada.
- Estado de carga.
- Reintentos.
- Confirmación de recepción.

No eliminar archivos locales pendientes antes de recibir confirmación del servidor.

No volver a cargar archivos que ya fueron sincronizados correctamente.

## 7. INDICADORES VISUALES

Incorporar un indicador global de conexión:

- CONECTADO.
- SIN CONEXIÓN.
- SINCRONIZANDO.
- CAMBIOS PENDIENTES.
- ERROR DE SINCRONIZACIÓN.

Mostrar también:
- Cantidad de operaciones pendientes.
- Última sincronización exitosa.
- Mensaje cuando se complete una sincronización.

Mantener el diseño visual existente.

No mostrar errores técnicos al usuario.

## 8. RECUPERACIÓN DE SESIÓN OFFLINE

Si el usuario abre la aplicación sin internet:

- Recuperar la sesión local si no ha superado los 30 minutos de inactividad.
- Recuperar su ID y rol.
- Mostrar las pantallas correspondientes.
- Utilizar los datos locales.
- Permitir las operaciones offline compatibles.

IMPORTANTE:

Distinguir entre autenticación local y autorización del backend.

Si el token del servidor expira mientras el usuario está offline, conservar las operaciones pendientes, pero no asumir que el servidor aceptará las peticiones.

Cuando se recupere la conexión, renovar o validar la autenticación según el mecanismo real del backend antes de enviar operaciones.

Si requiere volver a autenticarse, conservar los datos pendientes y asociarlos a su cuenta original.

## 9. CONFLICTOS Y SEGURIDAD

- No sobrescribir datos del servidor sin revisar conflictos.
- No duplicar donaciones.
- No duplicar evidencias.
- Mantener la asociación correcta entre usuario, campaña y donación.
- No permitir que una cuenta envíe operaciones de otra.
- No permitir que el modo offline otorgue permisos adicionales.
- Mantener las restricciones de cada rol.
- No modificar las reglas del backend desde Flutter.

## 10. PRUEBAS

Verificar:

1. Iniciar sesión y cerrar completamente la aplicación.
2. Abrir nuevamente antes de 30 minutos.
3. Comprobar que continúa dentro.
4. Simular 30 minutos de inactividad.
5. Abrir nuevamente y comprobar que solicita autenticación.
6. Perder internet mientras utiliza la aplicación.
7. Navegar utilizando datos locales.
8. Registrar una operación sin internet.
9. Cerrar la aplicación.
10. Abrirla nuevamente sin internet.
11. Comprobar que la operación sigue guardada.
12. Recuperar internet.
13. Comprobar la sincronización automática.
14. Comprobar que no existen registros duplicados.
15. Comprobar que las evidencias se conservan hasta su sincronización.
16. Comprobar que las operaciones pendientes no desaparecen al cerrar sesión.

## 11. RESTRICCIONES

- Trabajar exclusivamente en Flutter.
- No modificar el backend.
- No modificar el frontend web.
- No alterar los flujos actuales de autenticación.
- Reutilizar local_auth si ya está implementado.
- No guardar contraseñas en texto plano.
- No eliminar funcionalidades.
- No ejecutar flutter run.
- No generar APK.
- No realizar compilaciones innecesarias.

Se permite ejecutar análisis estático y pruebas unitarias específicas.

## ENTREGA

Informar:
- Archivos modificados.
- Dependencias utilizadas o añadidas.
- Sistema de almacenamiento local implementado.
- Controlador de inactividad.
- Funcionamiento de la cola de sincronización.
- Endpoints que necesitan soporte adicional del backend.
- Pruebas realizadas y resultados.

Voy a leer `instruccion_log.md` y comprobar el estado del repositorio para aplicar solo esos cambios.

Read 
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/instruccion_log.md"
}

Ran terminal command: git status --short

Search for `idempotencyKey|idempotencia|Idempotency|offline|sync`

Read 
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/routers/donacion_routes.js"
}

Read , lines 1 to 120
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/models/Donacion.js",
  "view_range": [
    1,
    120
  ]
}

Read , lines 240 to 365
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/models/Donacion.js",
  "view_range": [
    240,
    365
  ]
}

Search for `const (registrar|crear|cambiarEstado|confirmar|solicitar|.*Evidencia|.*Devolu...`

Read 
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/middlewares/JWT.js"
}

Search for `refresh.*Session|verificarRefreshToken|refreshToken|expiresIn`

Read , lines 230 to 455
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/donacion_controller.js",
  "view_range": [
    230,
    455
  ]
}

Read , lines 450 to 650
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/donacion_controller.js",
  "view_range": [
    450,
    650
  ]
}

Read , lines 980 to 1085
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/donacion_controller.js",
  "view_range": [
    980,
    1085
  ]
}

Read , lines 1085 to 1485
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/donacion_controller.js",
  "view_range": [
    1085,
    1485
  ]
}

Read , lines 1480 to 1935
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/donacion_controller.js",
  "view_range": [
    1480,
    1935
  ]
}

Read 
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/donacion_evidencia_controller.js"
}

Read , lines 1 to 110
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/models/Campana.js",
  "view_range": [
    1,
    110
  ]
}

Read 
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/test/donationReturnMultipart.test.js"
}

Read , lines 480 to 520
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/donante_controller.js",
  "view_range": [
    480,
    520
  ]
}

Read , lines 320 to 365
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/recolector_controller.js",
  "view_range": [
    320,
    365
  ]
}

Read , lines 1 to 120
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/entrega_campana_controller.js",
  "view_range": [
    1,
    120
  ]
}

Read , lines 1 to 105
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/routers/campana_routes.js",
  "view_range": [
    1,
    105
  ]
}

Search for `mongoose\.connect|autoIndex|bufferCommands`

Read , lines 1 to 200
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/test/donationCaptureEvidence.test.js",
  "view_range": [
    1,
    200
  ]
}

Read 
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/middlewares/requireRole.js"
}

Read , lines 1130 to 1365
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/donacion_controller.js",
  "view_range": [
    1130,
    1365
  ]
}

Read , lines 1340 to 1485
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/donacion_controller.js",
  "view_range": [
    1340,
    1485
  ]
}

Read , lines 1670 to 1848
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/donacion_controller.js",
  "view_range": [
    1670,
    1848
  ]
}

Read , lines 100 to 330
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/entrega_campana_controller.js",
  "view_range": [
    100,
    330
  ]
}

Read , lines 385 to 480
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/services/campaignDelivery.js",
  "view_range": [
    385,
    480
  ]
}

Search for `router\.(post|patch|put)`

Voy a añadir idempotencia persistente por operación y usuario en las escrituras de donaciones, estados, evidencias y entrega general. Mantendré las validaciones del servidor y los endpoints actuales; los cambios para Flutter serán enviar `operationId` en cada escritura sincronizada y reintentar con el mismo valor.

Edit , 

Edit , , , 

Edit , 

"Apply Patch" failed
Completed with input: {"path":"/Users/dam/Downloads/donaty-b/src/models/OfflineOperation.js"}
Tool execution failed: Error: Failed to find expected lines in /Users/dam/Downloads/donaty-b/src/middlewares/offlineIdempotency.js:
            operationId,
            estado: "temporary_error",
            createdAtLocal: localCreatedAt?.toISOString() ?? null,

Read , lines 1 to 280
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/middlewares/offlineIdempotency.js",
  "view_range": [
    1,
    280
  ]
}

Read 
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/models/OfflineOperation.js"
}

Read , lines 1 to 105
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/middlewares/JWT.js",
  "view_range": [
    1,
    105
  ]
}

Read , lines 250 to 340
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/middlewares/offlineIdempotency.js",
  "view_range": [
    250,
    340
  ]
}

Edit , 

Edit , 

Edit 

Edit , 

Ran terminal command: node --test test/offlineIdempotency.test.js test/donationReturnMultipart.test.js test/donationCaptureEvidence.test.js

Ran terminal command: node --check src/middlewares/offlineIdempotency.js && node --check src/middlewares/JWT.js && node --check src/models/OfflineOperation.js && node --check src/routers/donacion_routes.js && node --check src/routers/campana_routes.js && node --check test/offlineIdempotency.test.js

Search for `toISOString\(\)|localCreatedAt|createdAtLocal|entityId`

Read , lines 1 to 115
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/middlewares/JWT.js",
  "view_range": [
    1,
    115
  ]
}

Ran terminal command: node --input-type=module -e 'import donationRouter from "./src/routers/donacion_routes.js"; import campaignRouter from "./src/routers/campana_routes.js"; for (const [name, router] of [["donation", donationRouter], ["campaign", campaignRouter]]) { console.log(name); for (const item of router.stack) { if (item.route && /create|registrar|evidencias|asignar|recoleccion|recolectar|clasificar|entrega|devolucion/.test(item.route.path)) console.log(item.route.path, Object.keys(item.route.methods), item.route.stack.map((layer) => layer.name)); } }'

Ran terminal command: node --test test/offlineIdempotency.test.js

Read , lines 1 to 340
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/middlewares/offlineIdempotency.js",
  "view_range": [
    1,
    340
  ]
}

Voy a cerrar la revisión de la sincronización offline: corregir la persistencia del resultado y los errores de validación, y después ejecutar la suite completa para asegurar que el cambio no afecte otras rutas.

Read , lines 240 to 370
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/middlewares/offlineIdempotency.js",
  "view_range": [
    240,
    370
  ]
}

Read 
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/instruccion_log.md"
}

Ran terminal command: git status --short && git diff -- src/middlewares/offlineIdempotency.js src/models/OfflineOperation.js src/middlewares/JWT.js src/routers/donacion_routes.js src/routers/campana_routes.js test/offlineIdempotency.test.js

Read 
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/models/OfflineOperation.js"
}

Read , lines 1 to 320
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/test/offlineIdempotency.test.js",
  "view_range": [
    1,
    320
  ]
}

Read 
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/middlewares/JWT.js"
}

Ran terminal command: cat package.json

"Apply Patch" failed
Completed with input: "*** Begin Patch\n*** Update File: /Users/dam/Downloads/donaty-b/src/middlewares/offlineIdempotency.js\n@@\n const makeMiddleware = ({\n   operationModel = OfflineOperation,\n   now = () => new Date(),\n } = {}) => (action) => async (req, res, next) => {\n   const operationId = getOperationId(req);\n   const receivedAt = now();\n   let localCreatedAt = null;\n   let files = getTempFiles(req.files);\n+  let operation;\n   try {\n-    localCreatedAt = getLocalCreatedAt(req.body);\n-    validateFiles(files);\n     if (!operationId || operationId.length > 128) {\n       await cleanupTempFiles(files);\n       return sendSyncError(\n@@\n       );\n     }\n \n-    let operation;\n     try {\n       operation = await operationModel.create({\n         operationId,\n@@\n         ownerId: user._id,\n         ownerRole: user.rol,\n         action,\n         status: \"processing\",\n-        localCreatedAt,\n+        localCreatedAt: req.body?.createdAtLocal ?? req.body?.localCreatedAt ?? null,\n         entityId: req.params?.id ?? req.params?.campaignId ?? req.params?.campanaId ?? null,\n         receivedAt,\n       });\n@@\n       if (existing.status !== \"completed\" || !existing.responseBody) {\n         await cleanupTempFiles(files);\n         return sendSyncError(\n@@\n       }\n       await cleanupTempFiles(files);\n+      const replayedState = existing.responseStatus >= 200 && existing.responseStatus < 300\n+        ? \"already_processed\"\n+        : existing.responseBody.sincronizacion?.estado;\n       const responseBody = {\n         ...existing.responseBody,\n         operationId,\n         duplicada: true,\n         sincronizacion: {\n           ...existing.responseBody.sincronizacion,\n           operationId,\n-          estado: \"already_processed\",\n+          estado: replayedState,\n           replayed: true,\n           receivedAt: receivedAt.toISOString(),\n         },\n       };\n       return res.status(existing.responseStatus).json(responseBody);\n     }\n \n+    localCreatedAt = getLocalCreatedAt(req.body);\n+    validateFiles(files);\n     if (req.body && !req.body.idempotencyKey) {\n       req.body.idempotencyKey = operationId;\n     }\n@@\n       const responseBody = buildSyncResponse({\n         operationId,\n         body,\n@@\n         processedAt,\n       });\n-      if (status < 200 || status >= 300) {\n-        return operationModel.deleteOne({ _id: operation._id })\n-          .then(() => originalJson(responseBody))\n-          .catch((error) => {\n-            console.error(\"No se pudo liberar una operación offline fallida:\", error);\n-            return originalJson(responseBody);\n-          });\n-      }\n+      const entityId = getEntityId(body, req);\n       return operationModel.updateOne(\n         { _id: operation._id, status: \"processing\" },\n         {\n           $set: {\n             status: \"completed\",\n-            processedAt,\n+            processedAt: status >= 200 && status < 300 ? processedAt : null,\n+            ...(entityId ? { entityId: String(entityId) } : {}),\n             responseStatus: status,\n             responseBody: serializeResponse(responseBody),\n           },\n@@\n         if (result.modifiedCount !== 1) {\n           throw new Error(\"MongoDB no confirmó el resultado de sincronización\");\n         }\n-        const entityId = getEntityId(body, req);\n-        if (entityId) {\n-          return operationModel.updateOne(\n-            { _id: operation._id, status: \"completed\" },\n-            { $set: { entityId: String(entityId) } }\n-          ).then(() => originalJson(responseBody));\n-        }\n         return originalJson(responseBody);\n       }).catch((error) => {\n         console.error(\"No se pudo persistir el resultado de sincronización:\", error);\n@@\n       });\n     };\n     return next();\n   } catch (error) {\n-    console.error(\"Error preparando sincronización offline:\", error);\n     await cleanupTempFiles(files);\n+    const status = error.statusCode || 503;\n+    if (error.statusCode) {\n+      localCreatedAt ??= typeof req.body?.createdAtLocal === \"string\"\n+        ? req.body.createdAtLocal\n+        : typeof req.body?.localCreatedAt === \"string\"\n+          ? req.body.localCreatedAt\n+          : null;\n+    } else {\n+      console.error(\"Error preparando sincronización offline:\", error);\n+    }\n+    if (operation) {\n+      const processedAt = status >= 500 ? null : now();\n+      const responseBody = buildSyncResponse({\n+        operationId,\n+        body: { msg: error.statusCode ? error.message : \"No se pudo preparar la operación para sincronización\" },\n+        status,\n+        localCreatedAt,\n+        receivedAt,\n+        processedAt,\n+      });\n+      try {\n+        const result = await operationModel.updateOne(\n+          { _id: operation._id, status: \"processing\" },\n+          {\n+            $set: {\n+              status: \"completed\",\n+              processedAt,\n+              responseStatus: status,\n+              responseBody: serializeResponse(responseBody),\n+            },\n+          }\n+        );\n+        if (result.modifiedCount !== 1) {\n+          throw new Error(\"MongoDB no confirmó el rechazo de la operación\");\n+        }\n+      } catch (persistError) {\n+        console.error(\"No se pudo persistir el rechazo de sincronización:\", persistError);\n+      }\n+    }\n     return sendSyncError(\n       res,\n-      error.statusCode || 503,\n+      status,\n       operationId || null,\n       error.statusCode ? error.message : \"No se pudo preparar la operación para sincronización\",\n       localCreatedAt,\n*** Update File: /Users/dam/Downloads/donaty-b/src/models/OfflineOperation.js\n@@\n-    status: { type: String, required: true, enum: [\"processing\", \"completed\"] },\n+    status: { type: String, required: true, enum: [\"processing\", \"completed\"] },\n*** Update File: /Users/dam/Downloads/donaty-b/test/offlineIdempotency.test.js\n@@\n-test(\"failed business validation is classified and releases the operation identifier\", async () => {\n+test(\"failed business validation is persisted and replayed without releasing the operation identifier\", async () => {\n   const operationModel = memoryOperationModel();\n   const middleware = makeMiddleware({ operationModel })(\"donation.classify\");\n   const res = fakeResponse();\n@@\n \n   assert.equal(res.body.codigo, \"CONFLICT\");\n   assert.equal(res.body.sincronizacion.estado, \"conflict\");\n-  assert.equal(operationModel.operations.has(\"op-001\"), false);\n+  assert.equal(operationModel.operations.get(\"op-001\").status, \"completed\");\n+  assert.equal(operationModel.operations.get(\"op-001\").ownerId, \"user-001\");\n+\n+  const replay = fakeResponse();\n+  await middleware(request(), replay, async () => {\n+    assert.fail(\"a rejected operation must not be executed again\");\n+  });\n+  assert.equal(replay.statusCode, 409);\n+  assert.equal(replay.body.codigo, \"CONFLICT\");\n+  assert.equal(replay.body.sincronizacion.estado, \"conflict\");\n+  assert.equal(replay.body.sincronizacion.replayed, true);\n });\n@@\n   }, badFile, async () => {\n     assert.fail(\"must reject empty image uploads\");\n   });\n   assert.equal(badFile.statusCode, 400);\n+  assert.equal(badFile.body.codigo, \"INVALID_OPERATION\");\n+});\n+\n+test(\"replayed temporary failures remain temporary errors\", async () => {\n+  const middleware = makeMiddleware({\n+    operationModel: memoryOperationModel(),\n+  })(\"donation.create\");\n+  const first = fakeResponse();\n+  await middleware(request(), first, async () => {\n+    await first.status(503).json({ msg: \"Servicio temporalmente no disponible\" });\n+  });\n+\n+  const replay = fakeResponse();\n+  await middleware(request(), replay, async () => {\n+    assert.fail(\"a saved temporary failure must not execute a second time\");\n+  });\n+  assert.equal(replay.statusCode, 503);\n+  assert.equal(replay.body.codigo, \"TEMPORARY_ERROR\");\n+  assert.equal(replay.body.sincronizacion.estado, \"temporary_error\");\n+  assert.equal(replay.body.sincronizacion.replayed, true);\n });\n*** End Patch\n"
Tool execution failed: Failed to apply patch: Error: Failed to find expected lines in /Users/dam/Downloads/donaty-b/src/middlewares/offlineIdempotency.js:
      }
      await cleanupTempFiles(files);
      const responseBody = {
        ...existing.responseBody,
        operationId,
        duplicada: true,
        sincronizacion: {
          ...existing.responseBody.sincronizacion,
          operationId,
          estado: "already_processed",
          replayed: true,
          receivedAt: receivedAt.toISOString(),
        },
      };
      return res.status(existing.responseStatus).json(responseBody);
    }

    if (req.body && !req.body.idempotencyKey) {
      req.body.idempotencyKey = operationId;
    }

Read , lines 100 to 330
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/middlewares/offlineIdempotency.js",
  "view_range": [
    100,
    330
  ]
}

Edit 

Edit , 

Ajusté la idempotencia para que las respuestas rechazadas también queden vinculadas al usuario, sin volver a ejecutar la operación; además, los reintentos de errores temporales conservan su clasificación. Ahora valido estos casos y luego corro toda la suite.

Ran terminal command: node --check src/middlewares/offlineIdempotency.js && node --check test/offlineIdempotency.test.js && node --test test/offlineIdempotency.test.js test/donationReturnMultipart.test.js test/donationCaptureEvidence.test.js

Search for `res\.(send|end|json)\(`

Ran terminal command: npm test
Tool execution failed with exit code 1

Ran terminal command: git status --short && git diff --stat && git diff -- src/middlewares/offlineIdempotency.js test/offlineIdempotency.test.js

Search for `not ok|✖|Error:|ERR_|fail|failed`

Search for `# (Subtest|tests)|ℹ tests|ℹ pass|ℹ fail|duration_ms`

Read , lines 185 to 240
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/test/collectorGeofencePolicy.test.js",
  "view_range": [
    185,
    240
  ]
}

Read , lines 1 to 150
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/routers/donacion_routes.js",
  "view_range": [
    1,
    150
  ]
}

Read tool output
Completed with input: {
  "path": "/var/folders/hj/v6ck002n27l245bbdt2c292m0000gn/T/1794580434045-copilot-tool-output-36135-caecfd10-8ad5-4449-b64b-14eb18410b23.txt",
  "view_range": [
    140,
    178
  ]
}

Read 
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/middlewares/requireRole.js"
}

Read , lines 1 to 220
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/routers/campana_routes.js",
  "view_range": [
    1,
    220
  ]
}

Read 
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/middlewares/requireRole.js"
}

Edit , , 

Edit 

Ran terminal command: node --test test/collectorGeofencePolicy.test.js test/offlineIdempotency.test.js test/donationReturnMultipart.test.js test/donationCaptureEvidence.test.js

Ran terminal command: node --check src/middlewares/requireRole.js && node --check src/routers/donacion_routes.js && node --check src/routers/campana_routes.js && node --check src/middlewares/offlineIdempotency.js

Search for `connect\(|autoIndex|mongoose\.set`

Read , lines 1 to 90
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/database.js",
  "view_range": [
    1,
    90
  ]
}

Search for `router\.use\("/api/donacion|donacion_routes|campana_routes`

Read , lines 1 to 240
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/donacion_evidencia_controller.js",
  "view_range": [
    1,
    240
  ]
}

Read 
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/routers/index.js"
}

Read , lines 1 to 260
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/entrega_campana_controller.js",
  "view_range": [
    1,
    260
  ]
}

Edit , , 

La suite completa detectó que el middleware de idempotencia había desplazado el control de rol en algunas rutas. Restablecí el orden original (rol antes de procesar) y añadí metadatos de permiso denegado; también aseguro la creación del índice único al conectar MongoDB. Vuelvo a ejecutar todas las pruebas.

Ran terminal command: npm test

Search for `ℹ tests|ℹ pass|ℹ fail|duration_ms|✖ failing tests`

Ran terminal command: git diff --check && git status --short && git diff --stat

Search for `offlineIdempotency|createIndexes\(\)|operationId|TOKEN_EXPIRED|router\.(post|...`

Edit , 

Ran terminal command: node --test test/offlineIdempotency.test.js test/collectorGeofencePolicy.test.js

Ran terminal command: git diff --check && node --check src/database.js && node --check src/middlewares/requireRole.js && node --check src/middlewares/offlineIdempotency.js

Read , lines 115 to 375
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/middlewares/offlineIdempotency.js",
  "view_range": [
    115,
    375
  ]
}

Read , lines 1 to 80
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/middlewares/requireRole.js",
  "view_range": [
    1,
    80
  ]
}

Edit 

Ran terminal command: node --check src/middlewares/offlineIdempotency.js && node --test test/offlineIdempotency.test.js

Ran terminal command: git diff --check && git status --short

Search for `refresh`

Search for `app\.use\("/api"|router.*api`

Edit , 

Ran terminal command: node --check src/middlewares/JWT.js && node --test test/offlineIdempotency.test.js

Implementé la sincronización offline en el backend. **No agregué ni cambié rutas**; las rutas existentes ahora requieren una clave de operación estable.

### Rutas que admiten sincronización

- `POST /api/donacion` — crear donación como donante.
- `POST /api/donacion/registrar-por-recolector`
- `POST /api/donacion/:id/evidencias`
- `PATCH /api/donacion/:id/{asignar,pendiente-recoleccion,recolectar,clasificar,iniciar-entrega,devolucion,confirmar-devolucion,entregar}`
- `POST /api/campanas/:campaignId/entrega-general`
- `POST /api/campanas/:campanaId/entrega` — alias existente.

Envíen `Idempotency-Key` —recomendado, también para multipart— o `operationId`/`idempotencyKey` en el cuerpo. Reutilicen **el mismo ID en cada reintento**. `createdAtLocal` es opcional y se conserva como metadato; las fechas oficiales las genera el servidor. Para devoluciones multipart, se mantienen `etapa=devolucion` y `evidencias`.

### Idempotencia y respuestas

El registro persistente vincula cada ID con usuario, rol y acción; el índice único impide que otro usuario lo reclame. Se guardan también recepción, procesamiento, entidad y respuesta. Un reenvío exitoso devuelve la respuesta anterior con `duplicada: true` y `sincronizacion.estado: "already_processed"`. Los errores conservan su clasificación al reintentarse.

Las respuestas añaden `operationId`, `codigo` y `sincronizacion`, con estados como `created`, `invalid`, `permission_denied`, `conflict`, `authentication_required` y `temporary_error`. Un JWT vencido devuelve `TOKEN_EXPIRED`; no se debilitaron la autenticación ni las validaciones de negocio. Siguen disponibles los refresh existentes: `POST /api/donante/refresh`, `/api/recolector/refresh` y `/api/admin/refresh`.

### Archivos y validación

El ledger está en `OfflineOperation.js` y la idempotencia en `offlineIdempotency.js`. También se actualizaron `JWT.js`, `requireRole.js`, `donacion_routes.js`, `campana_routes.js` y `database.js`. Las pruebas están en `offlineIdempotency.test.js`.

### Verificación y despliegue

`npm test`: **238/238 pruebas pasaron**. Después, las pruebas focalizadas finales también pasaron. No hace falta ejecutar una migración manual: el backend crea el índice al conectar con MongoDB. **Sí hay que reiniciar o desplegar el backend** para activar los cambios; no realicé un despliegue.

Si el proceso se interrumpe mientras una operación figura como `processing`, su reintento devuelve `409` para evitar duplicados; no se añadió una ruta de recuperación para esos casos.
No simular sincronizaciones exitosas. Una operación solo puede marcarse como sincronizada después de recibir confirmación válida del servidor.