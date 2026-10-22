**Tarea JKmate:** #6390 -- Pesificar articulos de servicios de sepelio segun cotizacion UF (cliente chileno)

## Why

Un cliente que opera en Chile tarifa sus artículos de servicios de sepelio en UF (unidad de cuenta
chilena cuya equivalencia en pesos varía día a día), pero hoy el sistema guarda y opera el monto del
artículo tal cual se carga, sin ningún concepto de moneda ni cotización. Esto impide tarifar en UF de
forma correcta: el monto cargado no refleja ninguna conversión, y no hay forma de que la facturación
recalcule ese monto a la cotización vigente al momento de facturar (que en general difiere de la
cotización al momento de la carga).

## What Changes

- Alta de UF como nueva moneda en `MONEDAS`/`DET_MONEDAS` (vigencia por fecha).
- `CALL_CENTER_LLAMADAS_ARTICULOS` y `SERVICIO_SEPELIO_ARTICULOS` agregan dos columnas nuevas:
  `COD_MONEDA` y `COTIZACION`, pobladas SIEMPRE al cargar un artículo (incluidos los que tarifan en
  pesos, donde `COD_MONEDA=1` y `COTIZACION=1`) — mecanismo genérico, sin ninguna condición de
  "cliente chileno" ni de moneda particular.
- `PROC_SET_ART_LLAMADA` y el/los procedure(s) de alta directa de artículo en servicio de sepelio
  confirmado pasan a leer `LISTAS_PRECIOS_ARTICULOS.COD_MONEDA` (ya existente) de la lista de precios
  del artículo, cotizar con `PROC_COTIZAR_MONEDA` (ya existente, sin cambios) y guardar
  `COD_MONEDA`+`COTIZACION` junto con el monto ya pesificado.
- `PROC_TRASL_VALOR_ART_LLAMADA` y `PROC_TRASL_VALOR_ART_SEP` exigen que origen y destino tengan el
  mismo `COD_MONEDA` (si difieren, error) y recotizan el monto combinado a la cotización más reciente
  en vez de preservar ninguna de las dos cotizaciones originales.
- **BREAKING (comportamiento interno, no de API pública)**: `PROC_TRASL_VALOR_ART_SEP` incorpora una
  validación de no-facturado (`NRO_COMPROBANTE IS NULL`) que hoy no existe — un traslado que hoy se
  permitiría sobre un artículo ya facturado pasa a rechazarse con error.
- Facturación (`1000110353-facturacion_serv_sepelio`) recalcula el monto a facturar releyendo
  `COD_MONEDA` del artículo y recotizando a la fecha de facturación, en vez de usar la `COTIZACION`
  guardada al momento de la carga.

## Capabilities

### New Capabilities
- `funeraria_art/pesificacion-moneda-articulo-servicio-sepelio`: alta y traslado de artículos de
  servicio de sepelio confirmado, pesificando siempre según la moneda de la lista de precios del
  artículo y conservando la cotización usada.
- `llamada_art/pesificacion-moneda-articulo-llamada`: mismo comportamiento para artículos cargados
  durante la llamada de call center, antes de confirmarse el servicio.
- `facturacion_serv_sepelio/recotizacion-moneda-al-facturar`: al facturar un servicio de sepelio, el
  monto se recalcula con la cotización vigente a la fecha de facturación, no con la guardada al cargar
  el artículo.

### Modified Capabilities
(ninguna — no hay specs existentes archivadas para estos formularios)

## Impact

**Código/formularios afectados** (rutas completas, checkout por desarrollador — confirmar si ya están
tomados en esta instancia antes de editar):
- `JK3-ADA/Forms/100384964-funeraria_art/` — alta directa de artículo y `PROC_TRASL_VALOR_ART_SEP`.
- `JK3-ADA/Forms/100384996-llamada_art/` — alta de artículo de llamada (`PROC_SET_ART_LLAMADA`) y
  `PROC_TRASL_VALOR_ART_LLAMADA`.
