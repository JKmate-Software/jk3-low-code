## 1. Validar impacto en consumidores no incluidos en el alcance

- [x] 1.1 Revisar en `abm/notificaciones` (eventos `FORM_SCRIPTS.js`/`FORM_onLoad.js`) qué valores
      envía realmente a `PROC_LIST_NOTIF_MSJ_TICKET` en `P_COD_RECLAMO`/`P_INCLUIR_VISTAS`, y
      confirmar que el filtro por reclamo que se agrega en la tarea 2.1 no cambia su
      comportamiento actual (ver `design.md`, Risks). Verificación: dejar anotado en esta tarea (o
      en un comentario de la tarea JKmate #7115) qué se encontró, antes de aplicar el script de 2.1.
      **Encontrado (2026-12-04):** `abm/notificaciones` tiene un buscador real por ticket
      (`INPUT_COD_RECLAMO_FILTRO_NOTIF` → `codReclamoFiltro`, línea 394) y un toggle "solo no
      vistas" (`soloNoVistasNotif`) que manda `P_INCLUIR_VISTAS: 0`. Hoy, con el toggle encendido,
      la rama `ELSE` del SP ignora `P_COD_RECLAMO` **y también** `P_TIPOS_NOTIF` y el rango de
      fechas (bug, confirmado contra el DDL real). **Confirmado con el desarrollador: sí corregir**,
      con paridad completa de los 3 filtros en la rama `ELSE` (no solo `P_COD_RECLAMO`) — ver
      `design.md` D1/Risks actualizado.
- [x] 1.2 Revisar en `abm/pruebaAdjuntos` (evento `FORM_onLoad.js`) lo mismo que 1.1. Verificación:
      idem. **Encontrado:** `170421180-FORM_onLoad.js` líneas 131-139 manda siempre sentinels fijos
      (`P_COD_RECLAMO: 0`, `P_TIPOS_NOTIF: ''`, fechas `1900-01-01`/`2099-12-31`), sin UI de
      filtro — sin impacto del cambio de 2.1.

## 2. Escribir los scripts SQL pendientes (sin ejecutar)

- [x] 2.1 Escribir el `ALTER PROCEDURE PROC_LIST_NOTIF_MSJ_TICKET` en
      `db-scripts/detalleTicket/pendientes/alter-proc-list-notif-msj-ticket-filtro-reclamo.sql`,
      agregando a la rama `ELSE` (no vistas) el filtro
      `AND (:P_COD_RECLAMO IS NULL OR :P_COD_RECLAMO = 0 OR N.COD_RECLAMO = :P_COD_RECLAMO)` que ya
      tiene la rama `P_INCLUIR_VISTAS = 1` (ver `design.md`, Decisión D1). Verificación: el script
      compila mentalmente contra el DDL actual (mismos nombres de columna/tabla que
      `extract_ddl procedure PROC_LIST_NOTIF_MSJ_TICKET` ya mostró) y no cambia la firma de
      parámetros ni de columnas de salida. **Ampliado (confirmado con el desarrollador):** el
      script agrega paridad completa (`P_COD_RECLAMO` + `P_TIPOS_NOTIF` + fechas) en la rama
      `ELSE`, no solo el filtro de reclamo — ver hallazgo de 1.1.
- [x] ~~2.2 Escribir el `ALTER PROCEDURE PROC_MARCAR_VISTA_NOTIF_TICKET`...~~ **Cancelada
      (2026-12-04, revisión de diseño durante `apply`):** se encontró que `PROC_MARCAR_GRUPO_
      NOTIF_TICKET` ya existe (aplicado 2026-12-01, change `ba-formulario-notificaciones-portal`) y
      cubre exactamente este caso (BLOB de códigos `;`-separados, valida existencia, marca vistos,
      devuelve `RESULTADO`/`MENSAJE_ERROR`). Confirmado con el desarrollador: se reutiliza ese SP en
      vez de alterar `PROC_MARCAR_VISTA_NOTIF_TICKET` — ver `design.md` D2 (revisado). No se
      escribe ningún script para esta tarea.
- [x] 2.3 Pedirle confirmación explícita al desarrollador antes de ejecutar el script de 2.1 contra
      la base (2.2 ya no aplica). Verificación: respuesta explícita del desarrollador autorizando
      la ejecución (o, si el agente puede ejecutar vía `query_database`/tool equivalente, ejecutarlo
      recién después de esa confirmación y mover el archivo a
      `db-scripts/detalleTicket/aplicados/` con prefijo `AAAAMMDD-`).
      **Hecho:** sin tool MCP para ejecutar DDL (`query_database` es solo lectura); el desarrollador
      lo corrió manualmente. Verificado con `extract_ddl` que la rama `ELSE` de
      `PROC_LIST_NOTIF_MSJ_TICKET` ya tiene los 3 filtros aplicados. Archivo movido a
      `db-scripts/detalleTicket/aplicados/20261204-alter-proc-list-notif-msj-ticket-filtro-reclamo.sql`.

## 3. Reescribir el flujo de auto-marcado en detalleTicket

- [x] 3.1 En `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js`, reescribir
      `autoMarcarNotificacionesPropiasDelTicket()` para pasar `P_COD_RECLAMO: codReclamo` a
      `PROC_LIST_NOTIF_MSJ_TICKET` (ya no hace falta `.filter()` client-side) y, si la lista no
      está vacía, armar el CSV de códigos (`;`-separado) y hacer una única llamada a
      `PROC_MARCAR_GRUPO_NOTIF_TICKET` con `P_COD_NOTIF_MENSAJE_TICKET`, conservando la guarda de
      concurrencia y el aviso por socket final sin cambios (ver `design.md`, Decisión D3/D2
      revisado). Comentar `autoMarcarVistaNotifCods` con fecha + autor en vez de borrarla.
      Verificación: `compilar_y_previsualizar` sobre `170421168-detalleTicket` responde
      `exitoso: true`, y una lectura fresca del `.js` compilado muestra la nueva lógica.
      **Hecho:** compilado `exitoso: true`, confirmado `autoMarcarVistaNotifCodsEnLote` y
      `PROC_MARCAR_GRUPO_NOTIF_TICKET` presentes en el `.js` compilado.
- [x] 3.2 Replicar el mismo cambio en
      `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js`.
      Verificación: `compilar_y_previsualizar` sobre `170421176-detalleTicketInterno` responde
      `exitoso: true`. **Hecho:** compilado `exitoso: true`.

## 4. Dependencia faltante (hallazgo, no se corrige automáticamente)

- [x] 4.1 **Revisado (2026-12-04):** con el pivote de D2, `detalleTicket`/`detalleTicketInterno`
      dejan de invocar `PROC_MARCAR_VISTA_NOTIF_TICKET` desde este flujo (ver tarea 2.2 cancelada),
      así que el hallazgo original (dependencia faltante preexistente para ese SP) queda sin efecto
      práctico — no requiere acción. En su lugar: ninguno de los dos formularios declara hoy
      `PROC_MARCAR_GRUPO_NOTIF_TICKET` en su `dependencias/dependencias.json` (primera vez que lo
      invocan). Mostrarle al desarrollador una tabla con ambos formularios y pedir confirmación
      explícita antes de linkearlo (regla del repo de dependencias faltantes), **antes** de escribir
      el JS de la tarea 3 que lo invoca. Verificación: respuesta explícita del desarrollador; si
      confirma, linkear con la tool MCP correspondiente en ambos formularios y volver a listar
      `dependencias.json` de cada uno para confirmar que quedó declarado.
      **Hecho:** confirmado con el desarrollador, linkeado `PROC_MARCAR_GRUPO_NOTIF_TICKET`
      (COD_METODO_WEBSERVICE 17077112) en `170421168-detalleTicket` y
      `170421176-detalleTicketInterno`, verificado en ambos `dependencias.json`.

## 5. Testing automatizado (Playwright)

- [x] 5.1 En `playwright/specs/detalleTicket.spec.js` (crear si no existe), agregar un caso que
      entre a un ticket con al menos una notificación propia no vista y verifique, vía
      `read_network_requests`/mock de respuesta o verificación de estado posterior, que se hace
      como máximo una llamada a `PROC_LIST_NOTIF_MSJ_TICKET` y una a
      `PROC_MARCAR_GRUPO_NOTIF_TICKET` (en vez de N llamadas a `PROC_MARCAR_VISTA_NOTIF_TICKET`), y
      que las notificaciones de ese ticket quedan marcadas como vistas (releyendo
      `PROC_LIST_NOTIF_MSJ_TICKET` o la grilla de `abm/notificaciones`).
      **Hecho:** agregado `test.describe('auto-marcado de notificaciones del ticket...')` en
      `detalleTicket.spec.js` (3 casos: 1 llamada a cada SP + CSV de códigos en el lote; sin
      notificaciones no llama a `PROC_MARCAR_GRUPO_NOTIF_TICKET`; `P_COD_RECLAMO` = nroTicket real).
      Corridos con `-g` (solo estos 3, no la suite completa): 3/3 pasan (un fallo inicial por
      `ERR_ABORTED` en la navegación, reconfirmado como flake de red reintentando, no relacionado al
      cambio).
- [x] 5.2 Replicar el caso equivalente en `playwright/specs/detalleTicketInterno.spec.js` (crear si
      no existe) para `170421176-detalleTicketInterno`.
      **Hecho:** mismo `test.describe` replicado al final del spec. 3/3 pasan.

## 6. Verificación manual

- [x] 6.1 Con varias notificaciones pendientes reales en un ticket, entrar a
      `detalleTicket`/`detalleTicketInterno` y confirmar con el desarrollador (captura o
      descripción explícita) que el tiempo hasta que la campana de `plantilla.js` refleja el
      vaciado se redujo de forma perceptible respecto al comportamiento anterior, sin que cambie
      qué notificaciones terminan marcadas como vistas. **Hecho:** verificación manual confirmada
      por el desarrollador.
