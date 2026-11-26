Voy a leer `instruccion.md` y corregirlo según los requisitos y el backend que acabamos de implementar.

Read 
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/instruccion.md"
}

El archivo define contratos distintos a los que quedaron en la primera implementación. Revisaré los controladores de campaña y entrega, las transiciones de donación y sus pruebas para alinearlos sin eliminar compatibilidad con las rutas actuales de la app.

Read , lines 1 to 285
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/entrega_campana_controller.js",
  "view_range": [
    1,
    285
  ]
}

Read , lines 115 to 390
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/services/campaignDelivery.js",
  "view_range": [
    115,
    390
  ]
}

Read , lines 1245 to 1425
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/donacion_controller.js",
  "view_range": [
    1245,
    1425
  ]
}

Read , lines 1200 to 1520
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/campana_controller.js",
  "view_range": [
    1200,
    1520
  ]
}

"Search" failed
Tool execution failed: timeout

Read 
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/test/donationDelivery.test.js"
}

Read , lines 1 to 180
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/test/campaignDelivery.test.js",
  "view_range": [
    1,
    180
  ]
}

Search for `const listarCampanas =`

Read , lines 200 to 280
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/entrega_campana_controller.js",
  "view_range": [
    200,
    280
  ]
}

Read , lines 1350 to 1460
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/donacion_controller.js",
  "view_range": [
    1350,
    1460
  ]
}

Search for `test\(".*clasif|test\(".*entregada|entregada`

Read 
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/models/EntregaCampana.js"
}

Read , lines 1064 to 1175
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/campana_controller.js",
  "view_range": [
    1064,
    1175
  ]
}

Search for `const cambiarEstadoRecolector|function cambiarEstadoRecolector|cambiarEstadoR...`

Read , lines 65 to 130
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/routers/donacion_routes.js",
  "view_range": [
    65,
    130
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

Read , lines 75 to 150
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/models/EntregaCampana.js",
  "view_range": [
    75,
    150
  ]
}

Read , lines 1 to 60
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/campana_controller.js",
  "view_range": [
    1,
    60
  ]
}

Edit , 

Edit , 

Edit 

Edit , 

Edit 

Edit , , 

Search for `responsablesConfigurados|tieneResponsables`

Edit 

"Apply Patch" failed
Completed with input: "*** Begin Patch\n*** Update File: /Users/dam/Downloads/donaty-b/src/controllers/campana_admin_controller.js\n@@\n import {\n   buildClassificationByPoint,\n } from \"../utils/donationClassification.js\";\n+import { getCampaignDeliveryReadiness } from \"../services/campaignDelivery.js\";\n@@\n     const [donaciones, entregaGeneral] = await Promise.all([\n@@\n         .lean(),\n     ]);\n+    const deliveryReadiness = collectorRole\n+      ? await getCampaignDeliveryReadiness({\n+          campaign: campana,\n+          collectorId: req.user._id,\n+        })\n+      : null;\n@@\n       ...campana.toObject(),\n+      ...(collectorRole\n+        ? { puedeEntregar: deliveryReadiness.puedeRegistrarEntrega }\n+        : {}),\n*** End Patch\n"
Tool execution failed: Failed to apply patch: Error: Failed to find expected lines in /Users/dam/Downloads/donaty-b/src/controllers/campana_admin_controller.js:
import {
  buildClassificationByPoint,
} from "../utils/donationClassification.js";

Read , lines 1 to 35
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/campana_admin_controller.js",
  "view_range": [
    1,
    35
  ]
}

Read , lines 405 to 460
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/campana_admin_controller.js",
  "view_range": [
    405,
    460
  ]
}

Edit 

Edit , 

Search for `marcarEntregada|marcarClasificada|iniciarEntrega`

Ran terminal command: node --test test/campaignDelivery.test.js test/donationClassification.test.js test/campaignCollectorAuthorization.test.js test/donationWorkflowCorrections.test.js
Tool execution failed with exit code 1

Ran terminal command: node --check src/controllers/campana_controller.js && node --check src/controllers/campana_admin_controller.js && node --check src/controllers/donacion_controller.js && node --check src/controllers/entrega_campana_controller.js && node --check src/services/campaignDelivery.js && node --check src/routers/campana_routes.js && git diff --check

Read , lines 1 to 120
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/test/donationWorkflowCorrections.test.js",
  "view_range": [
    1,
    120
  ]
}

Read , lines 530 to 565
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/test/campaignDelivery.test.js",
  "view_range": [
    530,
    565
  ]
}

Edit , 

Edit 

