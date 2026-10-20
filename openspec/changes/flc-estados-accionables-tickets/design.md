## Context

Ver `proposal.md` (Why) para la motivación. Este documento asume ese contexto y se enfoca en cómo implementarlo, apoyado en mecanismos que ya existen en la base:

- `DET_RECLAMOS_CLIENTES` es un historial append-only: cada cambio de resultado es una fila nueva (par `COD_RECLAMO`+`COD_MENSAJE_CLIENTE`, ordenada por `FECHA_ORDEN`), nunca un `UPDATE` sobre una fila existente. El "estado actual" de un ticket siempre se calcula como el último hito por esa clave.
- `PROC_INSERT_MENSAJE_RECLAMO` es el primitivo genérico ya existente para insertar un mensaje + un hito de resultado sobre un reclamo: si se le pasa `COD_RECLAMO` no nulo (en vez de `NULL`), agrega un hito nuevo al reclamo existente en lugar de crear uno. Es el mecanismo real detrás de cualquier cambio de resultado — no hace falta reinventarlo.
- `PROC_CERRAR_TICKET_PORTAL(P_COD_RECLAMO, P_COD_USUARIO, P_MOTIVO)` es el cierre operador-only que **ya existe** y está en uso en `abm/detalleTicketInterno` (confirmado con `JKMT_DONDE_SE_USA`: referenciado en `FORM_ONLOAD` y en al menos un control). Hoy resuelve el `COD_RESULTADO_RECLAMO` de cierre leyendo una única macro de configuración (`TICKCIERRE`, vía `PROC_GET_CONFIG_GENERAL_X_MACRO`), valida que el usuario sea operador (`USUARIOS.DE_CREAR=1`), exige un motivo, y de paso marca `EVENTOS.REALIZADO=1` para todos los eventos/agendas del ticket.
- `TIPOS_COMPROBANTES.IVA_VENTAS=1` distingue limpiamente los tipos de comprobante que son facturas de venta (6 tipos: JK, MENTONE, COSTA, LEHMANN, CREAR, CREAR SPA) de los de compras y no-fiscales — sin necesidad de matchear texto en la descripción. Esta pasada solo lo usa para decidir si corresponde facturar al cerrar; no hay todavía ningún mecanismo que vincule la factura en sí (ver Non-Goals y proposal.md "Fuera de alcance").

**Alcance acotado para esta pasada**: por decisión explícita del desarrollador (el change tocaba demasiados formularios de una vez), esta pasada se queda solo con la detección automática de `A FACTURAR` al cerrar un ticket y con el dashboard/lista interna. El botón "Vincular factura" (que cerraría el ciclo `A FACTURAR` → `FACTURADO`, reusando `PROC_ASOC_PRESUPUESTO_RECLAMO`) y el botón "Confirmar resolución" del portal cliente quedan para una próxima pasada — ver proposal.md.

## Goals / Non-Goals

**Goals:**
- Reusar al máximo los primitivos existentes (`PROC_INSERT_MENSAJE_RECLAMO`, `PROC_CERRAR_TICKET_PORTAL`) en vez de duplicar lógica de inserción de hitos.
- Dejar la decisión "¿este cierre requiere facturación?" en un único lugar (`PRV_CERRAR_RECLAMO`) preparado para que la próxima pasada (confirmación del cliente) la reuse sin duplicar lógica, aunque esta pasada solo tenga un llamador (`PROC_CERRAR_TICKET_PORTAL`).
- No tocar `PROC_GET_TICKETS_CLIENTE_PORTAL` / `PROC_GET_INFO_TICKET_PORTAL` ni ningún contrato ya consumido por el portal cliente fuera de lo explícitamente listado acá.

**Non-Goals:**
- No se reclasifican automáticamente los tickets viejos más allá de moverlos a `EN GESTIÓN` (decisión ya tomada en el proposal).
- No hay notificaciones/alertas automáticas (mail, push) para "presupuesto +10 días sin respuesta" ni para "pendiente confirmación cliente" — son solo contadores/filtros en el dashboard, no un mecanismo de recordatorio activo.
- No se agrega ningún mecanismo para vincular la factura al ticket ni para que el cliente confirme desde el portal — quedan para la próxima pasada (ver proposal.md "Fuera de alcance de esta pasada").

