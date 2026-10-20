## Context

`abm/funeraria_calendario_cierre` tiene el control `11258237` ("PENDIENTE DE COBRO", HTMLBOX
`id="pendienteCobro"`, pintado por `pintarRecaudacionServSep()` en `FORM_SCRIPTS.js`), que hoy no
tiene ningún evento propio (la tarea JKmate #6370 lo confundía con `1125848`, el botón "Consultar"
contiguo — que sí ya tenía un evento `CLICK` existente con `cargarGridServicios()`, sin relación con
este change). El formulario no tenía ningún `browser` ni control `MODAL` (cod_tipo_control 33) —  ver
`dependencias/dependencias.json`. `PROC_GET_RECAUDACION_SERV_SEP` (ver
`funeraria_calendario_cierre/recaudacion-servicios-sepelio`) ya resuelve el cálculo del pendiente
histórico contra `SERVICIO_SEPELIO_ENTIDADES` / `COMPROBANTES` / `CUOTAS`, pero solo devuelve el
agregado — no expone fila por fila. Ver proposal.md - Why.

## Goals / Non-Goals

**Goals:**
- Reutilizar exactamente la misma condición de "pendiente" que ya usa
  `PROC_GET_RECAUDACION_SERV_SEP`, para que la suma del detalle siempre cuadre con el total del
  recuadro.
- Una fila por servicio de sepelio (no por comprobante/cuota individual), agregando el monto
  pendiente de todas sus fuentes.

**Non-Goals:**
- No se toca `PROC_GET_RECAUDACION_SERV_SEP` ni el cálculo/valor del recuadro.
- No hay acciones de cobro, edición ni navegación hacia el servicio desde la modal.
- No se pagina ni se filtra la grilla de detalle (alcance acotado a listar, ver proposal.md).

## Decisions

### Nuevo procedure: `PROC_GET_DET_PEND_COB_SERV_SEP`
Nombre con prefijo `PROC_GET_` (consulta simple, invocado directo por el webservice) y sufijo
`_SERV_SEP` coherente con `PROC_GET_RECAUDACION_SERV_SEP` — 30 caracteres, dentro del límite de 31
de Firebird 3. Devuelve `RESULTADO`/`MENSAJE_ERROR` (contrato estándar de SP público invocado
directo por la app) más un dataset de detalle:

```
PROC_GET_DET_PEND_COB_SERV_SEP(P_FECHA_REFERENCIA DATE)
RETURNS (
  RESULTADO SMALLINT,
  MENSAJE_ERROR VARCHAR(500),
  COD_SERVICIO_SEPELIO INTEGER,
  CODIGO VARCHAR(10),
  FECHA_INICIO DATE,
  FALLECIDO VARCHAR(210),
  MONTO NUMERIC(18,3)
)
```

- **Por qué un procedure nuevo y no modificar el existente**: `PROC_GET_RECAUDACION_SERV_SEP`
  devuelve un único registro agregado (3 indicadores); forzarlo a devolver además N filas de
  detalle rompería su contrato actual y su único consumidor (los 3 `HTMLBOX`). Un procedure
  separado mantiene ambos consumidores desacoplados.
- **Granularidad: una fila por `COD_SERVICIO_SEPELIO`, no por comprobante/cuota**: el criterio de
  aceptación pide "CODIGO" (del servicio) y "MONTO" por fila — agregando (`SUM`) el pendiente de
  todos los comprobantes/cuotas de ese servicio en una sola fila, igual que el agregado total ya
  sumariza por servicio implícitamente. Alternativa descartada: una fila por comprobante/cuota —
  más fiel al detalle contable pero no pedido por el ticket y rompería "una fila = un servicio".
- **`FALLECIDO`**: igual que `Get_Serv_Sep_Fecha`/`CONSULTA_SERV_SEPELIOS_FECHA2`, se resuelve
  `FIRST 1` desde `SERVICIOS_SEPELIOS_EXTINTOS` → `EXTINTOS.APELLIDO_NOMBRE` (un servicio puede
  tener más de un extinto asociado; se toma el primero, mismo criterio que el browser existente
  de servicios).
- **`FECHA_INICIO`**: mapea a la columna real `SERVICIO_SEPELIO.FECHA` (confirmado por
  `extract_ddl`/`query_database`) — no existe una columna literal `FECHA_INICIO` en
  `SERVICIO_SEPELIO`; es el nombre de visualización pedido por el ticket.

### Webservice y UI: modal nativa + nuevo `DATASET_PROCEDURE`
Se crea un webservice `DATASET_PROCEDURE` sobre el nuevo SP (mismo patrón que
`PROC_GET_RECAUDACION_SERV_SEP`) y un control `MODAL` (cod_tipo_control 33) con un `DATAGRID`
hijo. El botón "Consultar" (`1125848`) no se modifica.
- **Por qué un control `MODAL` nativo y no un browser**: un `browser` de JK3 es para
  búsqueda/selección de un registro con retorno al formulario; acá es solo presentación de
  detalle de solo lectura, sin selección — el control `MODAL` + `DATAGRID` es el patrón nativo
  para eso y no requiere linkear un browser nuevo.
- **Botones Agregar/Editar/Borrar del `DATAGRID`**: el tipo de control los agrega por defecto y no
  hay propiedad documentada para suprimirlos; se ocultan vía jQuery (`$("#fila-navegando-<idGrilla>").hide()`)
  dentro del mismo callback que llena la grilla, ya que la modal es de solo consulta (ver Non-Goals).

