# DONATY-EC — Corrección de horario de campañas y diseño de información/categorías del donante

Necesito corregir dos aspectos de la aplicación móvil Flutter de Donaty-EC.

IMPORTANTE:
- Trabajar exclusivamente en Flutter móvil.
- NO modificar la aplicación web.
- Revisar primero las pantallas y componentes actuales.
- Reutilizar los widgets, estilos, tarjetas, colores, espaciados y estructura visual existentes.
- No crear un diseño nuevo si ya existe una pantalla que debe servir como referencia.
- No inventar campos ni endpoints.
- No modificar funcionalidades ajenas a estos requerimientos.

## 1. Interpretación y visualización del horario de campaña

La campaña tiene:

- Fecha de inicio.
- Fecha de finalización.
- Hora diaria de inicio.
- Hora diaria de finalización.

Las horas corresponden al horario de atención que se repite todos los días del rango de fechas.

Ejemplo:

Fecha de inicio: 5 de noviembre.
Fecha de finalización: 8 de noviembre.
Hora de inicio: 09:00.
Hora de finalización: 17:00.

Debe interpretarse y mostrarse así:

**Del 5 al 8 de noviembre, todos los días de 09:00 a 17:00.**

No mostrar ni interpretar el horario como si la campaña comenzara el día 5 a las 09:00 y terminara el mismo día a las 17:00.

### Requisitos

- Mostrar claramente el rango completo de fechas.
- Mostrar el horario diario.
- No confundir la fecha final con la hora diaria de finalización.
- Utilizar el formato de 24 horas.
- Evitar conversiones de fecha que adelanten o retrasen el día.
- Mantener coherencia con la zona horaria de Ecuador.
- No calcular la disponibilidad utilizando solamente la hora del dispositivo si el backend proporciona el estado real.

La aplicación debe mostrar correctamente la información en las tarjetas, detalles y pantallas donde se presente el horario de la campaña.

## 2. Igualar el formato de información y categorías del recolector con el del donante

Actualmente, cuando el recolector entra a una campaña y visualiza la información y las categorías, la presentación no tiene el mismo formato que la pantalla de información y categorías del donante.

Necesito corregirlo.

Tomar como referencia exacta la pantalla actual del DONANTE.

La pantalla del RECOLECTOR debe conservar el mismo diseño visual:

- Misma estructura de información.
- Mismas tarjetas.
- Mismos encabezados.
- Mismos colores.
- Mismos tamaños de texto.
- Mismos márgenes y espaciados.
- Misma presentación de las categorías.
- Misma distribución de los datos.
- Mismo comportamiento de navegación cuando corresponda.

No basta con utilizar colores similares: debe reutilizarse el mismo diseño y, si es viable, los mismos widgets o componentes compartidos.

### Diferencias funcionales que sí deben conservarse

El recolector debe mantener sus permisos y acciones propios.

Por ejemplo:
- Debe poder acceder a «Registrar donación» donde corresponda.
- Debe conservar las acciones específicas de su rol.
- No debe recibir acciones exclusivas del donante.
- No debe perder ninguna funcionalidad actual por igualar el diseño.

La información de campaña y categorías debe ser coherente para ambos roles, pero cada rol conserva sus propias operaciones.

## 3. Revisión final

Comprobar:

1. Que el horario se muestre como rango de fechas y horario diario.
2. Que el último día incluya el horario de finalización.
3. Que la pantalla del recolector tenga el mismo formato visual que la pantalla de información y categorías del donante.
4. Que se mantenga el botón «Registrar donación».
5. Que no se pierdan las acciones propias del recolector.
6. Que no se modifique ninguna pantalla del administrador ni la aplicación web.

Antes de modificar, identificar los widgets y archivos de ambas pantallas. Reutilizar componentes cuando sea posible y evitar duplicar código.

Al finalizar, informar los archivos modificados y las validaciones realizadas.

No ejecutar `flutter run` ni generar APK.