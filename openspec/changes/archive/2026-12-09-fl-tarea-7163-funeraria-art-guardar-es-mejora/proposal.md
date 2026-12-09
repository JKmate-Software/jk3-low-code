**Tarea JKmate:** #7163 -- Corregir guardado de "Es mejora" en el detalle de artículo de funeraria_art

# Proposal

## Why

En el formulario de artículos del servicio de sepelio (`abm/funeraria_art`), cuando el usuario marca
o desmarca "Es mejora" (`chkMej`) en la modal de detalle del artículo (`modalDet`) y guarda, el cambio
se pierde: al reabrir el detalle aparece el valor anterior. Los datos de "mejora" que se cargan en el
alta no se pueden corregir después.

## What Changes

- El guardado de la modal de detalle (evento `CONTROL_FORM_10038712_CLICK`) envía `ES_MEJORA` (1/0
  según `chkMej`) al webservice `Actualizar_Art_Ser_Sep`. El callback de error de esa llamada pasa
  de `alert` a `BSAlert`.
- `Actualizar_Art_Ser_Sep` suma el parámetro `@ES_MEJORA` a su SQL y a sus parámetros registrados.
- `PROC_SET_ART_SERV_SEP` suma el parámetro de entrada opcional `ES_MEJORA SMALLINT = NULL`, al final
  de la firma, y actualiza `SERVICIO_SEPELIO_ARTICULOS.ES_MEJORA` solo cuando llega con valor
  (`COALESCE(:ES_MEJORA, S.ES_MEJORA)`): las llamadas que no lo envían siguen funcionando y no lo
  modifican.

## Capabilities

### New Capabilities
- `funeraria_art/detalle-articulo-servicio-sepelio`: edición de un artículo ya cargado en el servicio
  de sepelio desde la modal de detalle, y qué datos persiste el guardado.

### Modified Capabilities

(ninguna)

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/100384964-funeraria_art/` (`abm/funeraria_art`, "Sistema
  Funeraria Artículos"). Solo cambia el código del evento existente
  `eventos/100384964-10038712-CONTROL_FORM_10038712_CLICK.js` (botón Guardar de `modalDet`). Sin
  cambios de controles.
- **Tools MCP:** edición directa del `.js` del evento existente, `modificar_webservice` (SSQL de
  `Actualizar_Art_Ser_Sep`), `agregar_parametro_webservice` (`ES_MEJORA`) y `compilar_y_previsualizar`.
- **Base de datos:** `CREATE OR ALTER` de `PROC_SET_ART_SERV_SEP` (parámetro de entrada nuevo,
  opcional). Script en `db-scripts/funeraria_art/pendientes/proc-set-art-serv-sep-es-mejora.sql`, con
  respaldo previo en `db-scripts/funeraria_art/rollback/`. Sin cambios de esquema de tablas
  (`SERVICIO_SEPELIO_ARTICULOS.ES_MEJORA` ya existe).
- **Dependencias:** ninguna nueva; `Actualizar_Art_Ser_Sep` ya está declarado en
  `dependencias/dependencias.json`.
- **Consumidores (`JKMT_DONDE_SE_USA`):** la consulta no devolvió consumidores ni para
  `PROC_SET_ART_SERV_SEP` ni para `Actualizar_Art_Ser_Sep`. Es búsqueda de texto y no detectó el uso
  conocido desde este formulario, así que el resultado no se toma como prueba de que no haya otros.
  Consumidor conocido: `abm/funeraria_art` (riesgo ALTO por regla: se agrega un parámetro de entrada).
  Verificado además en DESARROLLO: ningún procedure ni trigger lo referencia (`RDB$DEPENDENCIES` y
  búsqueda en el código fuente; `PROC_LLAMADA_A_SERVICIO_SEP` usa `PROC_INGRESO_ARTS_SERVICIO_SEP`,
  no este), solo el webservice `Actualizar_Art_Ser_Sep` lo ejecuta, y el único evento que usa ese
  webservice es `CONTROL_FORM_10038712` de este formulario.
  El riesgo real es bajo, porque el parámetro tiene valor por defecto y va al final: una llamada que
  no lo envía conserva el comportamiento actual.
- **Fuera de alcance:** la variante `PRJ_ECUADOR` del mismo guardado (`Actualizar_Art_Ser_SepW` ->
  `PROC_SET_ART_SERV_SEP_WEB`), cuyo SP no existe en PLENITEST, y los demás campos de la modal que el
  guardado tampoco envía.
