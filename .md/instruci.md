# PROMPT PARA COPILOT — CORRECCIONES E IMPLEMENTACIÓN DEL MÓVIL DONATY-EC

Necesito que revises e implementes las siguientes modificaciones en el proyecto Flutter de Donaty-EC.

**IMPORTANTE:**
- Trabaja exclusivamente en el proyecto móvil Flutter.
- No modifiques el backend ni la aplicación web.
- Antes de modificar, revisa la arquitectura existente, modelos, servicios, controladores de estado, rutas, widgets y respuestas reales de la API.
- Reutiliza los componentes, endpoints, modelos y funcionalidades existentes siempre que sea posible.
- No inventes endpoints, campos, estados ni respuestas del servidor.
- No elimines funcionalidades que ya funcionan.
- No cambies el flujo de estados de las donaciones: ya está implementado.
- Si una funcionalidad depende de información que el backend todavía no entrega, identifica exactamente qué falta y no simules datos.
- No ejecutes `flutter run` ni generes APK.
- Puedes ejecutar `flutter analyze` y las pruebas correspondientes.

## 1. Ubicación del recolector en las campañas

En la pantalla de información de la campaña del recolector debe mostrarse la ubicación del recolector mediante el mapa correspondiente.

- Utilizar la ubicación real disponible del recolector.
- Mostrar el marcador de su ubicación.
- Mantener el mapa interactivo donde corresponda.
- No reemplazar esta ubicación por la imagen estática del plano de la EPN.
- Actualizar la información cuando exista una nueva ubicación disponible.
- Evitar que se muestre una ubicación antigua como si fuera actual.
- Respetar los permisos de ubicación y los controles de acceso existentes.

## 2. Historial de donaciones del recolector

En el historial de donaciones:

- Eliminar el apartado o columna de punto de recolección.
- Mostrar la imagen de la donación.
- Mantener los datos importantes de la donación.
- Conservar los filtros y la búsqueda existentes.
- No alterar el historial ni los registros anteriores.

## 3. Autorrellenado mediante inteligencia artificial

Corregir el problema que ocurre cuando el recolector selecciona una fotografía y utiliza el autorrellenado.

Actualmente sucede lo siguiente:

1. El recolector selecciona una fotografía.
2. La IA analiza la fotografía y completa los campos.
3. El recolector borra los campos que fueron completados.
4. Intenta utilizar nuevamente el autorrellenado con la misma fotografía.
5. La IA ya no vuelve a analizarla.

**Comportamiento esperado:**

- Permitir ejecutar nuevamente el análisis con la misma fotografía.
- No exigir seleccionar otra imagen para volver a utilizar la IA.
- No bloquear el análisis porque ya se haya procesado anteriormente.
- Mantener la fotografía seleccionada.
- Permitir que el usuario corrija manualmente los resultados.
- Mostrar los errores reales si el análisis falla.

No elimines la funcionalidad de autorrellenado ni cambies su funcionamiento normal.

## 4. Registro de donaciones por el recolector

Revisar el formulario de registro de donaciones.

- Conservar los campos de información del donante que ya existen.
- Conservar los campos de productos, cantidades, descripción y fotografía.
- Revisar la integración con el servicio del backend.
- Corregir el error que muestra «Respuesta inesperada en el servidor».
- Verificar que los nombres de los campos enviados coincidan con los que realmente espera la API.
- Verificar el formato de las peticiones y las respuestas.
- Mostrar mensajes de error comprensibles cuando la solicitud falle.
- No ocultar errores del servidor ni mostrar un mensaje genérico cuando se pueda identificar la causa.

No elimines campos del formulario que ya estén implementados.

## 5. Visualización de evidencias de recolección

En la pantalla donde se consultan las fotografías de evidencia:

- Mostrar el nombre del recolector una sola vez, encima de las fotografías.
- Colocar las fotografías debajo del nombre.
- No repetir el nombre del recolector por cada fotografía.
- No mostrar el número de identificación ni el ID del recolector.
- Permitir visualizar todas las fotografías asociadas a la recolección.
- Mantener la información de la donación.

Si existen varias fotografías, deben mostrarse correctamente, sin exigir que solamente exista una.

## 6. Reasignación de donaciones y responsables

Revisar cómo se muestran las donaciones asignadas a los recolectores y cómo se presenta su historial de responsables.

**Comportamiento esperado:**

- Un recolector debe visualizar las donaciones que actualmente tiene asignadas.
- Si una donación se reasigna de un recolector a otro, debe dejar de aparecer como responsabilidad actual del anterior.
- El nuevo recolector debe poder visualizarla según su asignación vigente.
- No deben aparecer dos recolectores como responsables actuales simultáneamente de una misma donación.

En el historial deben conservarse los cambios de responsabilidad:

- Recolector anterior.
- Nuevo recolector.
- Fecha y hora del cambio.
- Punto de recolección correspondiente.
- Estado de la donación en el momento del cambio.

**IMPORTANTE:**

No reemplazar ni borrar el registro histórico del recolector que realmente realizó la recolección o clasificación.

La responsabilidad actual y el historial de actuaciones son datos diferentes. La interfaz debe respetar esa diferencia.

Cuando se consulte el historial, deben poder distinguirse los responsables anteriores, las actuaciones realizadas y el responsable actual.

No permitas que la interfaz modifique por su cuenta las asignaciones ni que sustituya registros históricos.

## 7. CLASIFICACIÓN DE PRODUCTOS — NUEVA LÓGICA

Esta parte es especialmente importante. Implementar la clasificación mediante un modal que se abre cuando el recolector selecciona el siguiente estado, **«Clasificada»**.

