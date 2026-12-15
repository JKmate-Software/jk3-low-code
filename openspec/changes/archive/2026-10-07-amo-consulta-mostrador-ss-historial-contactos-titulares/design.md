## Context

Ver `proposal.md` (Why). Estado actual verificado en el código y en la base `DESARROLLO`:

- `TAB_CONTACTOS` (TABPANEL `10079256`, dentro del TABCONTAINER `CONTROL_FORM_1000145`) tiene
  exactamente cinco hijos: `ddlCatMensaje` (orden 1), `txtMensaje` (2), `CONTROL_FORM_100801125`
  Cargar (3), `CONTROL_FORM_10079298` HTMLBOX (4) y `grillamensajes` (5).
- `$("#TAB_TAB_CONTACTOS").click(...)` (`FORM_SCRIPTS`) limpia `grillamensajes` y llama a
  `cargarMensajeCliente($('#txtcodclie').val())`, que usa `CallWebService` (síncrono) contra
  `PROC_GET_MENSAJES_CLIENTES_EXT` o, con `PRJ_ODONTOS`, contra `FIRST100_PROC_GET_MENSAJES_CLIENTES_EXT`
  (webservice `DATASET_SQL`: `SELECT FIRST 100 * FROM PROC_GET_MENSAJES_CLIENTES_EXT(@COD_CLIENTE_ENTRA)`).
  Formatea `MENSAJE` envolviéndolo en un `<div>` con ajuste de línea, llena la grilla con
  `llenarGrillaConPost` y en el callback llama a `pintarFilas()`, pagina de a 100 y fija el ancho de
  la columna `MENSAJE`.
- `pintarFilas()` está cableada a `grillamensajes` (colores por `CATEGORIA`).
- `HIST_CONFIG_CUOTA_PER_CLI` solo tiene `PK_HIST_CONFIG_CUOTA_PER_CLI`; no hay índice por
  `COD_CONFIGURACION`.
- `CAT_AFILIADO` con `PARENTESCO = 'Titular'`: categorías 11 (TITULAR), 55 (Titular) y
  1000 (BENEFICIARIO).
- No existe ningún webservice `PROC_GET_MENSAJES_SOLICITUD_EXT`.

## Goals / Non-Goals

**Goals:**
- Agregar la vista de historial con objetos nuevos (SP, webservices, controles, funciones JS), sin
  modificar ningún objeto de BD compartido.
- Que el cambio sobre el JS existente sea mínimo y retrocompatible.

**Non-Goals:**
- Corregir comportamientos heredados de `cargarMensajeCliente` / `PROC_GET_MENSAJES_CLIENTES_EXT`
  (por ejemplo, la fila "fantasma" con `RESULTADO = -1` que el SP devuelve cuando no hay mensajes).
- Migrar `cargarMensajeCliente` de `CallWebService` a `WebserviceJKMT.Ejecutar`.

## Decisions

### D1. Estructura: TABCONTAINER + dos TABPANEL dentro de `TAB_CONTACTOS`
En JK3, el "TABPANEL con dos TABs" de la tarea es un `TABCONTAINER` (tipo 12) con dos `TABPANEL`
(tipo 13). IDs propuestos:
- `TABS_CONTACTOS` (TABCONTAINER, `col-md-12`, hijo de `TAB_CONTACTOS`).
- `TAB_CONTACTOS_ACTUAL` (TABPANEL, título "Titular actual", orden 1).
- `TAB_CONTACTOS_HISTORIAL` (TABPANEL, título "Historial de titulares", orden 2).
- `grillaMensajesHistorial` (SELGRID, `col-md-12`, hijo de `TAB_CONTACTOS_HISTORIAL`, `BUSCADOR`=0,
  `MULTISELECCION`=0, `AUTOMATICO`=0), con columnas `FECHA_HORA`, `TITULAR`, `MENSAJE`, `USUARIO`,
  `CATEGORIA` (más `COD_CLIENTE` y `COD_MENSAJE` ocultas si la tool lo permite).

Los cinco controles existentes se **mueven** con `mover_control` (no se recrean) para conservar sus
IDs, eventos (`GRILLAMENSAJES_ONPINTARCELDA`, `GRILLAMENSAJES_SELECCIONFILA`,
`CONTROL_FORM_100801125_CLICK`), columnas y `DATASET`, respetando el orden actual.
*Alternativa descartada:* poner la grilla nueva debajo de la actual sin sub-solapas; mezcla la vista
de solo lectura con la de alta y no coincide con el mockup de la tarea.

### D2. SP nuevo `PROC_GET_MENSAJES_SOLICITUD_EXT` (público, contrato RESULTADO/MENSAJE_ERROR)
Siguiendo `firebird-conventions`: prefijo `PROC_GET_` (consulta simple), 31 caracteres (justo en el
límite), parámetro `P_COD_CONFIGURACION INTEGER`, encabezado `Nombre`/`Descripción`/`Última
modificación`. Como lo invoca directamente un webservice, incluye `RESULTADO SMALLINT` y
`MENSAJE_ERROR VARCHAR(500)` en cada fila.

