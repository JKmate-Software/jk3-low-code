# Pasaje a producción — Tickets Interno (análisis y plan)

Fecha del análisis: 2026-10-27. Alcance confirmado con el desarrollador: el change fundacional
`flc-estados-accionables-tickets` (todavía no archivado en OpenSpec) y los 12 changes `flcd-*`
archivados entre 2026-10-22 y 2026-10-26 que corrigen/extienden ese mismo trabajo, más algunos fixes
puntuales aplicados sin change formal (`fix-motivo-cierre-se-muestra-como-hito`,
`fix-comparacion-estado-vs-resultado`, `fix-asociar-factura-hora-y-mensaje-duplicado`,
`optimizar-proc-get-dash-tickets-resumen-ultimo-detalle-first`). Quedan fuera de este pasaje el resto
de los ~45 changes archivados de octubre (no relacionados con tickets interno).

Formularios tocados: `abm/dashboardTicketsInterno`, `abm/misTicketsInterno`, `abm/detalleTicketInterno`,
`abm/misTickets` (portal cliente, badges), y el webservice que expone `PROC_ASOC_PRESUPUESTO_RECLAMO`
desde "Emisión de Comprobante V2". El pasaje de UI/controles lo hace el desarrollador con su propia
herramienta de sincronización JK3 — este documento cubre la parte de base de datos.

## 0. Bloqueante a resolver antes de poder ejecutar nada

Esta sesión no tiene ninguna conexión MCP activa a una base de producción: `firebird-clientes` está
conectado pero con el registro vacío (`bases-firebird.json` → `"bases": {}`, `list-databases` devuelve
`"databases":[]`), y el único Firebird con datos reales conectado es `firebird-desarrollo`
(`CREAR_JK3_DEV.fdb`). El desarrollador mencionó que hay "otro MCP de CREAR conectado a la base de
producción" — hace falta confirmar cuál es (¿se registra un alias en `firebird-clientes` vía el panel
admin, o es un MCP server distinto que hay que habilitar en esta sesión?) antes del paso de ejecución.

## 1. Orden recomendado: BD antes que UI

Varios procedures cambiaron de **contrato** (columnas de salida nuevas, parámetros nuevos obligatorios)
y el JS ya sincronizado en DESARROLLO depende de esos contratos nuevos:

- `PROC_GET_TICKETS_ADMIN_PORTAL` ahora devuelve `COD_RESULTADO_RECLAMO` (lo consume
  `170421179-FORM_SCRIPTS.js` de `misTicketsInterno`).
- `PROC_ASOC_PRESUPUESTO_RECLAMO` (o su reemplazo consolidado) agrega el parámetro obligatorio
  `P_COD_USUARIO`, invocado desde "Emisión de Comprobante V2".

**Si se sincroniza la UI a producción antes que la BD, esas pantallas van a fallar al llamar a un
procedure que en producción todavía no tiene el contrato nuevo.** Orden seguro: aplicar todos los
scripts de BD de la sección 3 primero, verificar, y recién después sincronizar los formularios.

## 2. Decisiones que necesitan tu confirmación explícita antes de armar el script final

Estos puntos **no** son automatizables — el inventario (hecho leyendo el contenido completo de los 57
scripts aplicados en DESARROLLO) encontró 4 situaciones donde replicar literalmente lo que pasó en
DESARROLLO no es necesariamente lo que querés en producción:

