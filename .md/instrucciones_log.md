# IMPLEMENTACIÓN FLUTTER — CAMPAÑAS, DONACIONES E HISTORIAL POR RECOLECTOR

## 1. CONTEXTO DEL PROYECTO

Trabajar exclusivamente en el proyecto Flutter `donaty_movil`.

El backend ya implementó las consultas necesarias para este requerimiento. Por tanto, el trabajo consiste en integrar correctamente esas rutas en Flutter, adaptar los modelos y repositorios y construir las pantallas solicitadas.

Arquitectura actual:
- Clean Architecture.
- BLoC para manejo de estado.
- Dio para peticiones HTTP.
- GetIt para inyección de dependencias.
- Estructura de features existente.

**REGLA FUNDAMENTAL:** No modificar el backend desde Flutter. No crear endpoints nuevos. No inventar campos ni respuestas. Primero revisar el código actual del móvil y los contratos reales de las rutas del backend.

## 2. ENDPOINTS DISPONIBLES EN EL BACKEND

Utilizar las siguientes rutas, respetando sus métodos y parámetros:

### 2.1 Búsqueda administrativa de recolectores

`GET /api/admin/recolectores?q=nombre`

Se utiliza para que el administrador busque recolectores por nombre y apellido.

### 2.2 Campañas del recolector para administración

`GET /api/campanas/historial`

Parámetros disponibles:
- `recolectorId`
- `periodoAcademico`
- `q`

Se utiliza para mostrar al administrador las campañas relacionadas con el recolector seleccionado y aplicar búsqueda y filtro por período.

### 2.3 Campañas del recolector autenticado

`GET /api/campanas`

Parámetros disponibles:
- `q`
- `periodoAcademico`

La identidad del recolector se obtiene mediante el JWT. No enviar un identificador de otro recolector para consultar campañas.

### 2.4 Historial de donaciones por campaña

`GET /api/campanas/:id/historial-recolector`

Esta ruta permite:
- Al administrador consultar el historial del recolector seleccionado.
- Al recolector autenticado consultar sus donaciones actuales dentro de la campaña.

Respetar las restricciones de cada rol.

### 2.5 Detalle completo de donación

`GET /api/donacion/:id`

Utilizar esta ruta para consultar el detalle completo de la donación seleccionada, respetando los permisos del backend.

**IMPORTANTE:** Antes de implementar los modelos y el parseo JSON, inspeccionar las respuestas reales de cada controlador. No asumir nombres de propiedades ni estructuras de respuesta.

## 3. ADMINISTRADOR: BÚSQUEDA DE RECOLECTORES

Mantener la barra de búsqueda existente.

Funcionamiento:

1. El administrador escribe el nombre del recolector.
2. Flutter consulta `GET /api/admin/recolectores?q=nombre`.
3. Mostrar los resultados reales.
4. Al seleccionar un recolector, conservar su identificador.
5. Consultar sus campañas mediante `GET /api/campanas/historial`.

No reemplazar la búsqueda por una lista fija.

Evitar enviar peticiones innecesarias por cada carácter. Utilizar el mecanismo de búsqueda o debounce que corresponda a la arquitectura actual, sin introducir dependencias nuevas innecesarias.

## 4. ADMINISTRADOR: CAMPAÑAS ASIGNADAS

Consultar:

`GET /api/campanas/historial`

Enviar:
- `recolectorId`
- `periodoAcademico`, cuando exista un período seleccionado.
- `q`, cuando exista texto de búsqueda.

### Diseño de la pantalla

Título: CAMPAÑAS DEL RECOLECTOR.

Elementos:
- Barra de búsqueda por nombre del recolector.
- Filtro por período académico.
- Tabla dentro de tarjeta blanca.
- Encabezado azul del tema actual.

Columnas:
1. Campaña.
2. Período académico.
3. Fecha de inicio.
4. Fecha de finalización.
5. Acción «Seleccionar».

La búsqueda y el filtro deben conservar sus valores independientemente.

Al limpiar la búsqueda no limpiar el período seleccionado.

Al limpiar el período no limpiar la búsqueda.

Mostrar únicamente los resultados que devuelve el backend para el recolector seleccionado.

## 5. ADMINISTRADOR: HISTORIAL DE DONACIONES

Al seleccionar una campaña, navegar a la pantalla de historial.

Consultar:

