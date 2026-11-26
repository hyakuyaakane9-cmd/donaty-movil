Revisa la pantalla móvil de **creación de campañas** de Donaty-EC y realiza únicamente los siguientes cambios:

### 1. Agregar período académico
- Agrega el campo **Período académico** al formulario de creación de campañas.
- Debe permitir registrar el período académico correspondiente a la campaña.
- Revisa cómo se manejan actualmente los datos de las campañas y adapta este campo a la estructura existente.
- Asegúrate de que el período académico se guarde correctamente y se pueda recuperar al consultar la campaña.

### 2. Días de atención
- Agrega una sección llamada **Días de atención**.
- Los días deben mostrarse mediante casillas de selección (`checkbox`), no mediante una lista desplegable.
- Deben aparecer los siete días de la semana:
  - Lunes
  - Martes
  - Miércoles
  - Jueves
  - Viernes
  - Sábado
  - Domingo
- Se debe poder seleccionar uno o varios días.
- Las casillas seleccionadas deben conservar su estado al editar o consultar una campaña.
- Guarda los días seleccionados utilizando una estructura compatible con el modelo y las API existentes.

### 3. Restricciones obligatorias
- Conserva todos los campos que actualmente existen en la creación de campañas.
- No elimines ni renombres campos existentes.
- No modifiques la lógica de creación, edición o consulta de campañas fuera de lo necesario para incorporar estos dos datos.
- No cambies el diseño general ni la arquitectura de la aplicación.
- Mantén el estilo visual actual de Donaty-EC y utiliza casillas de selección visualmente coherentes con el formulario.
- No inventes endpoints ni estructuras de backend. Primero revisa cómo se manejan actualmente las campañas y adapta la implementación a lo existente.
- Si el backend no permite guardar estos datos, identifica exactamente qué falta antes de modificarlo.

Al finalizar, verifica que el período académico y los días de atención se guarden, se recuperen correctamente y se mantengan al editar una campaña.

**No realices cambios adicionales fuera de este requerimiento.**