1. ~~Regresión `COLENVPRES`~~ **RESUELTO (2026-10-27, verificado contra la base viva)**: el análisis
   inicial (basado en comparar el contenido de los dos scripts) sugería que
   `20261022-flcd-fix-hito-asignacion-proc-ins-men.sql` pisaba, el mismo día, la lógica de
   `COLENVPRES` agregada por `20261022-flcd-fix-cotizacion-interna-resultado.sql`. Se verificó con
   `describe-procedure` contra `firebird-desarrollo` el `PROC_INS_MEN_TICKET_PORTAL` **realmente
   vigente hoy en DESARROLLO**, y coincide textualmente con `flcd-fix-cotizacion-interna-resultado.sql`
   (incluye `V_NUEVO_COD_RESULTADO_RECLAMO` y la resolución por macro `COLENVPRES`): el orden real de
   aplicación en DESARROLLO fue el inverso al que sugiere el nombre de archivo/fecha de
   `flcd-fix-hito-asignacion-proc-ins-men.sql`, que **nunca llegó a pisarlo**. No hay ninguna regresión
   viva — no hace falta ningún script adicional.
   **Ajuste al plan**: en el Bloque 6 (sección 5), desplegar `20261022-flcd-fix-cotizacion-interna-resultado.sql`
   como versión final de `PROC_INS_MEN_TICKET_PORTAL` para esa fecha, y mover
   `20261022-flcd-fix-hito-asignacion-proc-ins-men.sql` a la lista de superados — **no correrlo en
   producción** (si se corre después del anterior, sí introduciría la regresión que en DESARROLLO nunca
   llegó a pasar). Queda como nota para el repo: el nombre/fecha de archivo en `db-scripts/` no reflejó
   el orden real de ejecución en este caso puntual — vale la pena, en la próxima revisión de ese change,
   dejar una aclaración en el encabezado de `flcd-fix-hito-asignacion-proc-ins-men.sql` para que no
   vuelva a confundir a alguien que lea solo los archivos.
2. **Fix de un ticket puntual de DESARROLLO**: `dashboardTicketsInterno/20261021-fix-reclasificar-ticket-74819.sql`
   hardcodea `COD_RECLAMO=74819` y `COD_MENSAJE_CLIENTE=18455` — es la corrección de un dato específico
   de esta base, no un patrón de negocio. Ese ticket no existe en producción con ese código; **no
   correrlo en producción** (o verificar primero si hace falta un equivalente ahí).
3. ~~`flc-estados-accionables-tickets` sigue sin terminar~~ **RESUELTO (2026-10-28)**: tareas 5 (las 7
   stat-cards/contadores del dashboard interno), 7 (tests Playwright) y 8 (verificación manual con vos)
   quedan pendientes (`[ ]` en `tasks.md`). El catálogo y los procedures de backend ya están completos y
   probados; lo que falta es pura UI nueva (aditiva, no rompe nada existente). **Decisión del
   desarrollador: pasar la BD igual y dejar el dashboard de 7 colas para una próxima sincronización de
   UI** — no bloquea este pasaje.
4. **`emision_de_comprobante_v2/20261023-flcd-fix-asociar-presupuesto-cambia-estado.sql`**: no quedó
   100% claro si está superseded por la cadena de `detalleTicketInterno` del 2026-10-26
   (`fix-presupuesto-asociado-hora-y-mensaje-hito.sql` → `fix-comparacion-estado-vs-resultado.sql`,
   que termina re-creando `PROC_ASOC_PRESUPUESTO_RECLAMO`). Lo que sí es seguro: ese script agrega el
   parámetro obligatorio `P_COD_USUARIO` — confirmar que el webservice/formulario de producción ya lo
   pasa antes de desplegar la versión que corresponda del procedure.

## 3. Scripts a verificar/ajustar manualmente antes de correr en producción (hardcodes de DESARROLLO)

La mayoría de los 41 scripts no-superados resuelve códigos por subquery/texto o `GEN_ID` — ya escritos
pensando en ser portables. Los que **sí** tienen valores fijos de DESARROLLO y necesitan remapeo o
verificación contra el catálogo real de producción antes de ejecutarse:

| Script | Qué está hardcodeado | Acción antes de producción |
|---|---|---|
| `misTicketsInterno/20261021-catalogo-resultados-reclamos.sql` | Múltiples `COD_RESULTADO_RECLAMO` (18,17,11,15) y listas `IN` de hasta 12 códigos, más `COD_ESTADO_RECLAMO=101` literal | Remapear a mano contra el catálogo real de producción — es el de mayor superficie de hardcode de toda la tanda |
| `misTicketsInterno/20261021-catalogo-estados-reclamos.sql` | `COD_ESTADO_RECLAMO = 4,101,8,6,7,5` (mitigado por guard de texto) | Verificar; si no coincide, el UPDATE no afecta filas (falla silenciosa, no corrupción) |
| `misTicketsInterno/20261021-migrar-tickets-abiertos-a-equivalente-activo.sql` | Mapeo `CASE` completo `3→11, 10→11, 2→14, 4→14, 9→14, 6→12` sin resolución por texto | **Recalcular la tabla de equivalencias contra producción** — toca `DET_RECLAMOS_CLIENTES` real y **no tiene rollback** (ver sección 4) |
| `detalleTicketInterno/20261023-insert-config-ticket-facturado.sql` | `VALOR_ENTERO=16` literal para "FACTURADO" (el resto del sistema resuelve esto por subquery) | Reemplazar por subquery contra `RESULTADOS_RECLAMOS` o verificar que el código coincide en producción |
| `misTicketsInterno/20261023-proc-get-conteo-mis-pendientes.sql` | `COD_RESULTADO_RECLAMO=14`, `NOT IN (8,19,17)`, `IN (5,16)` | Verificar (bajo riesgo, es de solo lectura — afecta un contador del dashboard) |
| `misTicketsInterno/20261021-fix-semaforo-proc-get-mens*-x-*.sql` (2 scripts) | `COD_ESTADO_RECLAMO=4` para "NUEVO" | Verificar (bajo riesgo, solo lectura) |
| `misTicketsInterno/20261021-repuntar-macro*.sql` (2 scripts) | `COD_ESTADO_RECLAMO=2`/`=3` como filtro adicional | Verificar (bajo riesgo, el valor principal sí se resuelve por texto) |
| `mis_tickets/20261026-orden-filtro-nuevo.sql` | `COD_ESTADO_RECLAMO=4` para NUEVO | Verificar |

