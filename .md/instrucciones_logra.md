# FIX: 3 problemas (usar solo tu parte)

Si estás en la carpeta del **backend**: haz solo la **PARTE B**. Si estás en **Flutter**: haz solo la **PARTE M**.
**No hagas preguntas.** Cambios mínimos. Al final: `git diff --stat`, correr/compilar (`flutter analyze` o reiniciar servidor + `curl`) y confirmar con `grep` que editaste los archivos realmente usados.

Problemas:
1. Al abrir "Clasificar productos recibidos" sale: *"no se puede cargar la clasificación porque no tienen una campaña o punto válido"*.
2. Campaña finalizada con la entrega/informe ya registrado: **ya no debe poder editarse nada**.
3. Al tocar una notificación abre la pantalla de la donación pero **no carga nada**.

---

## PARTE M (Flutter)

### 1. Campaña/punto inválido
- Antes de llamar a `GET /campanas/{campanaId}/clasificaciones?puntoId=`, **imprimir** `campanaId` y `puntoId` reales. Casi seguro llegan `null`/vacíos.
- `campanaId`: tomarlo de la donación o de la campaña de la pantalla actual. Revisar el mapeo del modelo (`campaignId` vs `campanaId` vs `campania_id` vs `campaign.id`).
- `puntoId`: tomarlo del **punto asignado al recolector** (perfil/sesión) o de la donación; revisar el mismo tipo de nombre cruzado en el `fromJson`.
- Pasar esos valores explícitamente al modal (no leerlos de un estado que aún está vacío).
- Si `puntoId` sigue sin existir, **no enviarlo** (el backend lo deduce) en vez de bloquear con error.
- Mostrar el mensaje del backend tal cual si falla.

### 2. Campaña cerrada
- Si la campaña está finalizada **y** existe entrega registrada (`GET entrega` ≠ 404 o un campo `cerrada`/`entregaRegistrada` en la campaña): ocultar/deshabilitar **todo** lo editable (editar campaña, categorías, switches activar/desactivar, clasificar, marcar estados, eliminar). Mostrar etiqueta "Campaña cerrada". Solo queda **Detalles** y **Ver PDF**.

### 3. Notificación no carga
- El payload de la notificación debe traer `donacionId` (y `campanaId`). Leerlo en los **tres** casos: app abierta (`onMessage`/tap en notificación local), en segundo plano (`onMessageOpenedApp`) y cerrada (`getInitialMessage`).
- Navegar pasando **solo el id**; la pantalla de donación debe **cargar por id** (`GET /donaciones/{id}`) en su `initState`/bloc, con estados cargando / error (con botón Reintentar) / contenido.
- No depender de un objeto pasado por `arguments` (llega `null` desde la notificación). Si `arguments` es null, parsear el id del payload.
- Esperar a que la sesión/token y el `Navigator` estén listos antes de navegar (caso app cerrada).
- Imprimir el payload recibido para verificar los nombres de las claves.

---

## PARTE B (Backend)

### 1. Campaña/punto inválido
- `GET /campanas/{campanaId}/clasificaciones`: `puntoId` **opcional**. Si no viene, deducirlo del **punto asignado al recolector autenticado**.
- Validar que la campaña exista y que el recolector pertenezca a ese punto; si falla, responder 400/404 con mensaje que diga **qué dato falta** ("campanaId vacío", "recolector sin punto asignado", etc.), no un genérico.
- Loguear `campanaId`, `puntoId` y `userId` recibidos.
- Revisar que las donaciones guarden y devuelvan `campanaId` y `puntoId` en el JSON (nombres consistentes con lo que lee la app).

### 2. Campaña cerrada
- Si la campaña está finalizada **y** tiene `Entrega` registrada: rechazar con **409** y mensaje claro cualquier modificación: editar campaña, categorías y campos, activar/desactivar, cambiar estado de donaciones, clasificar, crear/eliminar donaciones.
- Exponer en la campaña un booleano `cerrada` (finalizada + entrega registrada) para que la app oculte los botones.
- Solo lectura y descarga de PDF siguen permitidas.

### 3. Notificaciones
- El push y el registro de notificación deben incluir en `data`: `tipo`, `donacionId`, `campanaId` (strings).
- `GET /donaciones/{id}` debe existir y devolver la donación completa, validando permisos (dueño, recolector del punto, admin).
- Verificar con `curl` que el id de la notificación devuelve 200.

---

## Reglas
- Identificar todo por `id`, no por descripción.
- Archivos completos que compilen; si hay migración, indicar el comando y reinicio del servidor.