Ran terminal command: node --test test/campaignDelivery.test.js test/donationClassification.test.js test/donationWorkflowCorrections.test.js

Ran terminal command: node --input-type=module -e 'import router from "./src/routers/campana_routes.js"; console.log(router.stack.filter((layer) => layer.route).map((layer) => `${Object.keys(layer.route.methods).join(",")} ${layer.route.path}`).join("\n"));'

Edit 

Edit 

Edit , 

Search for `listarCampanas\(`

Read , lines 135 to 220
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/test/campaignCategoryVisibility.test.js",
  "view_range": [
    135,
    220
  ]
}

Search for `listarCampanas`

Ajusté los contratos del archivo: clasificar pasa la donación a `en_entrega`, la consulta de clasificaciones responde el arreglo indicado, la entrega acepta los campos de receptor y el GET devuelve `{ entrega, campana, tablas }`. También añadí el bloqueo de entregas individuales en el caso definido y verificaré todo con la suite.

Ran terminal command: node --test test/campaignDelivery.test.js test/donationClassification.test.js test/donationWorkflowCorrections.test.js test/collectorLocationEndpoint.test.js test/collectorLatestLocation.test.js

Ran terminal command: node --check src/controllers/campana_controller.js && node --check src/controllers/campana_admin_controller.js && node --check src/controllers/donacion_controller.js && node --check src/controllers/entrega_campana_controller.js && node --check src/services/campaignDelivery.js && node --check src/models/EntregaCampana.js && git diff --check

Edit 

Ran terminal command: node --test test/campaignDelivery.test.js test/donationClassification.test.js test/donationWorkflowCorrections.test.js

Ran terminal command: node --check scripts/migrate_campaign_requirements.mjs && node --check src/controllers/campana_controller.js && node --check src/controllers/campana_admin_controller.js && node --check src/controllers/donacion_controller.js && node --check src/controllers/entrega_campana_controller.js && node --check src/services/campaignDelivery.js && node --check src/models/EntregaCampana.js && node --check src/routers/campana_routes.js && git diff --check

Read , lines 1 to 150
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/utils/campaignSchedule.js",
  "view_range": [
    1,
    150
  ]
}

Read 
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/instruccion.md"
}

Search for `entrega-general|puntos/:pointId/clasificaciones|clasificaciones\?|puedeEntreg...`

Ran terminal command: git --no-pager diff --stat -- src/controllers/campana_controller.js src/controllers/campana_admin_controller.js src/controllers/donacion_controller.js src/controllers/entrega_campana_controller.js src/services/campaignDelivery.js src/models/EntregaCampana.js src/routers/campana_routes.js docs/donaciones-recolector.md docs/trazabilidad-operaciones.md test/campaignDelivery.test.js test/donationClassification.test.js test/donationWorkflowCorrections.test.js

Read , lines 470 to 650
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/campana_admin_controller.js",
  "view_range": [
    470,
    650
  ]
}

Search for `listarHistorialCampanas`

Edit 

Las pruebas de clasificación, entrega y permisos ya pasan. Añadí `puedeEntregar` también al historial de campañas para que la disponibilidad siga visible cuando la campaña finaliza; ahora correré la suite completa y revisaré el diff final.

Ran terminal command: npm test

Ran terminal command: node --check scripts/migrate_campaign_requirements.mjs && node --check src/controllers/campana_controller.js && node --check src/controllers/campana_admin_controller.js && node --check src/controllers/donacion_controller.js && node --check src/controllers/entrega_campana_controller.js && node --check src/services/campaignDelivery.js && node --check src/models/EntregaCampana.js && node --check src/routers/campana_routes.js && git diff --check && git --no-pager diff --stat

Search for `ℹ tests|ℹ pass|ℹ fail|tests [0-9]+|pass [0-9]+|fail [0-9]+|not ok`

Read 
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/instruccion.md"
}

Read 
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/entrega_campana_controller.js"
}

Read , lines 1 to 210
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/routers/campana_routes.js",
  "view_range": [
    1,
    210
  ]
}

Read 
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/routers/recolector_ubicacion_routes.js"
}

Read 
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/package.json"
}

Search for `export const (consultarEntregaGeneral|consultarEstadoEntregaGeneral|registrar...`

Search for `consultarClasificacionesDePunto|res\.json|clasificacionId|puedeEntregar`

Search for `export const (actualizarUbicacionRecolector|consultarUltimaUbicacionRecolecto...`

Read , lines 1 to 280
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/entrega_campana_controller.js",
  "view_range": [
    1,
    280
  ]
}