## 4. Rollback faltante — acción obligatoria

`misTicketsInterno/20261021-migrar-tickets-abiertos-a-equivalente-activo.sql` no tiene script de
rollback (el propio encabezado lo reconoce: se ejecutó en DESARROLLO antes de generar el respaldo, y
ahí se aceptó sin rollback por ser solo 6 tickets de bajo riesgo). **En producción esto no es opcional**:
antes de correr este UPDATE hay que respaldar manualmente `(COD_RECLAMO, COD_MENSAJE_CLIENTE,
COD_RESULTADO_RECLAMO)` de las filas que va a afectar el `WHERE` del script.

## 5. Orden final de ejecución recomendado (BD)

Agrupado por bloque funcional, dentro de cada bloque en orden cronológico. **No** incluye los scripts
superseded (ver detalle completo de cuáles son y por qué en el histórico de esta conversación/tasks.md
de cada change) — se reemplazan directamente por la versión final de cada cadena.

**Bloque 1 — Catálogo base (`flc-estados-accionables-tickets`)**
1. `dashboardTicketsInterno/20261020-alta-estado-pendiente-confirmacion-cliente.sql`
2. `dashboardTicketsInterno/20261020-fix-estado-resultado-a-presupuestar.sql`
3. `dashboardTicketsInterno/20261020-alta-resultados-colas-de-trabajo.sql`
4. `dashboardTicketsInterno/20261020-alta-macro-tickfact.sql` + `20261020-fix-valor-entero-macro-tickfact.sql`
5. `dashboardTicketsInterno/20261020-alta-macros-colas-trabajo.sql` + `20261020-fix-macro-est10dias.sql`
6. `dashboardTicketsInterno/20261020-alta-columnas-filtro-estados-reclamos.sql`
7. `dashboardTicketsInterno/20261020-alta-proc-get-estados-filtro.sql`
8. `dashboardTicketsInterno/20261020-alta-proc-get-colas-trabajo-tickets.sql`

**Bloque 2 — Cierre de tickets (usar la versión FINAL directamente, no la cadena completa)**
9. `detalleTicketInterno/20261027-fix-motivo-cierre-se-muestra-como-hito.sql` (contiene el
   `PRV_CERRAR_RECLAMO` final — reemplaza a las versiones del 20261020 y 20261026)
10. `dashboardTicketsInterno/20261020-modificar-proc-cerrar-ticket-portal.sql` (delega en el anterior)

**Bloque 3 — Migración de datos reales (ventana de mantenimiento, ver sección 6)**
11. `dashboardTicketsInterno/20261020-migrar-tickets-activos-a-en-gestion-update.sql` (~1259 tickets;
    rollback ya existe en `rollback/`)
12. [Decisión 2 de la sección 2] `dashboardTicketsInterno/20261021-fix-reclasificar-ticket-74819.sql`
    — **NO correr**, es un ticket puntual de DESARROLLO
13. `misTicketsInterno/20261021-migrar-tickets-abiertos-a-equivalente-activo.sql` — **generar backup
    manual antes** (sección 4), remapear códigos contra producción (sección 3)

