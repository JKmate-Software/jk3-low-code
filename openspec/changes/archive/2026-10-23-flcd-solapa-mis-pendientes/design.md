## Context

Ver proposal.md - Why. `abm/misTicketsInterno` ya resuelve "bandejas del equipo" con un patrón
establecido: un procedure de conteo dedicado (`PROC_GET_CONTEO_BANDEJAS`) separado del procedure que
trae la grilla (`PROC_GET_TICKETS_ADMIN_PORTAL`), estado de card activa en una variable JS, y
persistencia de filtros en la URL. Ese patrón es la base de este change — no se reemplaza, se extiende
con un segundo juego de cards en paralelo.

Dato clave de la exploración: el buscador `barraBusqueda` ("Buscar") no es un parámetro de ningún
procedure de este formulario — es búsqueda nativa de DataTables sobre las filas ya renderizadas,
client-side. Ninguna card de este formulario (ni las de equipo, ni las nuevas) lo recibe como filtro.

## Goals / Non-Goals

**Goals:**
- Agregar la solapa "Mis pendientes" sin modificar una sola línea de lógica de "Bandejas del equipo".
- Que el número de cada card de "Mis pendientes" coincida siempre con lo que muestra la grilla, para los
  filtros que sí viajan al servidor (Cliente, Prioridad, Tipo, Nro, fechas, Agendado a).

**Non-Goals:**
- Que las cards de "Mis pendientes" reaccionen al texto de "Buscar" (no es técnicamente posible sin
  duplicar esa lógica en SQL con `LIKE`, y las cards de equipo tampoco lo hacen hoy — se mantiene la
  misma convención).
- Tocar `select-responsable`, su lógica de valor por defecto por permisos (vive en la Plantilla
  compartida, fuera de este checkout), o `PROC_GET_TICKETS_ADMIN_PORTAL`/`PROC_GET_CONTEO_BANDEJAS`.
- Resolver el modelo de datos de estados/acciones (`mis_tickets_interno/consolidacion-estados-acciones`,
  change aparte).

## Decisions

### D1: Procedure nuevo dedicado para las cards de Mis pendientes, no cálculo client-side
Se evaluó calcular las 5 cards en el cliente, reusando el array que ya trae `cargarTickets()` filtrado a
`P_COD_USUARIO_RESPONSABLE` = usuario logueado — así cualquier filtro (incluido Buscar) sería trivial de
reflejar. Se descarta: el desarrollador prefiere no mezclar la fuente de la grilla (post-filtrada por
Abiertos/Cerrados, limitada a `P_CANTIDAD=1000`) con el cálculo de las cards, que necesita ver abiertos
y cerrados del usuario a la vez (para "Finalizados este mes") sin esa limitación de Mostrar. Un
procedure nuevo, `PROC_GET_CONTEO_MIS_PENDIENTES`, calcula las 5 en una sola llamada en la base,
análogo a cómo `PROC_GET_CONTEO_BANDEJAS` ya separa el conteo de la fuente de la grilla. Costo aceptado:
el texto de "Buscar" queda fuera del recálculo (ver Non-Goals) — igual que ya pasa con las cards de
equipo.

### D2: `PROC_GET_CONTEO_MIS_PENDIENTES` recibe los mismos parámetros "de servidor" que la grilla
Firma: `P_COD_USUARIO_RESPONSABLE` (el llamador siempre pasa `_usuario.COD_USUARIO`, nunca el valor de
`select-responsable`), `P_COD_CLIENTE`, `P_PRIORIDAD`, `P_TIPO_SISTEMA`, `P_NRO_TICKET`,
`P_FECHA_DESDE`, `P_FECHA_HASTA`, `P_FECHA_AGENDA`, `P_AGENDADO_A` — el mismo subconjunto de
`PROC_GET_TICKETS_ADMIN_PORTAL` que sí son filtros de servidor. Devuelve una sola fila con las 5
cantidades y los 2 datos de contexto que no son un simple conteo (hora de la próxima agenda de hoy,
antigüedad en días del ticket más viejo sin movimiento). Todas las comparaciones de estado/resultado son
por código (`COD_RESULTADO_RECLAMO`, `ESTADOS_RECLAMOS.FINALIZADO`), nunca por el texto `ESTADO`/
`DESCRIPCION` — igual que ya hace `PROC_GET_CONTEO_BANDEJAS`, y requisito explícito del desarrollador
dado que el catálogo de estados/resultados está en migración
(`mis_tickets_interno/consolidacion-estados-acciones`).