## Decisions

### 1. Catálogo nuevo de estados y resultados

`ESTADOS_RECLAMOS` — 1 fila nueva:

| COD_ESTADO_RECLAMO | ESTADO | FINALIZADO | EN_TRAMITE | INICIADO |
|---|---|---|---|---|
| 9 (próximo libre) | PENDIENTE DE CONFIRMACIÓN DEL CLIENTE | 0 | 0 | 0 |

`RESULTADOS_RECLAMOS` — 7 filas nuevas (próximos `COD_RESULTADO_RECLAMO` libres: 12 en adelante), siguiendo el mismo patrón de columnas que las filas existentes (`COD_SECTOR_DERIVADO`, `EXIGE_AGENDAMIENTO`, `CONTACTADO`, `CERRADO`, `ARCHIVADO`):

| DESCRIPCION | COD_ESTADO_RECLAMO |
|---|---|
| PARA REVISAR | 2 (EN TRÁMITE) |
| PARA AGENDAR | 2 (EN TRÁMITE) |
| PARA ENVIAR PRESUPUESTO | 2 (EN TRÁMITE) |
| EN GESTIÓN | 2 (EN TRÁMITE) |
| A FACTURAR | 3 (FINALIZADO) |
| FACTURADO | 3 (FINALIZADO) |
| PENDIENTE DE CONFIRMACIÓN DEL CLIENTE | 9 (nuevo) |

Los estados/resultados viejos (`INICIADO`, `INICIADO Y EN TRÁMITE`, `A PRESUPUESTAR` y sus resultados) **no se borran** — tienen historial real en `DET_RECLAMOS_CLIENTES` y Firebird no permite romper esa integridad, además de que la regla del repo prohíbe DDL/DELETE sin pasar por `db-scripts/`. Simplemente se dejan de usar para tickets nuevos.

### 2. Migración de tickets activos: INSERT de un hito nuevo, no UPDATE sobre el historial

Para los ~1180 tickets activos en los resultados viejos, la migración inserta un hito nuevo (`MENSAJES_CLIENTES` + `DET_RECLAMOS_CLIENTES`) con resultado `EN GESTIÓN` para cada uno — mismo patrón que cualquier otra transición — en vez de hacer `UPDATE` sobre la última fila de `DET_RECLAMOS_CLIENTES`. Esto mantiene `DET_RECLAMOS_CLIENTES` como lo que es (historial append-only) y deja la migración visible como un hito propio en la línea de tiempo de cada ticket, consistente con cómo se registra cualquier otro cambio de resultado.

### 3. Decisión de facturación centralizada en un privado compartido

Se extrae la lógica común de cierre de `PROC_CERRAR_TICKET_PORTAL` a un nuevo procedure privado:

```
PRV_CERRAR_RECLAMO(P_COD_RECLAMO INTEGER, P_COD_USUARIO INTEGER, P_MOTIVO VARCHAR(...))
```

Responsabilidades (las mismas que hoy tiene `PROC_CERRAR_TICKET_PORTAL` internamente, más la decisión nueva):
1. Decide el `COD_RESULTADO_RECLAMO` de cierre: si el ticket tiene en `RECLAMOS_COMPROBANTES` un comprobante de tipo presupuesto con `APROBADO=1` y ningún comprobante con `TIPOS_COMPROBANTES.IVA_VENTAS=1` vinculado todavía → usa la macro nueva `TICKCIERREFACT` (resultado `A FACTURAR`); si no → usa la macro existente `TICKCIERRE` (resultado de cierre normal, sin cambios de comportamiento para el caso que no factura).
2. Inserta el hito (`MENSAJES_CLIENTES` + `DET_RECLAMOS_CLIENTES`) con ese resultado y el motivo recibido.
3. Marca `EVENTOS.REALIZADO=1` para los eventos del ticket (comportamiento ya existente, sin cambios).

`PROC_CERRAR_TICKET_PORTAL` (público, **modificado**) conserva su firma, su validación de operador (`DE_CREAR=1`) y la exigencia de motivo tal cual están hoy, y pasa a delegar el trabajo en `PRV_CERRAR_RECLAMO` tras esas validaciones. Comportamiento observable sin cambios para quien ya lo llama, salvo que ahora puede devolver el resultado `A FACTURAR` en vez de siempre el mismo.