Read , lines 268 to 352
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/campana_admin_controller.js",
  "view_range": [
    268,
    352
  ]
}

Read , lines 1270 to 1365
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/donacion_controller.js",
  "view_range": [
    1270,
    1365
  ]
}

Read , lines 450 to 625
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/recolector_controller.js",
  "view_range": [
    450,
    625
  ]
}

Read , lines 205 to 280
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/entrega_campana_controller.js",
  "view_range": [
    205,
    280
  ]
}

Search for `recolector_ubicacion_routes|donacion_routes|campana_routes`

Search for `router\.patch\(|clasificar`

Search for `consultarUltimaUbicacionRecolector|router\.get\("/:collectorId/ubicacion"`

Read 
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/routers/index.js"
}

Read , lines 675 to 735
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/recolector_controller.js",
  "view_range": [
    675,
    735
  ]
}

Read , lines 95 to 145
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/entrega_campana_controller.js",
  "view_range": [
    95,
    145
  ]
}

Read , lines 155 to 230
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/entrega_campana_controller.js",
  "view_range": [
    155,
    230
  ]
}

Read 
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/scripts/migrate_campaign_requirements.mjs"
}

Read 
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/routers/index.js"
}

Read , lines 705 to 755
Completed with input: {
  "path": "/Users/dam/Downloads/donaty-b/src/controllers/recolector_controller.js",
  "view_range": [
    705,
    755
  ]
}

Ran terminal command: node --input-type=module -e 'import dotenv from "dotenv"; import path from "node:path"; dotenv.config({path:path.resolve(".env")}); const raw=process.env.MONGODB_URI; if(!raw){console.log("MongoDB URI: absent; migration would use local default");} else {try {const u=new URL(raw); const local=["localhost","127.0.0.1","::1"].includes(u.hostname); console.log(`MongoDB URI: ${local?"local":"remote"} endpoint${u.port?` (port ${u.port})":""}`);} catch {console.log("MongoDB URI: configured, endpoint could not be classified safely");}}'
Tool execution failed with exit code 1

Ran terminal command: node --input-type=module -e 'import dotenv from "dotenv"; import path from "node:path"; dotenv.config({path:path.resolve(".env")}); const raw=process.env.MONGODB_URI; if(!raw){console.log("MongoDB URI: absent; migration would use local default");} else {try {const u=new URL(raw); const local=["localhost","127.0.0.1","::1"].includes(u.hostname); console.log("MongoDB URI: "+(local?"local":"remote")+" endpoint");} catch {console.log("MongoDB URI: configured, endpoint could not be classified safely");}}'

Implementé los cambios conforme al contrato de `instruccion.md`, conservando las rutas existentes.

- Clasificar una donación asigna o reutiliza la clasificación por campaña y punto, conserva la cantidad y cambia su estado a `en_entrega`. Las donaciones siguen identificándose por ID, aunque sus nombres se repitan.
- La entrega general valida en el servidor el recolector principal, el fin de campaña y el estado de las donaciones; la consulta devuelve tablas con una fila por donación. También bloquea la entrega individual cuando corresponde.
- Se añadió `puedeEntregar` a las respuestas de campañas y se guarda `capturadoEn` junto con el historial de ubicaciones; el mapa puede consultar la última ubicación.
- La migración está disponible como `npm run migrate:campaign-requirements`.

**Validación:** `npm test` pasó con 191/191 pruebas; también pasaron `node --check` y `git diff --check`.

**Contrato final**

| Método y ruta | Body | Respuesta |
|---|---|---|
| `GET /api/campanas/:campanaId/clasificaciones?puntoId=:puntoId` | — | Arreglo `[{ "id": "...", "nombre": "...", "total": 5 }]` |
| `PATCH /api/donacion/:id/clasificar` | `{ "clasificacionId": "..." }` o `{ "nombre": "Peluches" }` | `{ "donacion": {...}, "clasificacion": { "id": "...", "nombre": "...", "total": 5 } }` |
| `GET /api/campanas/:campanaId/entrega` | — | `{ "entrega": {...}, "campana": {...}, "tablas": [{ "clasificacion": "...", "filas": [...], "total": 5 }] }`; 404 si no existe |
| `POST /api/campanas/:campanaId/entrega` | `{ "recibeNombre": "...", "recibeIdentificacion": "...", "recibeInstitucion": "...", "fecha": "2026-11-11", "observacion": "..." }` | 201 con `{ "msg": "...", "entregaGeneral": { "entrega": {...}, "campana": {...}, "tablas": [...] } }` |
| `POST /api/recolectores/ubicacion` | `{ "latitud": 0, "longitud": 0, "precisionMetros": 0, "capturadoEn": "..." }` | `{ "ubicacion": { "latitud": 0, "longitud": 0, "capturadoEn": "...", ... } }` |
| `GET /api/recolectores/:collectorId/ubicacion` | — | `{ "recolectorId": "...", "estadoGeografico": "...", "ubicacion": {...} }` |