El patrón de "último hito por ticket" (`NOT EXISTS` sobre `DET_RECLAMOS_CLIENTES` con `PLAN` explícito)
se copia tal cual de `PROC_GET_CONTEO_BANDEJAS`/`PROC_GET_TICKETS_ADMIN_PORTAL` — no se reinventa, y se
mantiene el `PLAN (D2 INDEX (PK_DET_RECLAMOS_CLIENTES))` explícito (sin esto, el `NOT EXISTS` queda
colgado en producción con el volumen real de `DET_RECLAMOS_CLIENTES`).

### D3: `P_COD_USUARIO_RESPONSABLE` de Mis pendientes se fija en JS, no en el combo
`select-responsable` sigue siendo el combo existente, sin tocar su lógica de default por permisos. En la
solapa "Mis pendientes", tanto la llamada a `PROC_GET_CONTEO_MIS_PENDIENTES` como la llamada a
`PROC_GET_TICKETS_ADMIN_PORTAL` para la grilla reciben `P_COD_USUARIO_RESPONSABLE = _usuario.COD_USUARIO`
de forma hardcodeada en el JS de esta solapa, independientemente de `filtrosActivos.responsable` (el
valor del combo). El combo queda visualmente intacto e interactivo en todo momento; su valor solo se usa
cuando la solapa activa es "Bandejas del equipo". No hace falta deshabilitar ni restaurar nada.

### D4: "Finalizados este mes" en la grilla requiere una segunda fuente de datos
`cargarTickets()` ya filtra su resultado por Abiertos/Cerrados antes de llegar a la grilla
(`mostrarCerrados`). Como "Finalizados este mes" debe verse en la grilla aunque "Mostrar" esté en
"Abiertos", al hacer click en esa card se dispara una llamada aparte a `PROC_GET_TICKETS_ADMIN_PORTAL`
(mismos filtros + `P_COD_USUARIO_RESPONSABLE` = usuario logueado) sin aplicar el filtro
Abiertos/Cerrados, y de esa respuesta se toman solo los tickets con último `COD_RESULTADO_RECLAMO` en
`{5, 16}` del mes en curso — igual que las otras 4 cards de "Mis pendientes" filtran la respuesta normal
de `cargarTickets()`.

### D5: Reutilización visual, no duplicación de componente
Las cards de "Mis pendientes" reusan `htmlCardBandeja`/`.card-bandeja-trabajo` (mismo HTML, mismo CSS,
mismo mecanismo de card activa) definiendo un nuevo objeto de configuración `MIS_PENDIENTES` análogo a
`BANDEJAS_TRABAJO`/`BANDEJAS_CERRADOS` en `eventos/170421179-FORM_SCRIPTS.js`, con un color de familia
propio por card (a definir en tasks.md, sin colisionar con los ya usados por bandejas de equipo). El
control de solapas (`#selector-solapas-vista`) reusa el mismo patrón visual que `#selector-mostrar`
(grupo de botones, clase `.active`), no un componente de tabs de Bootstrap nuevo.

## Risks / Trade-offs

- **Imprecisión ya existente de `TIENE_AGENDA_ACTIVA`/`AGENDA_FECHA`**: `AGENDA_FECHA` sale del último
  `EVENTO` del ticket (sin filtrar por anulación), mientras que `TIENE_AGENDA_ACTIVA` sale de
  `MIG_TICKET_AGENDA` sin `FECHA_HORA_ANULACION` — no son necesariamente el mismo evento. → Mitigación:
  ninguna, es el mismo criterio que ya usa la columna Agenda de la grilla hoy; corregirlo es un change
  aparte, fuera de alcance.
- **`localStorage` es por navegador, no por cuenta sincronizada entre dispositivos**: un operador que
  cambia de PC no conserva su última solapa elegida. → Mitigación: ninguna necesaria, es una preferencia
  de UI de bajo impacto (vuelve a "Bandejas del equipo" por defecto).
- **Dos llamadas a `PROC_GET_TICKETS_ADMIN_PORTAL` al clickear "Finalizados este mes"** (una ya en
  caché de `cargarTickets()`, otra nueva sin filtro Abiertos/Cerrados) → Mitigación: el volumen por un
  solo responsable es bajo (nunca cerca del tope `P_CANTIDAD=1000`), no se espera impacto de
  performance perceptible.

## Open Questions

- Nombre exacto del campo con el nombre visible del usuario logueado en `_usuario` (client-side, objeto
  definido en la Plantilla compartida, fuera de este checkout) — probablemente `NOMBRE`/`ALIAS` por
  analogía con `USUARIOS.NOMBRE`/`USUARIOS.ALIAS` ya usados en `PROC_GET_TICKETS_ADMIN_PORTAL`. No
  cambia ningún requirement ni el enfoque: se confirma con un `console.log(_usuario)` al empezar la
  implementación (tasks.md).