**Bloque 4 — Catálogo y SPs de `misTicketsInterno` (`flc-reordenar-estados-acciones-tickets`)**
14. `misTicketsInterno/20261021-alta-columna-activo-resultados.sql`
15. `misTicketsInterno/20261021-catalogo-estados-reclamos.sql` (remapear, sección 3)
16. `misTicketsInterno/20261021-fix-visible-filtro-nuevo.sql`
17. `misTicketsInterno/20261021-catalogo-resultados-reclamos.sql` (remapear, sección 3)
18. `misTicketsInterno/20261021-filtrar-activo-get-resultados-reclamos.sql`
19. `misTicketsInterno/20261021-fix-semaforo-proc-get-mensajes-pend-x-usu2.sql`
20. `misTicketsInterno/20261021-fix-semaforo-proc-get-mens-pend-x-cli.sql`
21. `misTicketsInterno/20261021-repuntar-macro-presaproti.sql`
22. `misTicketsInterno/20261021-repuntar-macros-tickcierre-tickagend.sql`
23. `misTicketsInterno/20261021-optimizar-conteo-bandejas-plan.sql`

**Bloque 5 — Grilla de `misTicketsInterno` (versión final, con índice primero)**
24. `misTicketsInterno/20261023-optimizar-get-tickets-admin-portal-indice-ultimo-detalle.sql`
    (aplicar **solo el `CREATE INDEX`**, el cuerpo del proc de este script queda superseded)
25. `misTicketsInterno/20261023-optimizar-orden-tickets-admin-portal.sql` (versión final de
    `PROC_GET_TICKETS_ADMIN_PORTAL`)
26. `misTicketsInterno/20261023-proc-get-conteo-mis-pendientes.sql` (verificar hardcodes, sección 3)
27. `mis_tickets/20261026-orden-filtro-nuevo.sql`

**Bloque 6 — Hitos/asignación y preselección (`detalleTicketInterno`, 2026-10-22)**
28. `detalleTicketInterno/20261022-flcd-fix-hito-asignacion-alter-tabla.sql`
29. `detalleTicketInterno/20261022-flcd-fix-hito-asignacion-proc-get-hitos.sql`
30. `detalleTicketInterno/20261022-flcd-fix-cotizacion-interna-resultado.sql` — versión FINAL de
    `PROC_INS_MEN_TICKET_PORTAL` (confirmada contra la base viva de DESARROLLO, ver Decisión 1 de la
    sección 2); **no correr** `20261022-flcd-fix-hito-asignacion-proc-ins-men.sql` (queda superseded)
31. `detalleTicketInterno/20261022-flcd-fix-preseleccion-estado-info-ticket.sql`

**Bloque 7 — Facturación (`flcd-asociar-factura-ticket-interno`, versión final consolidada)**
32. `detalleTicketInterno/20261023-add-permite-facturar-usuarios.sql`
33. `detalleTicketInterno/20261023-alter-proc-get-usuarios-presupuestan.sql`
34. `detalleTicketInterno/20261023-insert-config-ticket-facturado.sql` (ajustar hardcode, sección 3)
35. `detalleTicketInterno/20261026-fix-asociar-factura-hora-y-mensaje-duplicado.sql` (versión final de
    `PROC_ASOCIAR_FACTURA_TICKET`, reemplaza a `20261023-create-proc-asociar-factura-ticket.sql` y
    `20261026-ajustar-hito-mensaje-asociar-factura.sql`)

**Bloque 8 — Consolidador de agenda/presupuestos (versión final)**
36. `detalleTicketInterno/20261026-fix-comparacion-estado-vs-resultado.sql` (recrea en un solo script
    `PROC_GRABAR_EVENTO`, `PROC_ASOC_PRESUPUESTO_RECLAMO`, `PROC_APR_PRES_TICKET_PORTAL` y
    `PROC_RECH_PRES_TICKET_PORTAL` — reemplaza toda la cadena de fixes del 2026-10-26 de estos mismos
    procedures) — **antes de correrlo, resolver la Decisión 4 de la sección 2** (parámetro
    `P_COD_USUARIO` nuevo, confirmar que "Emisión de Comprobante V2" en producción ya lo pasa)

**Bloque 9 — Info del ticket (`flcd-estado-accion-detalle-ticket-interno`)**
37. `detalleTicketInterno/20261026-agregar-resultado-info-ticket.sql`