`git diff --stat` mostró 35 archivos, 4731 inserciones y 736 eliminaciones; incluye cambios previos del worktree y no cuenta archivos nuevos no rastreados.

**Pendiente de operación:** no ejecuté la migración ni reinicié el servidor, ni hice llamadas `curl` a un servicio real. La configuración detectada apunta a una base MongoDB remota y no permite identificar aquí un entorno seguro de migración. Para aplicar y validar en el entorno previsto: `npm run migrate:campaign-requirements`, reiniciar el servicio backend y probar las rutas con credenciales y datos de ese entorno. La migración y el reinicio sí son necesarios para que el backend desplegado incorpore los cambios.
# MÓVIL (Flutter, donaty_movil): clasificación, entrega y PDF

**No hagas preguntas.** Explora el repo (busca por nombre de clase), implementa y demuestra que corre. Cambios mínimos. Usa el cliente HTTP, bloc e inyección (`injection.dart`) que ya existen.

## Prueba obligatoria al final (sin esto, la tarea no está hecha)
1. `flutter analyze` sin errores.
2. `git diff --stat` mostrado.
3. Confirmar con `grep` que los widgets editados **sí se usan** en las rutas (que no editaste una copia).
4. Si agregaste dependencias: `flutter pub get`. Indicar al usuario: **hot restart o `flutter run` de nuevo**, no basta hot reload.

## Contrato del backend (si la sesión de backend cambió rutas, usar su CONTRATO FINAL)
- `GET /campanas/{campanaId}/clasificaciones?puntoId=` → `[{id, nombre, total}]`
- `PATCH /donacion/{id}/clasificar` body `{clasificacionId}` o `{nombre}` → `{donacion, clasificacion:{id,nombre,total}}`
- Campo `puedeEntregar` (bool) en la campaña.
- `POST /campanas/{campanaId}/entrega` body `{recibeNombre, recibeIdentificacion, recibeInstitucion, fecha, observacion}`
- `GET /campanas/{campanaId}/entrega` → `{entrega, campana, tablas:[{clasificacion, filas:[{producto,cantidad}], total}]}`

## 1. Modal "Marcar como clasificada" (el bug principal)
- Al abrir, **llamar a `GET clasificaciones`** (campaña + punto del recolector) y mostrar las existentes.
- Campo Producto: autocompletado/lista con las existentes + opción de escribir una nueva. Si elige "Peluches" ya existente, se envía `clasificacionId` (no se crea otra).
- Tabla 2 columnas: **Producto** (editable) | **Cantidad** (solo lectura, la del donante). Mostrar también el total acumulado de la clasificación elegida.
- Al guardar: `PATCH clasificar`, y **recargar** lista de donaciones y clasificaciones, para que el siguiente modal ya traiga "Peluches".
- Identificar donaciones **siempre por `id`**, nunca por descripción (pueden repetirse). Revisar `ValueKey`, `firstWhere`, `groupBy` y `toSet` que usen descripción.

## 2. Botón Entregado por donación
Ocultar/deshabilitar en **todos** los recolectores cuando la campaña tiene todas las donaciones en `en entrega`.

## 3. Tarjeta de campaña
- Junto a **Detalles**, mostrar **Entregar donaciones** solo si `puedeEntregar == true`.
- Abre formulario: nombre de quien recibe, identificación, institución, fecha, observación → `POST entrega` → refrescar.
- Mostrar el error real del backend si falla (no tragarlo).

## 4. PDF
Un solo generador (`pdf` + `printing`/`open_filex`), reutilizado por recolector y admin:
- Cabecera: campaña, quién entregó, quién recibe, identificación, institución, fecha, observación.
- Una tabla por clasificación: columnas Producto | Cantidad, una fila por donación, y **Total de la clasificación** al final.
- Los datos salen de `GET entrega` (`tablas`).

## 5. Admin
En la tarjeta de campaña del admin, si ya hay entrega (`GET entrega` ≠ 404), **reemplazar el botón "Actualizar" por "Ver PDF"** que abre ese mismo PDF. Solo lectura.

## Reglas
- Archivos completos que compilen (modelos, DTOs, bloc, estados, rutas, DI).
- Dependencias faltantes a `pubspec.yaml`.