## Context

Ver `proposal.md` — "Why" para la motivación. Estado actual relevante para el diseño:

- `autoMarcarNotificacionesPropiasDelTicket()` (duplicada en
  `170421168-FORM_SCRIPTS.js` y `170421176-FORM_SCRIPTS.js`) llama a
  `PROC_LIST_NOTIF_MSJ_TICKET` sin usar su propio parámetro `P_COD_RECLAMO` como filtro real: la
  rama del SP que se ejecuta (notificaciones no vistas, `P_INCLUIR_VISTAS` no enviado) ignora ese
  parámetro y siempre trae **todas** las notificaciones no vistas del usuario/cliente; el filtro
  "solo las de este ticket" se hace después, en JS, con `.filter()`.
- Con la lista ya filtrada en cliente, `autoMarcarVistaNotifCods(codsNotif, indice)` marca cada
  notificación con una llamada independiente a `PROC_MARCAR_VISTA_NOTIF_TICKET`, recursando al
  callback de éxito de la anterior — N round-trips HTTP secuenciales para N notificaciones.
- Existe una guarda de concurrencia (`window.__autoMarcadoNotifEnCurso`/
  `__autoMarcadoNotifReintentoPendiente`) para no superponer dos pasadas completas; al terminar se
  avisa por socket (`avisarActualizacionPropiaNotif`, con un `setTimeout` de 2000ms ya justificado
  en el código existente) para que otras pestañas/la campana actualicen su contador.
- La campana/badge de notificaciones en sí (el elemento de UI que un "optimistic update" tendría
  que vaciar) **no existe** en estos dos formularios — vive en `plantilla.js`, compartido por todo
  el portal, fuera del árbol de `170421168-detalleTicket`/`170421176-detalleTicketInterno` y fuera
  del alcance declarado en la tarea #7115 (que limita el trabajo a JS de estos dos formularios).

## Goals / Non-Goals

**Goals:**
- Reducir la cantidad real de round-trips del flujo de auto-marcado: de 1 (lista completa) + N
  (marcar una por una) a 2 (lista filtrada por ticket + marcado en lote).
- Mantener exactamente el mismo comportamiento funcional observable: qué se marca como visto y
  bajo qué condiciones no cambia.
- Mantener retrocompatibilidad de ambos SPs para los demás consumidores existentes
  (`abm/notificaciones`, `abm/pruebaAdjuntos`) que no son parte de esta tarea.

**Non-Goals:**
- No se implementa optimistic UI/vaciado inmediato de ninguna campana — no hay ese control en el
  alcance de estos dos formularios. Si en el futuro se quiere ese efecto visual en la campana real
  de `plantilla.js`, es un change aparte, fuera de `portal_de_tickets/campana-notificaciones`
  (capability ya existente, no tocada acá).
- No se cambia la lógica de negocio de qué notificaciones se generan, ni el mecanismo de socket/
  SignalR, ni el delay de 2000ms ya existente en `avisarActualizacionPropiaNotif`.
- No se linkea la dependencia faltante `PROC_MARCAR_VISTA_NOTIF_TICKET` en
  `170421168-detalleTicket/dependencias/dependencias.json` dentro de este change (requiere
  confirmación explícita aparte — ver `tasks.md`).

## Decisions

### D1 — Filtrar `PROC_LIST_NOTIF_MSJ_TICKET` por `P_COD_RECLAMO` también en la rama de no-vistas

La rama `P_INCLUIR_VISTAS = 1` del SP ya filtra correctamente por `P_COD_RECLAMO` (parámetro
existente). Se agrega la misma condición
`AND (:P_COD_RECLAMO IS NULL OR :P_COD_RECLAMO = 0 OR N.COD_RECLAMO = :P_COD_RECLAMO)` a la rama
`ELSE` (no vistas), que hoy no la tiene. Firma sin cambios — mismo set de parámetros y columnas de
salida.

**Alternativas consideradas:**
- *Crear un SP nuevo `PROC_LIST_NOTIF_MSJ_TICKET_X_RECLAMO`*: descartada — duplicaría una consulta
  casi idéntica y el parámetro para filtrar ya existe en el SP actual, solo no se usa en una de
  las dos ramas. Es un bug de la rama, no una necesidad de endpoint nuevo.
- *Dejar el filtro en el cliente*: descartada — es exactamente lo que se quiere evitar (traer
  todas las notificaciones del usuario cuando solo hacen falta las de un ticket).

