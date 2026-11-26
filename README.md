# donaty_movil

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Simulación GPS en un teléfono (solo desarrollo)

La simulación se habilita por defecto solo en builds debug. Los builds profile
y release no la incluyen por defecto. Para crear un build de pruebas profile o
release con simulación,
compila con `--dart-define=DONATY_ENV=development
--dart-define=DONATY_ENABLE_GPS_SIMULATOR=true`. La APK final debe compilarse
con `--dart-define=DONATY_ENV=production` y sin
`DONATY_ENABLE_GPS_SIMULATOR`; en ese entorno la simulación queda desactivada
aunque el segundo define se agregue por error.

Para habilitarla en desarrollo:

1. Inicia el backend con `NODE_ENV=development`,
   `ENABLE_GPS_SIMULATOR=true` y el nombre exacto de una base de desarrollo
   configurado en `GPS_SIMULATOR_DATABASE_NAME`. La base debe tener transacciones
   habilitadas (replica set). Ejemplo si el replica set local `rs0` ya está
   configurado:
   `NODE_ENV=development ENABLE_GPS_SIMULATOR=true GPS_SIMULATOR_DATABASE_NAME=donaty_dev MONGODB_URI='mongodb://127.0.0.1:27017/donaty_dev?replicaSet=rs0' npm run dev`.
   También se puede apuntar a una base remota de desarrollo; conserva el nombre
   con sufijo `dev`, `development`, `test` o `testing`. Nunca configures el
   simulador con el nombre de la base productiva.
2. El panel solo se habilita si el nombre real de la base conectada coincide
   con `GPS_SIMULATOR_DATABASE_NAME` y contiene `dev`, `development`, `test` o
   `testing`. Las coordenadas simuladas se guardan aparte, expiran en 24 horas
   y las alertas llevan la marca `SIMULACIÓN`; no reemplazan `ubicacionGps` ni
   envían notificaciones push.
3. En el `.env` de Flutter, configura `API_BASE_URL` con la IP LAN del equipo
   que ejecuta el backend, por ejemplo `http://192.168.1.20:4000`. El teléfono
   y el equipo deben estar en la misma red. No uses `localhost` desde el
   teléfono. Para iPhone, utiliza un endpoint local con HTTPS; iOS no permite
   HTTP plano con la configuración de producción actual.
4. Conecta el teléfono por USB e inicia la app en modo debug (`flutter run`),
   o compila la APK de desarrollo con los defines indicados arriba. Inicia
   sesión como recolector, abre **Registrar ubicación GPS**, selecciona un
   punto asignado y elige **Simular escenario**.
5. Prueba dentro, fuera, GPS no disponible y ubicación desactualizada. Para
   volver a usar las lecturas del dispositivo, pulsa **Limpiar simulación y
   volver a GPS real** o registra una ubicación GPS real.

El backend aplica el estado simulado a las operaciones protegidas solo mientras
el simulador está habilitado. Al vencer la lectura (cinco minutos), pasa a
desactualizada como en el flujo real. El panel no aparece en builds release; el
backend rechaza el simulador en producción aun cuando el cliente sea debug.