Salida: `COD_MENSAJE`, `MENSAJE` (BLOB SUB_TYPE TEXT), `FECHA_HORA`, `COD_CATEGORIA_MENSAJE`,
`CATEGORIA`, `COD_USUARIO`, `USUARIO`, `COD_CLIENTE`, `TITULAR` (`CLIENTES.NOMBRE`), `RESULTADO`,
`MENSAJE_ERROR`. Se usan los mismos nombres que `PROC_GET_MENSAJES_CLIENTES_EXT` para las columnas
en común, así el formateo y `pintarFilas` se reutilizan tal cual. **No** se replican `SALIDA` ni
`ORIGEN`: son restos del acceso externo a ODONTOS que está comentado en el SP original.

Lógica (set-based, un solo `FOR SELECT`):
- Titulares anteriores (revisión 2026-10-06): `SELECT DISTINCT COD_CLIENTE` de
  `HIST_CONFIG_CUOTA_PER_CLI` con `COD_CONFIGURACION = :P_COD_CONFIGURACION`, unida a `CAT_AFILIADO`
  (`COD_CATEGORIA_AFILIADO = COD_CATEGORIA`) con `PARENTESCO = 'Titular'`, excluyendo con `NOT EXISTS`
  a quien hoy es titular de esa solicitud en `CONFIG_CUOTA_PER_CLIENTES` (mismo join y criterio). No
  alcanza con quedarse solo con `HIST`: el historial también registra al titular vigente (p. ej. en la
  75849 el titular actual 209005 figura en `HIST` con `FECHA_SALIDA` nula), así que sin el `NOT EXISTS`
  seguiría apareciendo. Un ex titular que hoy es dependiente sigue incluido (no es titular hoy).
  La versión original tomaba la unión de `CONFIG_CUOTA_PER_CLIENTES` y `HIST` (titular actual +
  anteriores); se cambió a pedido del desarrollador porque el titular actual ya se ve en "Titular actual".
- Mensajes: `MENSAJES_CLIENTES` de esos clientes, unido a `CLIENTES`, `USUARIOS` y `CAT_MENSAJE`,
  `ORDER BY FECHA_HORA DESC`.
- `P_COD_CONFIGURACION` nulo: una sola fila con `RESULTADO = 0` y `MENSAJE_ERROR` descriptivo.
- Sin mensajes: no devuelve filas (a diferencia del SP original, sin fila "fantasma").
- Con mensajes: cada fila con `RESULTADO = 1`.

*Alternativa descartada:* agregar un parámetro `COD_CONFIGURACION` a `PROC_GET_MENSAJES_CLIENTES_EXT`
(riesgo ALTO sobre unos 10 formularios consumidores; fuera de alcance según la tarea).
*Alternativa descartada:* que el JS llame al SP original una vez por titular (prohibido por
`jk3-javascript-conventions`: no invocar el mismo webservice en loop).

### D3. Índice `IDX_HIST_CFG_CUO_PER_CLI_CONFIG`
`CREATE INDEX IDX_HIST_CFG_CUO_PER_CLI_CONFIG ON HIST_CONFIG_CUOTA_PER_CLI (COD_CONFIGURACION);`
(31 caracteres). Es un índice no único y solo de lectura, sin efecto sobre la semántica de otros
consumidores; acelera cualquier consulta existente que filtre por `COD_CONFIGURACION`.

### D4. Webservices
- `PROC_GET_MENSAJES_SOLICITUD_EXT`: con `crear_webservice_desde_procedure` (nombre igual al SP, según
  `jk3-javascript-conventions`; la tool es idempotente y lo linkea en la misma llamada). Verificar en
  `PARAMS_METODOS_WEBSERV` el nombre real con que queda registrado el parámetro (`P_COD_CONFIGURACION`).
- `FIRST100_PROC_GET_MENSAJES_SOLICITUD_EXT`: replica el patrón existente de
  `FIRST100_PROC_GET_MENSAJES_CLIENTES_EXT` (`DATASET_SQL`,
  `SELECT FIRST 100 * FROM PROC_GET_MENSAJES_SOLICITUD_EXT(@P_COD_CONFIGURACION)`, categoría 1000),
  El MCP no tiene una tool para crear un webservice con SSQL libre, así que se arma en tres pasos:
  1) `crear_webservice_desde_procedure("PROC_GET_MENSAJES_SOLICITUD_EXT")`; 2) `modificar_webservice`
  sobre ese `COD_METODO_WEBSERVICE` para renombrarlo a `FIRST100_PROC_GET_MENSAJES_SOLICITUD_EXT`,
  con tipo `DATASET_SQL` y el SSQL con `FIRST 100` (los parámetros detectados se conservan);
  3) volver a llamar a `crear_webservice_desde_procedure("PROC_GET_MENSAJES_SOLICITUD_EXT")`, que ahora
  crea el webservice base porque el nombre quedó libre. Los dos quedan linkeados al formulario; se
  verifica con `listar_webservices_del_formulario`.
  Es una excepción ya establecida a "solo invocan SPs" (el SQL solo envuelve al SP) y se mantiene por
  consistencia con su par existente.
  *Alternativa descartada:* un parámetro `P_LIMITE` en el SP para evitar el segundo webservice; la
  tarea pide explícitamente el par de webservices, igual al patrón existente.

