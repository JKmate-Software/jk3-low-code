## Context

Ver `proposal.md` - Why. Datos relevados en el formulario real (VFS montado) y en la base:

- `RECLAMOS.COD_TIPO_TICKET` (`SMALLINT DEFAULT 9`, FK implícita a `TIPOS_TICKET.COD_TIPO_TICKET`)
  ya existe — se creó en el change archivado `2026-11-06-ba-agregar-tipo-ticket-detalle`, que también
  dejó precedente de nombrar el campo de salida `TIPO_TICKET` (`PROC_GET_INFO_TICKET_PORTAL`) para
  este mismo concepto. Este change reutiliza el mismo nombre de campo por consistencia.
- `TIPOS_TICKET` (`COD_TIPO_TICKET SMALLINT`, `DESCRIPCION VARCHAR(50)`, `ACTIVO SMALLINT`) es el
  catálogo real, sin cambios necesarios.
- `PROC_GET_TICKETS_ADMIN_PORTAL` tiene 5 bloques `SELECT`/`INTO` casi idénticos (una rama por
  `P_ORDEN_POR_AGENDA`/`P_ORDEN_DESC`) que seleccionan `R.TIPO_SISTEMA` pero no
  `R.COD_TIPO_TICKET` ni nada de `TIPOS_TICKET` — hay que tocar las 5 ramas.
- La columna "Tipo" de `GRID_MISTICKETS` es `CONTROL_GRID_17042216_3` (campo `TIPO_SISTEMA`). El
  único `ONPINTARCELDA` a nivel de grilla completa existente
  (`170421179-17042216-GRID_MISTICKETS_ONPINTARCELDA.js`) cubre `misTicketsInterno/
  fila-presupuesto-pendiente`, pinta el *fondo de fila* y siempre `return valor` sin tocar el
  contenido de ninguna celda.
- **Revisado durante la implementación (invalida el plan original de evento de columna, ver más
  abajo)**: `GRID_MISTICKETS` no se llena por binding declarativo de columnas — se llena 100% por JS
  manual en `eventos/170421179-FORM_SCRIPTS.js` (`armarFilasGrilla()` arma el HTML de cada celda por
  campo, y `renderizarGrillaTickets()` llama a `FuncionesGrillas.llenarGrillaConPost("GRID_MISTICKETS",
  filas, moverBusqueda)`). Prueba directa en el propio repo: el único evento `ONPINTARCELDA` de
  columna que existe hoy en esta grilla
  (`170421179-17042216-1-CONTROL_GRID_17042216_1_ONPINTARCELDA.js`) está deshabilitado con el
  comentario "Verificado que este evento no se dispara en GRID_MISTICKETS (la grilla se llena 100%
  por JS manual en FORM_SCRIPTS.js, no por binding declarativo de columnas) -- no hay tool para
  eliminarlo, se deja sin efecto." Crear un evento `ONPINTARCELDA` nuevo sobre
  `CONTROL_GRID_17042216_3` repetiría exactamente ese mismo problema (código muerto, que nunca se
  dispara). El punto de renderizado real de `TIPO_SISTEMA` es la línea
  `el.TIPO_SISTEMA = tipoTicket ? ... : ...;` dentro de `armarFilasGrilla()`
  (`eventos/170421179-FORM_SCRIPTS.js`).

## Goals / Non-Goals

**Goals:**
- Exponer `TIPO_TICKET` (vía `TIPOS_TICKET.DESCRIPCION`) desde `PROC_GET_TICKETS_ADMIN_PORTAL`,
  replicando el nombre de campo ya usado por `PROC_GET_INFO_TICKET_PORTAL` para el mismo concepto.
- Mostrarlo como segunda línea de la columna "Tipo" en `GRID_MISTICKETS`, sin tocar el Tipo Sistema.

**Non-Goals:**
- No se agrega filtro por Tipo de Ticket en el panel de filtros (ver proposal.md - Fuera de
  alcance).
- No se toca `dashboardTicketsCliente`, `dashboardTicketsInterno`, `misTareas` ni `pruebaAdjuntos`
  (consumidores existentes del mismo procedure, relevados en proposal.md - Impact): agregar un
  campo de salida nuevo no rompe su lectura actual por posición de columna con nombre (son
  datasets nombrados, no por índice), así que no requieren cambios de código para seguir
  funcionando igual.
- No se modifica `RECLAMOS` ni `TIPOS_TICKET` — la columna y el catálogo ya existen.

## Decisions

### Campo nuevo en PROC_GET_TICKETS_ADMIN_PORTAL: `TIPO_TICKET VARCHAR(50)`
Se agrega al `RETURNS` como `TIPO_TICKET VARCHAR(50)` (mismo ancho que `TIPOS_TICKET.DESCRIPCION`,
siguiendo `firebird-conventions` de usar el tipo real de la columna referenciada) y se obtiene con
un `LEFT JOIN TIPOS_TICKET TT ON TT.COD_TIPO_TICKET = R.COD_TIPO_TICKET` agregado a las 5 ramas
`FROM`/`JOIN` existentes — `LEFT JOIN` (no `JOIN`) porque el histórico puede tener el campo en
`NULL` pese al `DEFAULT 9` (filas insertadas antes de ese change), igual que hace
`PROC_GET_INFO_TICKET_PORTAL`.