### D2 — Marcado en lote reutilizando `PROC_MARCAR_GRUPO_NOTIF_TICKET` (ya existente)

**Revisado durante `apply`** (2026-12-04): el plan original de esta sección proponía agregar un
parámetro opcional `P_COD_NOTIF_MENSAJE_TICKET_LISTA` a `PROC_MARCAR_VISTA_NOTIF_TICKET`. Al llegar
a la implementación se encontró que `PROC_MARCAR_GRUPO_NOTIF_TICKET` ya existe (aplicado
2026-12-01 por el change `ba-formulario-notificaciones-portal`, `db-scripts/notificaciones-mensaje-
ticket/aplicados/20261201-crear_proc_marcar_grupo_notif_ticket.sql`) y hace exactamente lo que acá
se necesitaba: recibe `P_COD_NOTIF_MENSAJE_TICKET BLOB SUB_TYPE 1` (lista de códigos separados por
`;`), valida que cada código exista, los marca como vistos y devuelve una fila
`RESULTADO`/`MENSAJE_ERROR`. Hoy lo usa el marcado grupal de `abm/notificaciones`.

Decisión (confirmada con el desarrollador): **no se altera `PROC_MARCAR_VISTA_NOTIF_TICKET`** — se
reutiliza `PROC_MARCAR_GRUPO_NOTIF_TICKET` tal cual para el batch de `detalleTicket`/
`detalleTicketInterno`. Esto evita tocar un SP compartido de riesgo ALTO (agregar parámetro) y
evita duplicar lógica de marcado en lote que ya existe. `PROC_MARCAR_VISTA_NOTIF_TICKET` queda sin
cambios de firma ni de lógica en este change.

**Alternativas consideradas (plan original, descartado):**
- *Parámetro opcional nuevo en `PROC_MARCAR_VISTA_NOTIF_TICKET`*: descartada tras encontrar
  `PROC_MARCAR_GRUPO_NOTIF_TICKET` — hubiera duplicado lógica de marcado en lote que ya existe y
  tocado innecesariamente un SP de riesgo ALTO.
- *Cambiar el tipo del parámetro existente de `PROC_MARCAR_VISTA_NOTIF_TICKET` a BLOB (siempre
  lista)*: descartada — "cambiar tipo/dominio de un parámetro existente" es ALTO riesgo y rompería
  a los consumidores que llaman con un entero suelto.
- *Nuevo SP paralelo dedicado a este change*: descartado por el mismo motivo — ya existe uno que
  cubre el caso.

**Impacto en dependencias declaradas:** ni `170421168-detalleTicket` ni `170421176-
detalleTicketInterno` declaran hoy `PROC_MARCAR_GRUPO_NOTIF_TICKET` en su
`dependencias/dependencias.json` (es la primera vez que estos formularios lo invocan) — se linkea
con confirmación explícita antes de usarlo en el JS (ver `tasks.md`, tarea 4).

### D3 — JS: reescribir el flujo de auto-marcado sin loop recursivo

En ambos `FORM_SCRIPTS.js`, `autoMarcarNotificacionesPropiasDelTicket()` pasa a:
1. Llamar a `PROC_LIST_NOTIF_MSJ_TICKET` con `P_COD_RECLAMO = codReclamo` (ya no hace falta
   `.filter()` client-side sobre todas las notificaciones del usuario).
2. Si la lista no está vacía, armar el CSV de códigos (`;`-separado) y hacer **una sola** llamada a
   `PROC_MARCAR_GRUPO_NOTIF_TICKET` con `P_COD_NOTIF_MENSAJE_TICKET` (ver D2, revisado).
3. Mantener intacta la guarda de concurrencia (`__autoMarcadoNotifEnCurso`/
   `__autoMarcadoNotifReintentoPendiente`) y el aviso por socket al final
   (`avisarActualizacionPropiaNotif`, mismo `setTimeout` de 2000ms) — no son parte del problema de
   performance y tocarlos sin necesidad aumenta el riesgo de regresión.
`autoMarcarVistaNotifCods(codsNotif, indice)` (la recursión de a uno) deja de usarse desde este
flujo; se comenta con fecha + autor en vez de borrarse (convención del repo), por si algún otro
punto la referenciara en el futuro.

**Alternativas consideradas:**
- *Paralelizar las N llamadas de a una (`Promise.all` manual con callbacks)*: descartada — sigue
  siendo N round-trips (solo que concurrentes), con más riesgo de saturar conexiones y de
  reproducir el deadlock de Firebird en `NOTIF_MENSAJE_TICKET` que la guarda de concurrencia actual
  ya previene para pasadas secuenciales; el batch server-side evita el problema de raíz.