### Control origen del clic: HTMLBOX con un `<button>` propio, NO un control `BUTTON` nativo
El control `11258237` (HTMLBOX original `id="pendienteCobro"`) se recreó como un HTMLBOX nuevo
(`11258265`, `id="pendienteCobroBox"`) — el contenido se sigue generando 100% por JS
(`pintarRecaudacionServSep()` en `FORM_SCRIPTS.js`), pero ahora envuelto en un `<button>` HTML
plano (`id="pendienteCobroBtn"`, sin clases de Bootstrap, estilos reseteados a transparente) en
vez de un `<div>`. El click se bindea por **delegación jQuery** (`$(document).on("click",
"#pendienteCobroBtn", ...)`, re-bindeado en cada repintado) en vez del mecanismo nativo de eventos
de JK3 (`crear_evento_control`).
- **Por qué no usar el evento `CLICK` nativo de control (como se intentó primero)**: se verificó
  con Playwright (clic real + `$(...).trigger("click")` + inspección de bindings jQuery) que este
  motor JK3 **nunca dispara** el evento `CLICK` guardado sobre un control `HTMLBOX`, aunque el
  mismo mecanismo (`crear_evento_control`) sí funciona en un control `BUTTON` nativo. La primera
  iteración de este change reemplazó el HTMLBOX por un control `BUTTON` nativo para sortear esto;
  se descartó esa solución porque no hace falta un control nativo distinto solo para conseguir un
  elemento clickeable — un `<button>` HTML dentro del HTMLBOX ya existente, con el click bindeado
  a mano, logra lo mismo sin tocar el tipo de control ni su posición/ID histórico en `form.json`.
- **Por qué delegación sobre `document` y no un bind directo**: el `<button>` se recrea por
  completo en cada llamada a `pintarRecaudacionServSep()` (vía `.html()`); un bind directo
  (`$("#pendienteCobroBtn").on(...)`) se perdería en el próximo repintado. La delegación sigue
  funcionando porque escucha en un ancestro estable.

### Workarounds de motor descubiertos durante la implementación
Ambos confirmados con Playwright (stack trace completo en consola del navegador), reproducibles
de forma consistente — no son errores de este código, sino limitaciones del motor JK3/DataTables
de esta instancia:
- **El `DATAGRID` necesita al menos una columna oculta**: con las 4 columnas visibles
  (CODIGO/FECHA_INICIO/FALLECIDO/MONTO) solamente, el header de la grilla se renderizaba con los
  textos desalineados un lugar respecto a `data-campo` (ej. el título "Código" terminaba sobre la
  columna `FECHA_INICIO`) y el cuerpo de la tabla nunca llegaba a pintarse. Se agregó una 5ta
  columna oculta (`CLAVE_PRIMARIA=1`, `OCULTA=1`, `CAMPO=COD_SERVICIO_SEPELIO`) — mismo patrón que
  ya usan todos los `DATAGRID`/`SELGRID` existentes de este formulario (todos tienen al menos una
  columna oculta) — y el problema desapareció.
- **`GrillasJKMT.llenarGrillaConPost` (y también `FuncionesGrillas.llenarGrilla`) no soportan
  re-render sobre una grilla ya inicializada**: al reabrir la modal y volver a llenar la misma
  grilla, DataTables tira `TypeError: Cannot read properties of undefined (reading 'style')`
  dentro de `dataTables.min.js` (`columns().adjust()`/`.visible()` quedan con referencias a
  `<th>` viejos) y la tabla queda oculta. Destruir la instancia de DataTables a mano
  (`.DataTable().destroy()`) antes de re-llenar **no** evita el error. Workaround aplicado: la
  grilla se llena una única vez por carga de página (`detallePendCobroCargado` flag); reaperturas
  posteriores de la modal en la misma sesión muestran los mismos datos ya cargados sin volver a
  tocar la grilla — aceptable porque la fecha de referencia (`moment()`, "hoy") no cambia dentro
  de una misma carga de página.
- **El control `MODAL` pierde la clase CSS `modal` en la app compilada**: un script que el propio
  engine genera (`if (typeof _cod_proceso_sistema != "undefined") $('#ID').removeClass('modal')`)
  le saca la clase `modal` al contenedor cuando corre como app real (no en el preview del IDE).
  Esto deja desincronizado el dismiss nativo de Bootstrap (`data-dismiss="modal"` depende de
  `closest(".modal")`, que ya no encuentra nada) — el cierre se fuerza a mano con
  `$("#modalDetallePendCobro").modal("hide")` en vez de confiar en el dismiss automático del botón
  "×", para que el estado interno del plugin quede consistente de cara a una reapertura.

## Risks / Trade-offs

- [Riesgo] Si en el futuro cambia la lógica de "pendiente" en `PROC_GET_RECAUDACION_SERV_SEP` y no
  se replica en `PROC_GET_DET_PEND_COB_SERV_SEP` (o viceversa), el detalle deja de cuadrar con el
  total del recuadro → Mitigación: el scenario "La suma del detalle es coherente con el total del
  recuadro" (spec) deja esto como comportamiento esperado/testeable; cualquier cambio futuro a uno
  de los dos SPs debería revisar el otro.
- [Riesgo] Un servicio con muchísimos comprobantes/cuotas pendientes antiguos podría inflar la
  grilla con una sola fila de monto alto sin desglose → Mitigación: aceptado explícitamente en
  proposal.md (Fuera de alcance: "solo de consulta/listado", sin desglose adicional).
- [Riesgo] La grilla solo se llena una vez por carga de página (ver workaround de
  `GrillasJKMT.llenarGrillaConPost` arriba): si el usuario deja la pestaña abierta durante mucho
  tiempo y el pendiente de cobro cambia (nuevos cobros/comprobantes), reabrir la modal sigue
  mostrando el snapshot del momento en que se abrió por primera vez → Mitigación: aceptable para
  este caso de uso (snapshot de consulta, no un dashboard en vivo); si se vuelve un problema real,
  recargar la página refresca el snapshot.