Alternativa descartada: subselect `(SELECT DESCRIPCION FROM TIPOS_TICKET WHERE ...)` en vez de
`LEFT JOIN` — se prefiere `JOIN` porque ya es el patrón dominante en las 5 ramas de este procedure
para resolver nombres de catálogo (`CLIENTES`, `USUARIOS`, `ESTADOS_RECLAMOS`) y es más legible que
agregar un subselect más a un `SELECT` que ya tiene varios.

Nombre de alias de tabla: `TT` (no colisiona con ningún alias ya usado en las 5 ramas: `R`, `D`,
`RR`, `ER`, `CL`, `UD`, más los alias numerados de los `EXISTS`/subselects de presupuesto).

### No se agrega índice ni constraint nuevo
**Corrección durante la implementación**: a diferencia de lo asumido originalmente acá, `TIPOS_TICKET`
no tiene ningún índice ni PK declarada (`get_constraints`/`get_indices` solo devuelven dos `NOT NULL`,
sin PK) — por eso 3 de las 5 ramas del procedure, que usan `PLAN JOIN` explícito, fallaban en tiempo
de ejecución (`table or procedure TIPOS_TICKET is not referenced in plan`) hasta agregar `TT NATURAL`
a esos planes (Firebird exige que toda tabla del `FROM` figure en el plan explícito). No se agrega un
índice nuevo para evitar ese `NATURAL` porque la tabla es un catálogo chico (pocas filas) y el patrón
ya es el mismo que usa el resto del sistema para catálogos sin índice propio. No se formaliza la FK
`RECLAMOS.COD_TIPO_TICKET -> TIPOS_TICKET.COD_TIPO_TICKET` a nivel de constraint en este change (ya
se decidió no declararla en el change original que creó la columna — fuera de alcance acá).

### Columna "Tipo" de la grilla: editar `armarFilasGrilla()` en `FORM_SCRIPTS.js`, no un evento de columna
**Cambio de plan tras revisar el código durante la implementación** (ver Context más arriba): un
evento `ONPINTARCELDA` de columna nunca se dispararía en `GRID_MISTICKETS` — ya hay un precedente
confirmado de esto exactamente (columna 1, deshabilitada con comentario explícito). En su lugar, se
edita directamente la línea que arma `el.TIPO_SISTEMA` dentro de `armarFilasGrilla()`
(`eventos/170421179-FORM_SCRIPTS.js`, evento ya existente — se edita el `.js` directamente, sin tool
MCP, igual que cualquier otro cambio de código dentro de un evento ya existente) para que arme las
dos líneas:

```js
el.TIPO_SISTEMA = tipoTicket
    ? (el.TIPO_TICKET
        ? `<span>${tipoTicket}</span><div class="small text-muted">${el.TIPO_TICKET}</div>`
        : `<span>${tipoTicket}</span>`)
    : (el.TIPO_TICKET
        ? `<div class="small text-muted">${el.TIPO_TICKET}</div>`
        : `<span class="${CLASE_VACIO}">${TEXTO_VACIO}</span>`);
```

(se mantiene el `<span>`/`CLASE_VACIO`/`TEXTO_VACIO` ya usados por el resto de la función para no
romper el estilo existente de la celda cuando ninguno de los dos valores llega; **ajustado a pedido
del desarrollador durante la implementación**: si falta `TIPO_SISTEMA` pero sí llega `TIPO_TICKET`,
se muestra únicamente este último con el mismo formato `small text-muted` de la segunda línea -- sin
`<span>` superior ni placeholder -- y solo cuando ninguno de los dos llega se usa el fallback
`CLASE_VACIO`/`TEXTO_VACIO` ("-") ya estándar del resto de la función).

Alternativa descartada: agregar una columna de grilla nueva y separada para Tipo de Ticket (vía
`agregar_columna_grilla`) en vez de una segunda línea en la misma celda — se descarta porque la
tarea pide explícitamente una segunda línea dentro de la columna "Tipo" existente (ver mockup en
proposal.md), y porque agregar una columna nueva consume ancho horizontal adicional en una grilla
que ya tiene varias columnas.

## Risks / Trade-offs

- [Las 5 ramas de `PROC_GET_TICKETS_ADMIN_PORTAL` son casi idénticas — fácil olvidar una al
  agregar el `JOIN`/campo] → tasks.md desglosa una tarea explícita por cada una de las 5 ramas.
- [Agregar un segundo `JOIN` a un procedure que ya tiene varios `EXISTS`/subselects por fila podría
  afectar el plan de ejecución] → es un `LEFT JOIN` por PK (`TIPOS_TICKET.COD_TIPO_TICKET`), de
  costo equivalente a los `LEFT JOIN` ya existentes (`CLIENTES`, `USUARIOS`) sobre el mismo
  procedure; no se espera degradación de performance distinta a la ya aceptada para esos joins.
- [Confundir el nuevo evento de columna con el `ONPINTARCELDA` de grilla ya existente] → nombrarlo
  y documentarlo explícitamente como evento de `CONTROL_GRID_17042216_3`, sin tocar el archivo de
  `GRID_MISTICKETS_ONPINTARCELDA.js` existente.

## Open Questions

(ninguna)