`GET /api/campanas/:id/historial-recolector`

Conservar el identificador del recolector seleccionado y el identificador de la campaña.

Mostrar en la parte superior:
- Nombre del recolector.
- Nombre de la campaña.
- Período académico.

Tabla:
1. Código de donación.
2. Donante.
3. Tipo de donación.
4. Fecha.
5. Estado.
6. Acción «Ver detalle».

La información debe proceder de la respuesta real del backend.

No utilizar el historial general de la campaña para sustituir el historial del recolector.

Respetar la información histórica de asignaciones que devuelve el backend para la consulta administrativa.

## 6. RECOLECTOR: MIS CAMPAÑAS

El recolector debe visualizar únicamente sus campañas asignadas.

Consultar:

`GET /api/campanas`

Enviar:
- `q`, cuando exista búsqueda.
- `periodoAcademico`, cuando exista filtro.

La identidad se obtiene del JWT almacenado mediante el mecanismo actual de autenticación.

### Diseño

Título: MIS CAMPAÑAS.

Elementos:
- Barra de búsqueda por nombre de campaña.
- Filtro por período académico.
- Tabla dentro de tarjeta blanca.
- Encabezado azul.
- Botón «Seleccionar».

Columnas:
1. Campaña.
2. Período académico.
3. Fecha de inicio.
4. Fecha de finalización.
5. Acción «Seleccionar».

### Búsqueda y filtro

La barra de búsqueda debe permanecer visible.

El filtro por período académico debe utilizar los valores reales que existan en las campañas devueltas por el backend.

No crear períodos estáticos.

Ambos controles deben funcionar conjuntamente.

Al cambiar el texto de búsqueda no perder el período seleccionado.

Al cambiar el período no perder el texto de búsqueda.

No mostrar campañas de otros recolectores.

## 7. RECOLECTOR: DONACIONES DE LA CAMPAÑA

Al presionar «Seleccionar», consultar:

`GET /api/campanas/:id/historial-recolector`

Utilizar el identificador de la campaña seleccionada.

El backend identifica al recolector mediante el JWT.

Mostrar:
- Nombre de la campaña.
- Período académico.
- Botón «Volver».
- Tabla de donaciones.

Columnas:
1. Código de donación.
2. Donante.
3. Tipo de donación.
4. Fecha.
5. Estado.
6. Acción «Ver detalle».

**La pantalla debe tener exactamente el mismo estilo visual y distribución de la pantalla de donaciones del administrador.**

No mostrar donaciones de otros recolectores ni de otras campañas.

No utilizar datos simulados.

## 8. DETALLE COMPLETO DE DONACIÓN

Al presionar «Ver detalle», consultar:

`GET /api/donacion/:id`

Utilizar el identificador de la donación seleccionada.

Reutilizar el componente de detalle que ya utiliza el administrador.

El recolector debe poder consultar la información completa que autorice el backend.

Mostrar los datos reales disponibles:
- Información general.
- Campaña.
- Donante.
- Recolector responsable.
- Fecha de registro.
- Estado actual.
- Productos y cantidades.
- Condiciones o características.
- Evidencias e imágenes.
- Ubicación, cuando exista.
- Historial de estados.
- Fechas y responsables.

No crear un detalle reducido.

No permitir que el recolector ejecute acciones administrativas desde esta pantalla.

No mostrar datos de otra donación.

## 9. HISTORIAL GENERAL DEL RECOLECTOR

Corregir el diseño del historial existente.

Requisitos:
- Mantener un solo encabezado «Historial».
- Eliminar el título duplicado, si existe.
- Tabla dentro de una tarjeta blanca.
- Encabezado azul del tema actual.
- Conservar las columnas y datos disponibles.
- Mostrar los registros correspondientes al recolector autenticado.
- No mezclar registros de otros recolectores.
- Mantener la navegación existente.

No sustituir el historial general por el historial de una campaña. Son consultas distintas y deben conservar su propósito.

## 10. DISEÑO VISUAL

Las pantallas del recolector deben mantener el mismo estilo que las del administrador.

Aplicar:
- Encabezados azules.
- Tablas dentro de tarjetas blancas.
- Espaciado uniforme.
- Columnas correctamente alineadas.
- Botones con los estilos existentes.
- Barra de búsqueda visible.
- Filtro por período junto a la búsqueda.
- Estados de carga.
- Estados de error.
- Mensajes de ausencia de resultados.
- Diseño adaptable.