- `JK3-ADA/Forms/1000110353-facturacion_serv_sepelio/` — recálculo del monto a facturar.
- Nota: la tarea original (#6390) citaba `CC_LLAMADAS_ARTICULOS` y
  `100385004-formulario_servicio_sepelios` como objetos del flujo — ambos son incorrectos
  (`CC_LLAMADAS_ARTICULOS` no tiene ninguna referencia real en la base; `100385004` es un formulario
  de reclamos/novedades sin relación con la carga de artículos). Corregido durante la exploración
  contra la base real de PLENITEST y confirmado con el desarrollador.

**Tools MCP para el cambio estructural**: ninguna — este change no agrega/modifica controles ni
eventos de formulario en sí mismos, solo procedures de base y lógica de negocio dentro de JS de
eventos ya existentes (editar directo el `.js` en `eventos/` donde corresponda, por tratarse de
eventos ya existentes).

**Cambios de BD** (vía script en `db-scripts/`, nunca DDL directo — requieren confirmación explícita
del desarrollador antes de aplicarse):
- Alta de UF en `MONEDAS` (y su vigencia inicial en `DET_MONEDAS`, si corresponde cargarla como parte
  de este change).
- `ALTER TABLE CALL_CENTER_LLAMADAS_ARTICULOS ADD COD_MONEDA INTEGER, COTIZACION NUMERIC(18,3)` (+ FK
  a `MONEDAS`).
- `ALTER TABLE SERVICIO_SEPELIO_ARTICULOS ADD COD_MONEDA INTEGER, COTIZACION NUMERIC(18,3)` (+ FK a
  `MONEDAS`).
- Modificación de los procedures: `PROC_SET_ART_LLAMADA`, el/los de alta directa en
  `SERVICIO_SEPELIO_ARTICULOS` (a identificar en design.md), `PROC_TRASL_VALOR_ART_LLAMADA`,
  `PROC_TRASL_VALOR_ART_SEP`, y el/los procedure(s) de facturación que computan el monto a facturar
  (a identificar en design.md).
- Script(s) correspondiente(s) a ubicar en `db-scripts/funeraria_art/pendientes/`,
  `db-scripts/llamada_art/pendientes/` y `db-scripts/facturacion_serv_sepelio/pendientes/` según el
  objeto que toquen (ver tasks.md para el detalle fino).

**Dependencias nuevas a declarar en `dependencias/dependencias.json`**: ninguna identificada — todos
los procedures reusados (`PROC_COTIZAR_MONEDA`, `DATOS_MONEDA`) ya están disponibles como
infraestructura de BD, no como webservices nuevos a linkear a un formulario.

**Impacto de modificar procedures existentes** (relevado con `JKMT_DONDE_SE_USA`, riesgo clasificado
según el tipo de cambio — en todos los casos se modifica solo lógica interna, sin tocar parámetros de
entrada ni campos de salida, por lo que el riesgo es MEDIO):
- `PROC_INGRESO_ARTS_SERVICIO_SEP`: 2 consumidores — webservice `Insertar_Art_Ind`, usado en
  `abm/funeraria_art` y `abm/llamada_art`. Riesgo MEDIO.
- `PROC_TRASL_VALOR_ART_SEP`: 2 consumidores — `abm/funeraria_art` y `abm/llamada_art` (`FORM_SCRIPTS`).
  Riesgo MEDIO.
- `PROC_SET_ART_LLAMADA`: la búsqueda de texto no encontró consumidores (posible falso negativo de
  `JKMT_DONDE_SE_USA`, que solo ve la última versión de cada evento) — se sabe por el análisis de la
  tarea original que es invocado desde `abm/llamada_art`; confirmar el punto exacto durante la
  implementación. Riesgo MEDIO asumido por tipo de cambio.
- `PROC_TRASL_VALOR_ART_LLAMADA`: la búsqueda de texto tampoco encontró consumidores exactos, pero sí
  encontró un identificador parecido (`PROC_TRASLADAR_VALOR_ART_LLAMADA`, con "ADAR" de más) referenciado
  en `abm/consulta_llamadas_cc` y `abm/llamada_art` — ese nombre **no corresponde a ningún procedure
  real** (`search_objects` no lo encuentra). Puede ser una referencia rota preexistente en el código de
  esos webservices, o un alias/wrapper no identificado. Revisar durante la implementación antes de dar
  por buena la lista de consumidores de este procedure. Riesgo MEDIO asumido por tipo de cambio.

**Blast radius de las tablas modificadas** (relevado con `get_dependencies` durante la exploración,
riesgo BAJO por tratarse solo de columnas agregadas, no de columnas quitadas/renombradas):
- `SERVICIO_SEPELIO_ARTICULOS`: ~90 procedures/vistas la leen (comisiones por vendedor, reportes de
  ventas, órdenes de compra a proveedores, facturación libre, entre otros). Ninguno debería romperse
  por los campos nuevos, pero si algún reporte consolida montos de varios clientes en una sola
  columna, agregar `COD_MONEDA`/`COTIZACION` no resuelve por sí solo la posible mezcla de montos en
  distintas monedas en ese reporte — queda fuera de alcance de este change salvo que se identifique un
  caso concreto.
- `CALL_CENTER_LLAMADAS_ARTICULOS`: ~28 procedures la leen, incluido `PROC_LLAMADA_A_SERVICIO_SEP`
  (conversión de llamada a servicio confirmado) — a evaluar en design.md si debe trasladar también
  `COD_MONEDA`/`COTIZACION` del artículo de llamada al artículo de servicio ya confirmado.