**Bloque 10 — Optimización de solo lectura (sin change formal)**
38. `dashboardTicketsInterno/20261023-optimizar-proc-get-dash-tickets-resumen-ultimo-detalle-first.sql`

## 6. Ventana de mantenimiento y comunicación

El Bloque 3 actualiza directamente el último hito de ~1259+ tickets reales (los que hoy están en
resultados viejos como "EN TRÁMITE" genérico, "INICIADO", etc.) y los re-clasifica — esto cambia
visiblemente, de un momento a otro, lo que ve tanto el cliente en el portal como soporte en el
dashboard interno. Recomendado:
- Avisar al equipo de soporte antes de ejecutar (van a ver aparecer la clasificación "EN GESTIÓN" de
  golpe en tickets que hoy ven con otro resultado).
- Ejecutar en una ventana de bajo tráfico.
- Tener a mano el rollback de `dashboardTicketsInterno/rollback/20261020-migrar-tickets-activos-a-en-gestion-update-rollback.sql`
  y el backup manual del Bloque 3.13 antes de arrancar.

## 7. Revisión pendiente marcada en el proposal original (no resuelta todavía)

El proposal de `flc-estados-accionables-tickets` marca como **BREAKING** (a nivel de datos, no de
contrato de API) que los literales de texto `INICIADO`/`INICIADO Y EN TRÁMITE`/`A PRESUPUESTAR` dejan
de existir en `ESTADOS_RECLAMOS.ESTADO`, y pide revisar "cualquier consumidor externo al
portal/admin que dependa de esos literales" — ese relevamiento quedó pendiente en el proposal y no se
resolvió en ninguno de los changes posteriores. Antes de este pasaje, confirmar si existe algún
reporte, integración o app externa a JK3 que lea esos literales directamente.

## 8. Checklist de verificación post-deploy

- Confirmar en producción: `ESTADOS_RECLAMOS` tiene la fila nueva "PENDIENTE DE CONFIRMACIÓN DEL
  CLIENTE"; `RESULTADOS_RECLAMOS` tiene las 7 filas nuevas con los códigos reales que les asignó el
  `GEN_ID` de producción (van a ser distintos a los de DESARROLLO, es esperado).
- 0 tickets activos con último resultado en los 4 valores viejos tras el Bloque 3 (misma query de
  verificación que uso el desarrollador en DESARROLLO, task 4.3 de `flc-estados-accionables-tickets`).
- Cerrar un ticket de prueba sin presupuesto → mismo resultado de cierre que antes del pasaje.
- Cerrar un ticket de prueba con presupuesto aprobado sin factura → pasa a "A FACTURAR" y aparece en
  el conteo correspondiente.
- Asociar una factura desde `detalleTicketInterno` a un ticket en "A FACTURAR" → pasa a "FACTURADO".
- Grilla de `misTicketsInterno` carga en tiempo similar al de DESARROLLO tras el Bloque 5 (el
  optimizador necesita el índice del paso 24 para no volver a los ~3,6s originales).

## 9. Inventario de sincronización de UI

Inventario leído de `tasks.md`/`proposal.md` de los 13 changes de este pasaje (más los 4 fixes sin
change formal, confirmados 100% BD — sin impacto de UI). Esta sección es para la herramienta de
sincronización JK3 del desarrollador; la sección de BD de este documento ya cubrió todo lo de SPs,
tablas y catálogo. Cuando un control/evento quedó **superseded** por un change posterior (reescrito o
revertido), se marca explícitamente para no sincronizar la versión intermedia.

### `abm/dashboardTicketsInterno` (COD_PROCESO_SISTEMA no relevado en los tasks.md leídos)

- **`flc-estados-accionables-tickets`, tarea 5 — DIFERIDA, no sincronizar en este pasaje.** Backend
  (`PROC_GET_COLAS_TRABAJO_TICKETS` + 6 macros) ya está en producción desde el Bloque 1, pero el
  HTMLBOX de las 7 stat-cards nuevas y su wiring de click nunca se crearon (tasks 5.1-5.3 quedaron
  `[ ]`). Nada que sincronizar acá todavía.

### `abm/misTicketsInterno` (COD_PROCESO_SISTEMA `170421179`)

El formulario con más cambios de UI de todo el pasaje. Varios changes reescribieron la misma zona —
sincronizar el **estado final**, no la secuencia intermedia:

- **Webservices a linkear** (`crear_webservice_desde_procedure` + `linkear_webservice_formulario`):
  `PROC_GET_ESTADOS_FILTRO`, `PROC_GET_COLAS_TRABAJO_TICKETS` (de `flc-estados-accionables-tickets`;
  el segundo ya no se invoca desde este formulario, pero quedó linkeado sin deslinkear),
  `PROC_GET_CONTEO_BANDEJAS` (de `flcd-reorganizar-mis-tickets-interno`), `PROC_GET_CONTEO_MIS_PENDIENTES`
  (de `flcd-solapa-mis-pendientes`). Los dos primeros necesitaron corregir el SSQL generado
  (`PROC_X()` → `PROC_X`, sin paréntesis vacíos) vía `modificar_webservice`.
- **Controles — estado final tras `flcd-reorganizar-mis-tickets-interno`** (reemplaza por completo lo
  que había armado `flc-estados-accionables-tickets` tarea 6.2 — badges dinámicos + HTMLBOX de colas
  en un contenedor aparte quedaron eliminados de nuevo):
  - `CONTROL_FORM_17042217` reescrito (`modificar_control`) con el markup de las cards de bandejas de
    trabajo (6-8 cards según `mostrarCerrados`).
  - Eliminados (`eliminar_control`): `badge-presupuesto-pendiente`, `badges-estado-dinamicos`
    (`#contenedor-badges-estado`), `BTN_CANCELADO_FINALIZADO`, `SWITCH_TODO_NINGUNO` (hijos de
    `CONTROL_FORM_17042223`).
  - Nuevo selector Abiertos/Cerrados (`crear_control`) en el lugar de `BTN_CANCELADO_FINALIZADO`.
  - Nuevo contenedor "Más filtros" (`crear_control`, hijo de `CONTROL_FORM_17042222`) + `mover_control`
    de `select-prioridad`, `select-tipo`, `select_agendado_a`, `filtro-fecha-desde`,
    `filtro-fecha-hasta`, `filtro-fecha-agenda` y `CONTROL_FORM_1704278` hacia ese contenedor.
  - `modificar_control` sobre `select-responsable` (default "Todo el equipo").
  - `modificar_control` + `mover_control` sobre `chk_modo_reducido` (pasa a representar "Vista
    ampliada", reubicado arriba de `GRID_MISTICKETS`).
  - `modificar_control` sobre `CONTROL_GRID_17042216_14` (título → "Próxima acción · Estado") y
    `eliminar_columna_grilla` sobre `CONTROL_GRID_17042216_5` (columna ESTADO vieja, eliminada).
  - `modificar_columna_grilla` (propiedad `POSICION`) reordenando toda la grilla: NRO · ASUNTO ·
    CLIENTE · Próxima acción · Estado · RESPONSABLE · TIPO · PRIORIDAD · ULTIMA AGENDA · ACTUALIZADO ·
    ACCIONES; `CONTROL_GRID_17042216_13` (PRESUPUESTO) quedó oculta (`OCULTA: 1`), no eliminada.
- **Controles — ajuste posterior `flcd-corregir-boton-limpiar-y-orden-mis-tickets-interno`**:
  `mover_control` de `CONTROL_FORM_1704278` ("Ordenar por") y `BTN_LIMPIAR` (`17042224`) a
  `CONTROL_FORM_17042222`, visibles sin desplegar "Más filtros".
- **Controles — `flcd-ocultar-actividad-reciente-mis-tickets-interno`**: `modificar_control` sobre
  `CP1_CONTROL_FORM_17042207` → `ACTIVO: 0` (el compilador excluye del todo los controles inactivos
  del `form.json` generado).
- **Controles — `flcd-solapa-mis-pendientes`**: `crear_control` de `#selector-solapas-vista` (hijo de
  `CONTROL_FORM_17042217`), un `<span>` de texto de contexto, y `#contenedor-mis-pendientes` (mismo
  nivel que el contenedor de bandejas de equipo).
- **Eventos editados directamente** (sin tool MCP de creación — código ya existente):
  `170421179-FORM_SCRIPTS.js` (el más tocado: tokens de cola de trabajo, `BANDEJAS_TRABAJO`/
  `BANDEJAS_CERRADOS`, `bandejaActiva`/`mostrarCerrados`, `MIS_PENDIENTES`/`cargarConteoMisPendientes`/
  `solapaActiva`/`bandejaMiaActiva`, `actualizarBotonMasFiltros` + listener `shown/hidden.bs.collapse`,
  formato de valores vacíos, `getEstiloBandeja`, `formatearHoraMisPendientes` — renombrada desde
  `formatearHora` por colisión con la Plantilla compartida), `170421179-FORM_ONLOAD.js`/
  `170421179-FORM_onLoad.js` (misma pantalla, dos nombres de archivo vistos en los tasks — verificar
  cuál es el real en este checkout: espera de `codigosColaTrabajoListos`, aplica `solapaActiva`
  inicial, comentado el bloque de `PROC_GET_ACTIVIDAD_RECIENTE`), `170421179-17042224-
  BTN_LIMPIAR_CLICK.js` (resetea `colaTrabajoActiva`, valor de "Ordenar por" a `'6'`),
  `170421179-17042216-GRID_MISTICKETS_ONPINTARCELDA.js` (o el archivo que resuelve esa columna —
  badge de "Próxima acción" + estado en texto chico).
- **CSS embebido**: bloque `<style>#estilo-bandejas-trabajo` (clases de badge pill, estilo de card
  activa, switch deslizante) inyectado una vez desde JS — no es un control de plataforma, viaja
  dentro de los `.js` de arriba.

### `abm/misTickets` — portal cliente (COD_PROCESO_SISTEMA `170421172`)

De `flcd-corregir-estados-hardcodeados-mis-tickets-interno`:

- **Webservice**: `linkear_webservice_formulario` de `PROC_GET_ESTADOS_FILTRO` a este formulario.
- **Controles**: `eliminar_control` sobre 8 `BADGE` fijos dentro de `CONTROL_FORM_17042226`:
  `1704274`, `1704275`, `1704272`, `1704276`, `17042259`, `17042258`, `17042260`, `17042323`. **No**
  tocar `1704273` (`badge-todos`). `crear_control` de un `DIV` contenedor vacío
  `#contenedor-badges-estado`, inmediatamente después de `badge-todos`.
- **Eventos**: `170421172-FORM_ONLOAD.js` (invoca `PROC_GET_ESTADOS_FILTRO` antes de `cargarTickets`,
  callback `renderizarBadgesEstado`), `170421172-FORM_SCRIPTS.js` (función `renderizarBadgesEstado`
  nueva).

### `abm/detalleTicketInterno` (COD_PROCESO_SISTEMA `170421176`) y `abm/detalleTicket` (`170421168`)

- **`flcd-fix-hito-asignacion-ticket-portal`**: edición directa de evento existente en **ambos**
  formularios — `construirElementosHito` en `170421176-FORM_SCRIPTS.js` y
  `170421168-FORM_SCRIPTS.js`: reemplazar
  `hito.TIPO_HITO === 'ASIGNACION' || hito.TIPO_HITO === 'CAMBIO_ESTADO'` por
  `hito.ES_HITO_SISTEMA === 1`.
- **`flcd-fix-preseleccion-estado-detalle-ticket`**: solo `abm/detalleTicketInterno`. Editar
  `170421176-FORM_ONLOAD.js`: reemplazar
  `JKSelectInstances['select-estado'].selectItem(datos.COD_ESTADO, datos.ESTADO)` por
  `JKSelectInstances['select-estado'].selectItem(datos.COD_RESULTADO_RECLAMO_VIGENTE, datos.ESTADO)`.
  `abm/detalleTicket` no se toca (no tiene `select-estado`).
- **`flcd-asociar-factura-ticket-interno`**: solo `abm/detalleTicketInterno`.
  - Webservice: `crear_webservice_desde_procedure` de `PROC_ASOCIAR_FACTURA_TICKET`
    (`COD_METODO_WEBSERVICE=1707775` en DESARROLLO) + `linkear_webservice_formulario`.
  - Browser: `linkear_browser_formulario` de `BrowserComprobantesXNro`
    (`COD_FORMULARIO_BROWSER=1008420`, ya existente, no se crea) a este formulario.
  - Control: `modificar_control` sobre `CONTROL_FORM_1704235` (controlId `17042156`, panel
    `card-presupuesto`) agregando `#wrapper-boton-factura` (oculto `d-none`) con `#btn-asociar-factura`
    adentro, como hermano del wrapper existente de "Asociar presupuesto". **No** es un control BUTTON
    nuevo vía `crear_control` — es HTML embebido en el `TEXTO` del panel existente.
  - Control nuevo: modal `modal-buscar-factura` con `INPUT TEXT` `TB_NRO_COMPROBANTE_FACTURA`
    (controles `170772620`-`170772625` en DESARROLLO — recalcular los reales si difieren en
    producción), mismo patrón que `modal-finalizar`.
  - Eventos: `170421176-FORM_ONLOAD.js` (wire de click `#btn-asociar-factura` →
    `abrirBrowserAsociarFactura()`), `170421176-FORM_SCRIPTS.js` (`abrirBrowserAsociarFactura`,
    `buscarComprobanteFactura`, `actualizarEstadoPanelFactura`, ajuste de `cargarInformacionTicket`
    para leer `PUEDE_PRESUPUESTAR`/`PERMITE_FACTURAR` de la fila del usuario actual en vez de inferir
    por presencia en el array).
- **`flcd-estado-accion-detalle-ticket-interno`**: solo `abm/detalleTicketInterno`.
  - Control: `modificar_control` sobre `CONTROL_FORM_1704235` — la fila de estado pasa a dos `<span>`
    (`justify-content-between`): `Estado: <span class="badge" id="estado-ticket">` y
    `Accion: <span id="accion-ticket">`.
  - Evento: `170421176-FORM_SCRIPTS.js`, junto a `aplicarBadgeEstado("#estado-ticket", ...)`, agregar
    `$("#accion-ticket").text(datos.RESULTADO || "");`.

### Plantilla compartida `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`

De `flcd-corregir-estados-hardcodeados-mis-tickets-interno`: agregar 3 entradas a `ESTILOS_ESTADO`
(objeto ~L712-737) sin tocar ninguna entrada existente — `"NUEVO"` (badge-azul, `#7A9EEB`),
`"RESUELTO"` (badge-verde, `#3E9479`), `"ESPERANDO SU RESPUESTA"` (badge-morado, `#7B4DCC`). Esta
plantilla es compartida entre formularios del "Portal de Tickets" — confirmar que sincronizarla no
pisa un cambio posterior hecho directamente en producción sobre el mismo archivo.

### `abm/emisioncomprobantev2` (COD_PROCESO_SISTEMA `1126613961`)

Del fix `fix-comparacion-estado-vs-resultado` / change `flcd-fix-asociar-presupuesto-cambia-estado`
(Decisión 4 de la sección 2, ya confirmada resuelta durante este pasaje):

- Webservice `COD_METODO_WEBSERVICE=1704217` (expone `PROC_ASOC_PRESUPUESTO_RECLAMO`): SSQL con el
  parámetro `@P_COD_USUARIO` agregado (`modificar_webservice` + `agregar_parametro_webservice`, tipo
  `Integer`).
- Evento: función `asociarPresupuestoAReclamo` en `FORM_SCRIPTS` de este formulario, agregando
  `P_COD_USUARIO: User_Data.COD_USUARIO` como 4º parámetro.

### Confirmado SIN impacto de UI (solo BD, ya cubierto en las secciones 1-8)

`flcd-fix-cotizacion-interna-cambia-resultado`, `flcd-optimizar-orden-tickets-admin-portal`,
`fix-motivo-cierre-se-muestra-como-hito`, `fix-comparacion-estado-vs-resultado` (más allá del punto de
`emisioncomprobantev2` de arriba, que es un change distinto), `fix-asociar-factura-hora-y-mensaje-
duplicado`, `optimizar-proc-get-dash-tickets-resumen-ultimo-detalle-first`.

### Información que falta para sincronizar con precisión

- Los `COD_PROCESO_SISTEMA` de `abm/dashboardTicketsInterno` y `abm/misTickets` no aparecen en los
  `tasks.md` leídos — confirmarlos contra el checkout real antes de sincronizar.
- Los IDs de control de `modal-buscar-factura` (`170772620`-`170772625`) y del contenedor
  `badges-estado-dinamicos` (`170772593`) son los asignados en DESARROLLO — en producción el
  compilador puede asignar otros; no asumirlos, confirmar contra el `form.json` real de cada lado.
  No se encontró contradicción entre `FORM_ONLOAD.js` y `FORM_onLoad.js` como dos archivos reales —
  es inconsistencia de mayúscula/minúscula entre tasks.md de distintos changes al referirse al mismo
  archivo; confirmar el nombre exacto en el checkout antes de tocarlo.