No cambiar globalmente el tema de la aplicación.

No eliminar ni reemplazar controles existentes.

## 11. BLOQUEO «FUERA DEL ÁREA AUTORIZADA»

El backend informa que las consultas de campañas e historial no pasan por el middleware de geocerca.

Por tanto, revisar exclusivamente el bloqueo que todavía pueda existir en Flutter.

Durante las pruebas, el mensaje «Fuera del área autorizada» no debe impedir:
- Consultar campañas.
- Buscar campañas.
- Filtrar por período.
- Consultar donaciones.
- Abrir detalles.
- Consultar historial.

Condiciones:

1. No modificar el GPS.
2. No modificar el seguimiento de ubicación.
3. No eliminar la validación geográfica.
4. No modificar la asignación de recolectores.
5. No desactivar autenticación ni permisos.
6. No ocultar errores reales del backend.
7. No bloquear la navegación y consulta por estar fuera del área durante las pruebas.
8. Mantener identificada la condición que debe reactivarse en producción.

El backend ya permite estas consultas sin pasar por la geocerca. No introducir una nueva restricción en Flutter.

Si el bloqueo está en un guard, BLoC, interceptor, pantalla o middleware local, identificarlo antes de modificarlo.

No alterar otras acciones que deban conservar restricciones geográficas.

## 12. ARQUITECTURA Y RESTRICCIONES

Antes de programar:
- Localizar las pantallas actuales.
- Revisar los BLoC.
- Revisar los eventos y estados.
- Revisar los repositorios.
- Revisar los casos de uso.
- Revisar los modelos y DTO.
- Revisar las rutas y configuración Dio.
- Revisar la autenticación y el JWT.
- Identificar los componentes visuales reutilizables.

Mantener Clean Architecture y BLoC.

No:
- Modificar el backend.
- Crear endpoints.
- Inventar respuestas JSON.
- Utilizar datos simulados.
- Crear listas estáticas de campañas.
- Eliminar barras de búsqueda.
- Eliminar filtros.
- Reemplazar BLoC.
- Cambiar el sistema de autenticación.
- Cambiar los permisos.
- Modificar GPS.
- Realizar refactorizaciones generales.
- Modificar archivos ajenos al requerimiento.

Si una respuesta real del backend no contiene un dato que necesita la pantalla, informar qué dato falta. No inventarlo.

## 13. PRUEBAS OBLIGATORIAS

### Administrador
1. Buscar recolector por nombre.
2. Seleccionar recolector.
3. Consultar campañas asignadas.
4. Buscar campañas.
5. Filtrar por período.
6. Combinar búsqueda y filtro.
7. Seleccionar campaña.
8. Consultar historial de donaciones.
9. Abrir detalle completo.

### Recolector
10. Consultar únicamente sus campañas.
11. Buscar campañas por nombre.
12. Filtrar por período académico.
13. Combinar búsqueda y filtro.
14. Seleccionar campaña.
15. Consultar únicamente sus donaciones.
16. Abrir detalle completo.
17. Consultar historial general.

### Interfaz y permisos
18. Comprobar que las tablas tienen el estilo del administrador.
19. Comprobar que no hay encabezados duplicados.
20. Comprobar que las barras de búsqueda siguen visibles.
21. Comprobar que los filtros conservan sus valores.
22. Comprobar que el bloqueo de geocerca no impide las consultas durante las pruebas.
23. Comprobar que no se alteraron permisos.
24. Comprobar estados de carga, error y datos vacíos.

## 14. INFORME FINAL

Al terminar, informar:

- Archivos modificados.
- Archivos nuevos.
- Pantallas modificadas.
- BLoC modificados.
- Repositorios modificados.
- Modelos o DTO adaptados.
- Endpoints utilizados.
- Parámetros enviados.
- Estructura real de respuestas comprobada.
- Funcionamiento de búsqueda y filtros.
- Funcionamiento de las consultas por recolector.
- Funcionamiento del detalle completo.
- Corrección del bloqueo de geocerca.
- Pruebas ejecutadas y resultados.
- Errores pendientes.

No declarar terminada una funcionalidad que no haya sido probada con respuestas reales del backend.
**Trabaja únicamente en los requerimientos indicados. No realices cambios adicionales ni crees archivos .txt o .md.**