### D5. JS en `FORM_SCRIPTS`
- `function cargarMensajesHistorialTitulares(codConfiguracion)`: elige el webservice según
  `existePrecompilador("PRJ_ODONTOS")`, lo invoca con `WebserviceJKMT.Ejecutar` (forma estándar), y
  en el callback de éxito descarta las filas con `RESULTADO != 1`, aplica el mismo envoltorio `<div>`
  a `MENSAJE` que `cargarMensajeCliente`, llena `grillaMensajesHistorial` con `llenarGrillaConPost` y
  en el callback llama a `pintarFilas('grillaMensajesHistorial')`, pagina de a 100 y fija el ancho de
  `MENSAJE`. El callback de error usa `BSAlert`, no `alert`.
- `$("#TAB_TAB_CONTACTOS_HISTORIAL").click(...)`: limpia `grillaMensajesHistorial` y, si
  `$('#TXTCOD_CONFIG').val()` tiene valor, llama a la función anterior. Sigue el patrón de los demás
  handlers de solapa del mismo archivo (`TAB_TAB_CONTACTOS`, `TAB_TAB_RECLAMOS`).
- `pintarFilas(idGrilla)`: se parametriza con `idGrilla = idGrilla || 'grillamensajes'`. Las
  llamadas existentes sin argumento no cambian; no se duplica la tabla de colores.
- `$("#TAB_TAB_CONTACTOS").click(...)` no se toca: sigue cargando `grillamensajes`. Como
  "Titular actual" es la sub-solapa activa por defecto, el comportamiento visible queda igual.

## Risks / Trade-offs

- [La revisión del SP es un `CREATE OR ALTER` sobre un objeto ya aplicado en DESARROLLO y en Plenitud] →
  misma firma y mismas columnas de salida (riesgo MEDIO, solo lógica interna); `JKMT_DONDE_SE_USA`
  confirma que sus únicos consumidores son los dos webservices de este formulario. Hay que aplicarlo en
  cada base donde ya exista, o esa base seguiría mostrando también al titular actual.

- [Mover controles puede alterar el orden o el layout dentro de la sub-solapa] → `mover_control`
  respetando el `ORDEN` actual (1..5) y verificación en `form.json`/`form.html` después de compilar.
- [El handler de click de la sub-solapa depende del id generado `TAB_<ID>`] → verificar en
  `form.html`, después de compilar, que el `<a>` de la sub-solapa se renderiza como
  `TAB_TAB_CONTACTOS_HISTORIAL` antes de escribir el JS.
- [Si el usuario deja activa "Historial de titulares" y vuelve a entrar a Contactos, se recarga
  "Titular actual" aunque la vista activa sea la de historial] → aceptado: el historial se recarga
  con un click en su sub-solapa, igual que el resto de las solapas del formulario.
- [Se muestran todos los mensajes del titular anterior, incluso los que no tienen que ver con esta
  solicitud] → decisión explícita de la tarea (fuera de alcance filtrar por período/solicitud); la
  columna Titular permite distinguirlos.
- [La sub-solapa "Titular actual" muestra y graba los contactos del cliente seleccionado (`txtcodclie`), que puede ser
  un dependiente; esos mensajes no figuran en "Historial de titulares"] → comportamiento heredado de la solapa
  Contactos, a conservar según la tarea. El desarrollador confirmó (2026-10-06) mantener el título "Titular actual".
- [Crear el índice en una tabla grande bloquea brevemente la escritura] → aplicarlo fuera del horario
  pico; lo decide el desarrollador al confirmar el script.

## Migration Plan

1. Revisar y aplicar (con confirmación) los scripts de `db-scripts/ConsultaMostradorServiciosSociales/pendientes/`:
   primero el índice, después el SP.
2. Crear y linkear los webservices.
3. Cambios estructurales + JS, compilar y verificar.

Rollback: revertir el JS (`FORM_SCRIPTS`), mover los cinco controles de vuelta a `TAB_CONTACTOS`,
eliminar el TABCONTAINER (con sus hijos) y deslinkear los webservices. El SP y el índice nuevos pueden
quedar sin efecto, o eliminarse con `DROP` con un script en `pendientes/`.
