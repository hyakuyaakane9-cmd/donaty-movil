Necesito implementar la función de **impresión del comprobante QR de una donación** en la aplicación móvil Flutter de Donaty-EC.

### Antes de modificar
1. Revisa la pantalla actual de detalle de la donación.
2. Identifica cómo se obtiene el QR existente y qué datos devuelve el backend.
3. Revisa el modelo, los servicios y las dependencias PDF/impresión que ya utiliza el proyecto.
4. No inventes campos, rutas ni estructuras de respuesta.

### Funcionamiento solicitado
- Agregar un botón **«Imprimir QR»** en el detalle de la donación.
- El botón debe mostrarse únicamente cuando el estado real de la donación sea `recolectada`.
- Cuando cambie a `clasificada` o a otro estado posterior, el botón debe desaparecer o quedar deshabilitado.
- Antes de generar el comprobante, utilizar los datos actualizados de la donación, sin depender únicamente de un estado antiguo guardado en pantalla.
- Al pulsar «Imprimir QR», generar directamente un PDF temporal y abrir la vista de impresión/compartir del dispositivo. No agregar una pantalla intermedia «Ver PDF».
- Permitir imprimir o guardar el PDF.

### Diseño del comprobante
Formato A5, con diseño limpio y ordenado:

1. Nombre y logotipo de DONATY-EC (utilizar el recurso existente si está disponible).
2. Título «COMPROBANTE DE DONACIÓN».
3. Nombre de la Escuela Politécnica Nacional.
4. Estado de la donación.
5. Código o identificador de la donación.
6. QR existente, grande y centrado.
7. Nombre de la campaña.
8. Tipo de donación.
9. Nombre del donante.
10. Fecha de registro.
11. Fecha de recolección.
12. Nombre del recolector.
13. Pie de página: «Comprobante generado por la plataforma Donaty-EC».

### Reglas importantes
- Utilizar exactamente el QR que ya corresponde a esa donación. No generar otro QR, no cambiar su contenido ni crear otro identificador.
- Los datos deben provenir de la información real de la donación.
- Si algún dato no está disponible, no inventarlo.
- No incluir fotografías, ubicación GPS, historial de estados ni información personal innecesaria.
- No modificar el proceso de lectura o escaneo QR.
- No alterar las funcionalidades del administrador ni del donante.
- Mantener la arquitectura y el estilo visual actual del proyecto.
- Reutilizar dependencias existentes. Si hace falta una dependencia nueva, justificarla antes de incorporarla.

### Validación
- Revisar que el QR del PDF se pueda escanear correctamente.
- Comprobar que el comprobante corresponda a la donación seleccionada.
- Comprobar que el botón aparezca en `recolectada` y desaparezca al pasar a `clasificada`.
- Comprobar la generación, apertura, guardado e impresión del PDF.

Primero analiza la implementación actual y después realiza únicamente los cambios necesarios. No ejecutes `flutter run` ni construyas APK. Al finalizar, informa los archivos modificados y las validaciones realizadas.