El cambio de estado ya existe. No debes crear estados nuevos ni modificar las transiciones existentes.

### 7.1. Apertura del modal

Cuando el recolector seleccione «Clasificada»:

- Abrir un modal de clasificación.
- Mostrar primero un recuadro con el producto original de la donación y su cantidad total.
- La información debe proceder de la donación seleccionada.
- No solicitar nuevamente datos que ya existen en la donación.
- Permitir cancelar o cerrar el modal sin guardar cambios.

Ejemplo:

DONACIÓN DE MARÍA

Producto recibido: Barbie

Cantidad total: 6 unidades.

### 7.2. Selección de productos generales

Dentro del modal, el recolector debe poder clasificar los productos utilizando nombres generales.

No se trata de crear una categoría diferente para cada artículo individual.

Ejemplos de productos generales:

- Muñecas.
- Enlatados.
- Alimentos no perecibles.
- Ropa.
- Juguetes.
- Útiles escolares.

El recolector tendrá dos posibilidades:

**A. Seleccionar un producto general existente**

Por ejemplo, seleccionar «Muñecas» para clasificar las 6 Barbies recibidas.

**B. Agregar un producto general nuevo**

Si no existe el producto general que necesita, podrá agregarlo y registrar su cantidad.

Cada producto general debe tener una cantidad asociada.

### 7.3. Tabla de productos clasificados

Cada vez que el recolector seleccione un producto general o agregue uno nuevo, debe incorporarse a una tabla dentro del modal.

Ejemplo:

| Producto general | Cantidad |
|---|---:|
| Muñecas | 6 |
| Enlatados | 8 |
| Ropa | 4 |
| Total | 18 |

La tabla debe actualizarse conforme se incorporen productos.

Debe permitir revisar los productos incorporados y sus cantidades antes de confirmar.

No duplicar automáticamente un producto general si ya existe en la tabla: acumular su cantidad o permitir actualizarla, manteniendo una sola fila por producto general.

### 7.4. Conservación del detalle original

Es indispensable conservar la relación entre la clasificación y las donaciones originales.

Ejemplo:

María entrega:
- Barbie: 6 unidades.

Josefina entrega:
- Muñeca de trapo: 4 unidades.

Ambos productos pueden clasificarse como «Muñecas».

El resultado general será:

| Producto general | Cantidad |
|---|---:|
| Muñecas | 10 |

Pero no se debe perder el detalle de procedencia:

- María: Barbie, 6 unidades.
- Josefina: Muñeca de trapo, 4 unidades.

La clasificación general no debe sobrescribir los nombres originales, las cantidades ni los datos de las donaciones.

### 7.5. Aislamiento por punto de recolección

La clasificación debe respetar el punto al que pertenece el recolector.

- Los recolectores del punto A deben visualizar y trabajar con las clasificaciones correspondientes al punto A.
- Los recolectores del punto B deben visualizar y trabajar con las clasificaciones correspondientes al punto B.
- No mezclar productos ni cantidades de diferentes puntos.
- No permitir consultar o modificar clasificaciones de otro punto sin autorización.
- Los recolectores autorizados de un mismo punto deben poder consultar las clasificaciones previamente registradas y continuar el trabajo según los permisos existentes.

La suma de cantidades debe calcularse dentro del punto correspondiente, no globalmente entre todos los puntos de una campaña.

### 7.6. Persistencia y validaciones

- La información debe guardarse utilizando los servicios y contratos reales existentes.
- Al volver a abrir el modal, mostrar la información previamente guardada.
- Evitar duplicaciones al guardar o volver a cargar.
- Validar que las cantidades sean números válidos y mayores que cero.
- No permitir guardar una clasificación vacía.
- No perder la información original de las donaciones.
- Mostrar errores reales cuando falle el guardado.
- No marcar la donación como clasificada si la operación necesaria para guardar su clasificación falla.

No inventes una API para esta funcionalidad. Primero revisa qué operaciones y estructuras existen en el backend. Si falta soporte, documenta qué contrato necesita el móvil y no simules que la información quedó guardada.

## 8. Diseño y experiencia de usuario

Mantener el diseño visual actual de Donaty-EC.

- Utilizar los colores y componentes que ya existen.
- Mantener una interfaz ordenada y consistente.
- Evitar tablas que desborden la pantalla.
- Adaptar el modal a diferentes tamaños de pantalla.
- Mostrar cantidades y nombres de productos claramente.
- Utilizar mensajes de confirmación y error comprensibles.
- Evitar pantallas adicionales innecesarias.

## 9. Verificaciones finales

Después de implementar:

1. Revisar que las pantallas existentes sigan funcionando.
2. Comprobar el registro de donaciones.
3. Comprobar que se pueda volver a analizar una misma fotografía.
4. Comprobar la visualización de varias evidencias.
5. Comprobar que las asignaciones actuales no mezclen recolectores.
6. Comprobar que el historial conserve los responsables anteriores.
7. Comprobar que el modal de clasificación muestre el producto y su cantidad original.
8. Comprobar que se puedan seleccionar y agregar productos generales.
9. Comprobar que la tabla acumule correctamente las cantidades.
10. Comprobar que el detalle original de cada donación se conserve.
11. Comprobar que no se mezclen las clasificaciones de diferentes puntos.

Al terminar, entrega un informe breve indicando:

- Archivos modificados.
- Funcionalidades corregidas.
- Funcionalidades implementadas.
- Pruebas ejecutadas y resultados.
- Problemas que dependan del backend y que no puedan resolverse únicamente desde Flutter.

**No cambies funcionalidades ajenas a lo solicitado. No elimines código que ya funciona y no modifiques el flujo de estados que ya está implementado.**