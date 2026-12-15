**Ticket JKmate:** #75611 -- Ajustar OC del circuito de compras de servicios

## Why

`PROC_GENE_ORDENES_SERV_SEP_JK3`, que usa **Guardar Cambios** (`CONTROL_FORM_100381505`) de
`reasignar_articulos` vía `Insertar_Orden_Serv_Sep`, arma mal el neto de las órdenes de compra cuando un
artículo tiene cantidad mayor a 1:

- graba `DET_COMPROBANTES_PROVEEDORES.NETO = PRECIO` (precio unitario) en vez de `PRECIO × CANTIDAD`;
- acumula `TOTAL = TOTAL + PRECIO` y con eso pisa `COMPROBANTES_PROVEEDORES.NETO`.

En las OC cargadas a mano el neto del renglón es importe × cantidad y el de la cabecera es la suma de los
renglones. En plenitud-test hay 3 OC de sepelio afectadas (94635, 96776, 97542; por ejemplo, 5 × 248.000
quedó con neto 248.000).

Además, el SP no valida sus datos de entrada: con un talonario inexistente arma el prefijo `0-0000-`, con un
modelo de circuito sin proceso inicial inserta historial con proceso nulo, con un precio nulo deja el neto de
la cabecera en NULL, y si no hay renglones pendientes no devuelve nada ni explica por qué.

Se detectó revisando el SP después de cerrar el change `dm-ticket-75611-oc-sepelio-autorizacion` (mismo
ticket); el error de cálculo es anterior a ese change.

## What Changes

- `PROC_GENE_ORDENES_SERV_SEP_JK3`:
  - neto del renglón = `PRECIO_COSTO × CANTIDAD`, redondeado a 2 decimales (escala de `NETO`); el neto de la
    cabecera = suma de los netos de sus renglones. `IMPORTE` sigue siendo el precio unitario.
  - `CANTIDAD` se declara `NUMERIC(18,3)` (igual que la columna) en vez de `DOUBLE PRECISION`.
  - Contrato `RESULTADO SMALLINT` / `MENSAJE_ERROR VARCHAR(500)` agregado al final de los campos de salida
    (los existentes no cambian ni de nombre ni de tipo). Antes de grabar nada valida: renglones pendientes
    de orden con proveedor, talonario existente, proceso inicial del modelo de circuito, y precio y cantidad
    informados en los renglones a generar. Si algo falla devuelve una sola fila con `RESULTADO = 0` y el
    mensaje, sin grabar. Sin `WHEN ANY`.
- Evento `CONTROL_FORM_100381505_CLICK`: si la respuesta trae `RESULTADO = 0`, muestra `MENSAJE_ERROR`
  en lugar de la lista de comprobantes.
- Fuera de alcance: corregir las OC ya generadas con el neto mal (decisión del desarrollador).

## Capabilities

### New Capabilities

_(ninguna)_

### Modified Capabilities

- `reasignar_articulos/asignacion-proveedor-articulos`: se agrega que la orden generada calcule el neto por
  renglón y cabecera con la cantidad, y que el guardado informe el motivo cuando no puede generar órdenes.

## Impact

- **Formulario**: `abm/reasignar_articulos` (`JK3-ADA/Forms/100385023-reasignar_articulos/`), evento
  `CONTROL_FORM_100381505_CLICK`. **Hoy está tomado por APELAEZ** (desde 2026-10-01): para modificar el
  evento hay que coordinar con él (que lo envíe y tomarlo con `jkmate-form-checkout`, o que haga él el
  cambio).
- **Tools MCP**: ninguna de estructura. El evento ya existe: se edita su `.js` en `eventos/` (o
  `crear_evento_control` con el código completo) y se corre `compilar_y_previsualizar`.
- **BD**: `CREATE OR ALTER PROCEDURE PROC_GENE_ORDENES_SERV_SEP_JK3` en
  `db-scripts/reasignar_articulos/pendientes/proc-gene-ordenes-serv-sep-neto-cantidad.sql` (rollback previo
  en `rollback/`). Sin cambios de esquema.
- **Consumidores** (`JKMT_DONDE_SE_USA`):
  - `Insertar_Orden_Serv_Sep` → `abm/reasignar_articulos`, `CONTROL_FORM_100381505_CLICK` (riesgo **BAJO**):
    se agregan dos campos de salida al final y el webservice es `DATASET_SQL` con `select *`, así que no
    requiere cambios. Los datos y número de filas en el caso exitoso no cambian, salvo el neto corregido.
    El evento actual ignora `RESULTADO`: si el SP se despliega sin el evento nuevo y falla una validación,
    mostraría "Se generó el nro de comprobante: undefined". SP y evento se despliegan juntos.
- **Dependencias**: ninguna nueva en `dependencias.json`.
