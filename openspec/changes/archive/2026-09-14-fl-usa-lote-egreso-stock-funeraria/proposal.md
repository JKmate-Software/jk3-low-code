**Tarea JKmate:** #5996 -- Agregar check USA_LOTE en ARTICULOS para omitir grilla de existencias/lotes en Funeraria Egreso de Stock

## Why

En el formulario "Sistema Funeraria Egreso de Stock" (`100384970-funeraria_egr_sto`), al seleccionar un
depósito en la grilla del comprobante, siempre se dispara el browser `BuscarLoteArticxDeposito` para que
el usuario elija el lote del artículo, sin importar si ese artículo maneja o no control de lote. Esto
agrega un paso extra e innecesario en la carga del comprobante para los artículos que no manejan lote.

## What Changes

- Se agrega la columna `USA_LOTE` (booleana) a la tabla `ARTICULOS`, análoga a la columna
  `GENERA_LOTE_AUTOMATICO` ya existente y ya usada con el mismo propósito en este formulario.
- El procedure `PROC_GET_ART_SERV_SEP_EG_ST` (expuesto por el webservice `Get_Art_Ser_Sep_EGS`) agrega
  `AR.USA_LOTE` como columna de salida adicional, siguiendo el mismo patrón que ya usa para
  `GENERA_LOTE_AUTOMATICO` (columna de salida `LOTE_AUT`).
- En `eventos/100384970-FORM_SCRIPTS.js`, la función `cambioDeposito` (disparada por el `onchange` del
  `<select id='ddlDep_...'>` generado dinámicamente en la grilla `GRIDDETALLE`) valida el nuevo flag
  `USA_LOTE` del artículo de la fila antes de invocar `BrowsersJKMT.Iniciar('BuscarLoteArticxDeposito', ...)`:
  - `USA_LOTE = false` (o no seteado): no abre el browser de existencias/lotes, continúa el flujo normal.
  - `USA_LOTE = true`: mantiene el comportamiento actual (abre el browser y exige selección de lote).
- No se modifica la lógica de control de stock negativo del comprobante (`PROC_CONTROL_STOCK`), que sigue
  funcionando igual e independiente de `USA_LOTE`.
- Se migran los artículos existentes: un script de `UPDATE` marca `USA_LOTE = 1` para todo artículo
  cuyo subgrupo controla stock (`SUBGRUPOS.ACTUALIZA_STOCK = 1`), preservando para esos artículos el
  comportamiento actual (abrir el browser de lotes). Ver Impact.

## Capabilities

### New Capabilities
- `funeraria_egr_sto/omitir-seleccion-lote-articulo-sin-lote`: comportamiento de la grilla de detalle del
  comprobante de Egreso de Stock (Funeraria) que decide, según el flag `USA_LOTE` del artículo, si
  corresponde o no abrir el browser de selección de existencias/lotes al elegir depósito.

### Modified Capabilities
(ninguna -- no hay spec existente para este formulario en `openspec/specs/`)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/100384970-funeraria_egr_sto/` --
  `eventos/100384970-FORM_SCRIPTS.js` (función `cambioDeposito`, y el armado de filas `resultados[idx]`
  que puebla `dataGrilla` a partir de la respuesta de `Get_Art_Ser_Sep_EGS`).
- **Tools MCP para el cambio estructural**: ninguna -- el cambio es edición directa del `.js` de un
  evento ya existente (`FORM_SCRIPTS`), permitido sin pasar por `crear_evento_*`. No se agregan/quitan
  controles ni columnas de grilla.
- **Cambios de BD**:
  - `ALTER TABLE ARTICULOS ADD USA_LOTE ...` -- script a redactar en
    `db-scripts/funeraria_egr_sto/pendientes/<nombre>.sql`, ejecución sujeta a confirmación explícita del
    desarrollador (protocolo de seguridad de datos del repo).
  - `ALTER PROCEDURE PROC_GET_ART_SERV_SEP_EG_ST` para agregar la columna de salida `USA_LOTE` --
    mismo protocolo, mismo archivo de `pendientes/` o uno separado según se defina en `tasks.md`.
  - `UPDATE ARTICULOS SET USA_LOTE = 1 WHERE COD_SUBGRUPO IN (SELECT COD_SUBGRUPO FROM SUBGRUPOS WHERE ACTUALIZA_STOCK = 1)`
    -- mismo protocolo. Ese filtro es exactamente el mismo que ya usa `PROC_GET_ART_SERV_SEP_EG_ST`
    (`WHERE ... AND SG.ACTUALIZA_STOCK = 1`) para decidir qué artículos entran en `GRIDDETALLE`, por lo
    que cubre el 100% de los artículos que hoy pueden aparecer en la grilla de este formulario y
    preserva su comportamiento actual (abrir el browser de lotes) para los clientes que ya lo usan.
  - **Riesgo de la modificación del SP** (agregar campo de resultado): **BAJO**. Se relevó con
    `JKMT_DONDE_SE_USA('PROC_GET_ART_SERV_SEP_EG_ST', ...)`: el único consumidor detectado es el propio
    webservice `Get_Art_Ser_Sep_EGS` desde `FORM_SCRIPTS` de este mismo formulario
    (`abm/funeraria_egr_sto`) -- no hay otros formularios/webservices/browsers/reportes que lean este
    procedure.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna nueva por este change. Se detectó
  al investigar que el browser `BuscarLoteArticxDeposito`, ya usado hoy en
  `eventos/100384970-FORM_SCRIPTS.js` vía `BrowsersJKMT.Iniciar(...)`, **no está declarado** en
  `dependencias/dependencias.json` (`"browsers": []`). Es una dependencia faltante preexistente, no
  introducida por este change -- se deja anotada para que el desarrollador confirme si corresponde
  linkearla (no se linkea automáticamente).
