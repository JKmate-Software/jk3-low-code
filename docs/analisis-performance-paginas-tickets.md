# Análisis de performance: páginas de Tickets

Relevamiento de la carga on-load de los 4 formularios que comparten la Plantilla JK3 "Portal de
Tickets" (`COD_PLANTILLA_JK3 = 170424`), hecho como parte del change
`ba-tickets-loading-component-performance` (Tarea JKmate #6243). Este documento es solo análisis —
ninguna de las optimizaciones listadas abajo se implementa en este change (ver `proposal.md` -
Impact).

## Relevamiento: webservices disparados on-load por formulario

| Formulario | Evento | Llamadas on-load | Detalle |
|---|---|---|---|
| `dashboardTicketsInterno` | `170421174-FORM_ONLOAD` | 6 (en paralelo) | `PROC_GET_DASH_TICKETS_INICIO` (stat cards), `PROC_GET_PEND_X_RESP` (pendientes por responsable), `PROC_GET_CANT_X_PRIORIDAD` (gráfico), `PROC_GET_ACTIVIDAD_RECIENTE` (actividad reciente), `PROC_GET_ALERTAS_OPERATIVAS` (alertas), `HD_GET_TODOS_ARTICULOS` (carrusel de novedades) |
| `dashboardTicketsCliente` | `170421167-FORM_onLoad` | 3 (en paralelo) | `getDashTicketsResumen` (stat cards), `getDashPresupuestoCliente` (**código muerto**, ver Hallazgo abajo), `HD_GET_ARTICULOS_XCAT` (carrusel de novedades) |
| `misTicketsInterno` | `170421179-FORM_ONLOAD` | 3 (en paralelo) | `cargarTickets()` → `PROC_GET_TICKETS_ADMIN_PORTAL` con `P_CANTIDAD:1000` (grilla, pagina del lado del cliente), `PROC_GET_DASH_TICKETS_ADMIN` (stat cards), `PROC_GET_ACTIVIDAD_RECIENTE` (banner) |
| `misTickets` (cliente) | `170421172-FORM_ONLOAD` | 2 (en paralelo) | `PROC_GET_ACTIVIDAD_RECIENTE` (banner), `cargarTickets()` → `PROC_GET_TICKETS_CLIENTE_PORTAL` con `P_CANTIDAD:100` (grilla) |

Ninguno de los 4 formularios serializa sus llamadas on-load (todas se disparan en paralelo al
entrar a la página), por lo que el tiempo de carga percibido está limitado por la llamada más lenta
de cada formulario, no por la suma de todas. El overlay entregado en este change (acotado por
componente) hace visible esa asincronía en vez de ocultarla: cada panel aparece apenas resuelve su
propia llamada.

### Hallazgo: `getDashPresupuestoCliente` es código muerto

`dashboardTicketsCliente` dispara `getDashPresupuestoCliente` → `cargarPresupuestoCliente()`, que
escribe en `#badge-pendientes-presupuesto`/`#badge-aprobados`. Esos dos elementos ya no existen en
`form.html`: el panel que los contenía fue reemplazado por el bloque de accesos directos ("Qué
querés hacer") en el change `ba-dashboard-tickets-cliente-accesos-rapidos` (2026-09-17), sin que se
limpiara la llamada que quedó huérfana. Hoy es una llamada de red que no tiene ningún efecto visible
— no es el mayor costo de performance de la página, pero es la optimización más barata y segura de
las tres (eliminar código, no tocar ningún SP ni UI existente).

### Patrón de sobre-fetching: paginado client-side

`misTicketsInterno` trae hasta 1000 filas en una sola llamada (`PROC_GET_TICKETS_ADMIN_PORTAL`,
`P_CANTIDAD: 1000`) y pagina del lado del cliente
(`BTN_PAGINADOR_ANTERIOR_CLICK`/`BTN_PAGINADOR_SIGUIENTE_CLICK`). `misTickets` (cliente) hace lo
mismo a menor escala (`PROC_GET_TICKETS_CLIENTE_PORTAL`, `P_CANTIDAD: 100`). En ambos casos el
guard de respuesta obsoleta (`idLlamadaGlobal`/`miLlamada`) ya existe y se preserva con el overlay
de este change, pero el patrón en sí — traer de más para paginar en memoria — es significativo en
`misTicketsInterno` (1000 filas) cuando un cliente puede tener muchos más tickets que eso en el
tiempo, cortando la paginación en un límite arbitrario sin indicarlo al usuario.

## Opciones de optimización

### Opción 1: Paginado server-side real en `PROC_GET_TICKETS_ADMIN_PORTAL` / `PROC_GET_TICKETS_CLIENTE_PORTAL`
Reemplazar el `P_CANTIDAD: 1000`/`100` + paginado en memoria por parámetros de paginado real
(`P_PAGINA`/`P_TAMANIO_PAGINA` o equivalente) resueltos en el SP, devolviendo solo la página visible
y un total de registros aparte para el paginador. Reduce el payload de red y el trabajo de
renderizado de la grilla en la carga inicial, especialmente en `misTicketsInterno` (que hoy no tiene
tope real de filas devueltas más allá de 1000). Es el cambio de mayor impacto de los tres, pero
también el de mayor alcance: toca la firma de ambos SPs y la lógica de paginado/filtro de
`cargarTickets()` en los dos formularios (filtros que hoy se aplican client-side sobre el array
completo pasarían a resolverse server-side).

### Opción 2: Lazy-load de componentes secundarios después del primer render
En `dashboardTicketsInterno`/`dashboardTicketsCliente`, diferir el disparo de los webservices de
componentes no críticos para la primera impresión (actividad reciente, carrusel de novedades, y en
el caso de `dashboardTicketsInterno` también alertas operativas) a un `setTimeout`/`requestIdleCallback`
corto después de que resuelvan los componentes principales (stat cards), en vez de dispararlos todos
en paralelo desde el mismo `onLoad`. No reduce la cantidad de llamadas, pero baja la contención de
red/servidor en el primer instante de carga y prioriza visualmente lo que el usuario mira primero
(stat cards) sobre contenido secundario (novedades). Cambio acotado al JS de cada formulario, sin
tocar ningún SP.

### Opción 3: Precargar como `REQUISITS` las macros/webservices sin parámetros
Varias llamadas on-load de `dashboardTicketsInterno` no dependen de ningún parámetro de usuario ni
de filtro (ej. `getConfigGeneralXMacro`, `getInfoEmpresa`, mencionadas en
`dependencias/dependencias.json` pero usadas en otros eventos del mismo formulario, fuera de los 6
componentes del overlay de este change). Declararlas como `REQUISITS` del formulario permite que el
sistema las resuelva en el request server-side inicial en vez de como una llamada `WebserviceJKMT.Ejecutar`
adicional desde el cliente, ahorrando un round-trip completo por cada una. Impacto menor que las
Opciones 1 y 2 (son llamadas livianas), pero es el cambio más simple de los tres — no toca lógica,
solo declaración.

### Limpieza (no es una opción de performance, pero queda free junto a cualquiera de las anteriores)
Eliminar la llamada a `getDashPresupuestoCliente`/`cargarPresupuestoCliente()` en
`dashboardTicketsCliente` (ver Hallazgo arriba) — cero riesgo, cero costo de implementación más allá
de confirmar que ningún otro lugar del formulario depende de ese código.

## Recomendación priorizada

1. **Limpieza de `getDashPresupuestoCliente`** primero — es gratis, cero riesgo, y reduce de 3 a 2
   las llamadas on-load de `dashboardTicketsCliente` sin tocar nada más.
2. **Opción 1 (paginado server-side real)** como el cambio de mayor impacto real sobre la lentitud
   reportada por el usuario, priorizando `misTicketsInterno` (1000 filas) sobre `misTickets` (100
   filas) si hay que escalonarlo en dos tareas separadas.
3. **Opción 2 (lazy-load de componentes secundarios)** como mejora incremental de percepción de
   velocidad en los dos dashboards, independiente de la Opción 1 y con mucho menor riesgo/alcance.
4. **Opción 3 (`REQUISITS`)** como ítem de bajo esfuerzo para hacer en conjunto con cualquiera de
   las anteriores, no amerita una tarea separada por sí sola.

Cada una de estas opciones requiere su propio change de OpenSpec si se decide implementarla — este
documento es un insumo para esa decisión, no una propuesta de implementación.
