Necesito corregir estrictamente los siguientes problemas en la aplicación móvil Donaty-EC relacionados con la gestión de recolectores, reasignaciones y visualización de donaciones.

Primero analiza las pantallas, widgets, servicios y modelos existentes. Reutiliza los componentes actuales y respeta el diseño visual de la aplicación.

**1. Agregar recolectores secundarios**

Cuando el administrador aumente el máximo de recolectores permitidos en una campaña, debe habilitarse la opción de agregar un nuevo recolector secundario en el punto correspondiente.

Si ya se alcanzó el máximo permitido, mostrar un mensaje informativo:

"Se ha alcanzado el máximo de recolectores permitidos para esta campaña. Los recolectores no pueden eliminarse directamente; para sustituir uno, debes realizar una reasignación."

No permitir agregar más recolectores mientras no exista disponibilidad.

**2. Interfaz de reasignación**

La reasignación debe entenderse como sustituir un recolector por otro, no como eliminarlo de la campaña.

Al realizar la operación:

- Mostrar el recolector actual.
- Permitir seleccionar al nuevo recolector disponible.
- Solicitar confirmación antes de ejecutar la reasignación.
- Mostrar el resultado de la operación.
- Actualizar inmediatamente la información de asignaciones y donaciones.

**3. Historial de donaciones**

Cuando un recolector sea reasignado:

- Mantener visible su participación anterior en el historial.
- Mostrar hasta qué estado llegó cada donación mientras estuvo asignado.
- Conservar las evidencias registradas.
- Identificar quién realizó la reasignación y cuándo ocurrió.
- Mostrar al nuevo recolector como responsable de las acciones posteriores.

No mostrar el historial como si el nuevo recolector hubiera realizado las actividades anteriores.

**4. Disponibilidad del recolector anterior**

Después de una reasignación, el recolector anterior debe aparecer como disponible en las opciones de asignación, siempre que no tenga otras asignaciones activas.

Actualizar las vistas correspondientes para evitar que continúe apareciendo como asignado al punto del que fue sustituido.

**5. Corregir desplazamiento del mapa**

En el detalle de las donaciones existe un problema de desplazamiento del mapa: actualmente se mueve hacia arriba y abajo de manera incorrecta.

Corregir estrictamente este comportamiento para que el mapa pueda visualizarse y desplazarse normalmente, sin movimientos involuntarios, saltos ni conflictos con el desplazamiento vertical de la pantalla.

Revisar especialmente los widgets de mapa, los contenedores, las restricciones de altura y los controladores de desplazamiento. No eliminar la interacción del mapa.

**6. Corregir el apartado de entrega en el detalle de donación**

En el detalle de donación se está mostrando incorrectamente la sección denominada "Entrega general de la campaña".

Corregir exclusivamente esta presentación:

- Cambiar el nombre a "Entrega de donación".
- No mostrar el PDF de la entrega general de la campaña dentro del detalle individual de una donación.
- Mantener la información que realmente corresponde a la donación individual.
- No confundir la entrega general de una campaña con el seguimiento de una donación particular.

**7. Manejo de errores e integridad durante la reasignación**

La aplicación móvil debe manejar correctamente el proceso de reasignación y las respuestas recibidas desde el backend.

- Mientras se procesa la reasignación, mostrar un indicador de carga y evitar que el administrador ejecute solicitudes duplicadas.
- Actualizar las asignaciones y las donaciones únicamente cuando el backend confirme que la operación se completó correctamente.
- Si el backend devuelve un error o informa que la reasignación no pudo completarse, mostrar el mensaje correspondiente y conservar la información anterior sin realizar cambios locales.
- No liberar visualmente al recolector anterior ni mostrar al nuevo como responsable hasta recibir la confirmación del backend.
- Si ocurre un error de conexión o tiempo de espera, consultar nuevamente el estado de las asignaciones antes de permitir otro intento, para evitar duplicar operaciones.
- Una vez confirmada la reasignación, actualizar las pantallas de campañas, puntos de recolección, recolectores y donaciones para reflejar los nuevos responsables.
- Mantener visible el historial anterior y las evidencias registradas, sin sobrescribir información.

La interfaz debe reflejar siempre el estado confirmado por el backend y nunca asumir que una reasignación fue exitosa únicamente porque se realizó la solicitud.
**RESTRICCIONES:**

- No modificar otras pantallas ni funcionalidades.
- No cambiar los estados actuales de las donaciones.
- No eliminar evidencias ni registros históricos.
- No modificar la lógica de campañas que ya funciona.
- No ejecutar flutter run ni generar APK.
- Revisar los cambios y ejecutar únicamente flutter analyze.

Al finalizar, indicar los archivos modificados, los problemas corregidos y cualquier incompatibilidad encontrada con los endpoints del backend.