**Fuera de esta pasada**: el procedure público para que el cliente confirme desde el portal (`PROC_CONF_RESOL_TICKET_PORTAL`, que delegaría en este mismo `PRV_CERRAR_RECLAMO`) y el botón "Vincular factura" (que cerraría `A FACTURAR` → `FACTURADO` reusando `PROC_ASOC_PRESUPUESTO_RECLAMO`) quedan para la próxima pasada — ver proposal.md. Mientras tanto, soporte cierra manualmente tras una confirmación recibida fuera del portal con `PROC_CERRAR_TICKET_PORTAL` + motivo libre, que ya cubre ese caso.

### 4. Dashboard y lista interna: consultas nuevas, sin tocar las del portal cliente

Cada uno de los 7 contadores de `abm/dashboardTicketsInterno` es una consulta sobre el último hito por ticket (mismo patrón de `ROW_NUMBER() OVER (PARTITION BY COD_RECLAMO ORDER BY FECHA_ORDEN DESC, COD_MENSAJE_CLIENTE DESC)` usado para relevar el estado actual), filtrando por `COD_RESULTADO_RECLAMO` (para los 4 de EN TRÁMITE y el de A FACTURAR) o por `COD_ESTADO_RECLAMO` (CANCELADO, PENDIENTE DE CONFIRMACIÓN DEL CLIENTE) o agregando un filtro de `FECHA_ORDEN < CURRENT_DATE - 10` (presupuesto sin respuesta). El click en cada contador pasa ese mismo criterio como filtro a `abm/misTicketsInterno` (mecanismo estándar de navegación entre formularios del IDE JK3, a definir el detalle de control/evento al tomar los formularios).

## Risks / Trade-offs

- **[Riesgo] Modificar `PROC_CERRAR_TICKET_PORTAL` es un cambio sobre un procedure en uso activo** (modificado por última vez el 2026-06-30/09-28 según metadata del webservice) → Mitigación: la firma y los campos de salida no cambian (riesgo MEDIO según la tabla de impacto de `JKMT_DONDE_SE_USA`), se preserva toda validación/efecto existente (motivo obligatorio, chequeo de operador, marcar eventos realizados), y el cambio de comportamiento solo es visible cuando corresponde facturar (antes: closing silencioso; después: resultado distinto). Confirmar en `FORM_ONLOAD`/el control de `detalleTicketInterno` qué JS exacto lo invoca antes de tocarlo, apenas se tome el formulario.
- **[Trade-off] Los tickets que caen en `A FACTURAR` no tienen forma de salir de ese resultado en esta pasada** (el botón "Vincular factura" queda para la próxima) → el contador del dashboard solo va a crecer hasta esa próxima pasada; es una limitación aceptada explícitamente por el desarrollador a cambio de un change más chico y sin tocar `detalleTicketInterno`/`detalleTicket` con UI nueva.
- **[Riesgo] La migración de ~1180 tickets activos inserta ~1180 hitos nuevos de una sola vez** → Mitigación: es un `INSERT` set-based (no fila por fila con lógica de negocio), se ejecuta como script en `db-scripts/` con confirmación explícita del desarrollador antes de correr, y no afecta el historial existente (solo agrega).
- **[Trade-off] La macro `TICKCIERREFACT` depende de que `PROC_GET_CONFIG_GENERAL_X_MACRO` admita agregar una fila de configuración nueva sin cambios de esquema** → a confirmar el nombre exacto y longitud máxima admitida de macro al escribir el script SQL (ver tasks.md).

## Open Questions

- Confirmar al tomar `abm/detalleTicketInterno` qué control/evento exacto invoca hoy `PROC_CERRAR_TICKET_PORTAL` (el `FORM_ONLOAD` que aparece en `JKMT_DONDE_SE_USA` es sospechoso de ser un falso positivo de búsqueda de texto — puede ser una referencia en comentario o configuración, no una llamada real en el load).
- Confirmar el nombre y la carpeta exacta en `db-scripts/` para los scripts de este change dado que toca varios formularios (ver regla del repo en `db-scripts/README.md` para el caso de más de un formulario) — a definir con el desarrollador antes de aplicar.