## Risks / Trade-offs

- [`PROC_LIST_NOTIF_MSJ_TICKET` empieza a honrar `P_COD_RECLAMO` en una rama que antes lo ignoraba
  → algún consumidor existente (`abm/notificaciones`, `abm/pruebaAdjuntos`) podría estar mandando
  un código de reclamo real sin esperar que se filtre] → Mitigación: antes de aplicar, revisar en
  esos dos formularios qué envían realmente en `P_COD_RECLAMO`/`P_INCLUIR_VISTAS` (ver
  `tasks.md`); si alguno depende del comportamiento viejo, resolver con el desarrollador antes de
  tocar el SP compartido.
- [`PROC_LIST_NOTIF_MSJ_TICKET` empieza a honrar `P_COD_RECLAMO`/`P_TIPOS_NOTIF`/fechas en la rama
  `ELSE`, que antes los ignoraba] → **Confirmado con el desarrollador** (2026-12-04): es un bug real
  en `abm/notificaciones` (toggle "solo no vistas" + buscador por ticket/tipo/fecha a la vez
  ignoraba esos filtros) — se corrige como parte de este change con paridad completa respecto a la
  rama `IF`, no solo `P_COD_RECLAMO`. `abm/pruebaAdjuntos` no se ve afectado (siempre manda
  sentinels "sin filtro" — ver tasks.md 1.2).
- [Lista de códigos mal formada o vacía al llamar a `PROC_MARCAR_GRUPO_NOTIF_TICKET`] → Ya
  mitigado por el SP existente: valida que cada código de la lista exista en
  `NOTIF_MENSAJE_TICKET` antes de actualizar y devuelve `RESULTADO = 0`/`MENSAJE_ERROR` descriptivo
  si no (no es código nuevo de este change).
- [Dependencia faltante `PROC_MARCAR_GRUPO_NOTIF_TICKET` en `dependencias.json` de ambos
  formularios, primera vez que lo invocan] → Mitigación: se linkea con confirmación explícita antes
  de escribir el JS que lo invoca (ver `tasks.md`, tarea 4).
- [Dependencia faltante `PROC_MARCAR_VISTA_NOTIF_TICKET` en
  `170421168-detalleTicket/dependencias/dependencias.json`, preexistente] → Ya no aplica: tras D2
  (revisado), `detalleTicket`/`detalleTicketInterno` dejan de invocar `PROC_MARCAR_VISTA_NOTIF_TICKET`
  desde este flujo (reemplazado por `PROC_MARCAR_GRUPO_NOTIF_TICKET`); el hallazgo preexistente
  queda sin efecto práctico para este change, no requiere corrección.

## Migration Plan

1. El script SQL del `ALTER` de `PROC_LIST_NOTIF_MSJ_TICKET` se escribe en
   `db-scripts/detalleTicket/pendientes/` y requiere confirmación explícita del desarrollador antes
   de ejecutarse (regla dura del repo, `CLAUDE.md` — "Seguridad de datos"). No hace falta ningún
   script para `PROC_MARCAR_VISTA_NOTIF_TICKET` (D2 revisado: no se toca ese SP).
2. Aplicar el `ALTER PROCEDURE` (retrocompatible: misma firma, rama existente con filtro agregado)
   — no requiere tocar los formularios todavía.
3. Confirmar y linkear `PROC_MARCAR_GRUPO_NOTIF_TICKET` como dependencia de ambos formularios (tarea
   4) antes de escribir el JS que lo invoca.
4. Recién después, editar el JS de `FORM_SCRIPTS.js` en ambos formularios y correr
   `compilar_y_previsualizar` en cada uno.
5. Rollback: si algo falla, el `ALTER PROCEDURE` previo (antes del cambio) puede reaplicarse para
   volver al comportamiento anterior sin tocar datos (no hay migración de datos, solo de lógica).
   El JS revertido (git) vuelve a funcionar contra la firma vieja sin problema. `PROC_MARCAR_GRUPO_
   NOTIF_TICKET` no se toca, así que no hay rollback de SP para la parte de marcado en lote.

## Open Questions

(ninguna — las dos quedaron resueltas durante `apply`, ver notas 2026-12-04 arriba: `abm/
notificaciones` sí se ve afectado por D1 y se corrige con confirmación explícita; `abm/
pruebaAdjuntos` no se ve afectado.)
