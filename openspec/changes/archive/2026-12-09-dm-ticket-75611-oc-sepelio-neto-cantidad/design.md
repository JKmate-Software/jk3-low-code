## Context

`PROC_GENE_ORDENES_SERV_SEP_JK3` (versión vigente en DESARROLLO: la del change
`dm-ticket-75611-oc-sepelio-autorizacion`, aplicada el 2026-12-03) genera una orden por proveedor
pendiente del servicio de sepelio y devuelve una fila por orden (`SUSPEND` dentro del `FOR` de proveedores).
El webservice `Insertar_Orden_Serv_Sep` es `DATASET_SQL` con `select * from PROC_GENE_ORDENES_SERV_SEP_JK3(...)`,
y el evento `CONTROL_FORM_100381505_CLICK` lee `NRO_COMPROBANTE` de cada fila.

Tipos de las columnas: `SERVICIO_SEPELIO_ARTICULOS.CANTIDAD NUMERIC(18,3)`, `PRECIO_COSTO NUMERIC(18,2)`;
`DET_COMPROBANTES_PROVEEDORES.IMPORTE`/`NETO NUMERIC(18,2)`, `COMPROBANTES_PROVEEDORES.NETO NUMERIC(18,2)`.

## Goals / Non-Goals

**Goals:**
- Neto de renglón y de cabecera iguales a los de una OC cargada a mano (ver spec).
- Que un dato inválido no genere órdenes a medias ni con valores basura, y que el usuario vea por qué.

**Non-Goals:**
- Corregir las OC ya generadas.
- Calcular IVA/alícuotas (`DET_COMPROBANTES_PROV_ALICUOTAS`): el SP no lo hacía y sigue sin hacerlo.
- Cambiar la numeración (`MAX(NRO_COMPROBANTE)` del talonario) ni que `COMPROBANTES_PROVEEDORES.COD_CIRCUITO`
  reciba el código de modelo (ya listados como fuera de alcance en el change anterior).
- Separar el SP en público + `PRV_*`: se mantiene un solo SP para no tocar el webservice.

## Decisions

- **Neto por renglón en una variable `NETO_RENGLON NUMERIC(18,2) = CAST(PRECIO * CANTIDAD AS NUMERIC(18,2))`**,
  usada en el `INSERT` del renglón y acumulada en `TOTAL`. Así la cabecera es exactamente la suma de los
  renglones ya redondeados (el `CAST` a numérico exacto redondea en Firebird). Alternativa descartada:
  `UPDATE` de la cabecera con `SUM(NETO)` del detalle: una lectura más sin beneficio.
- **`CANTIDAD` como `NUMERIC(18,3)`** (tipo de la columna) en vez de `DOUBLE PRECISION`, para no arrastrar
  error de punto flotante al producto.
- **Campos de salida existentes sin cambios** (`PRECIO`, `TOTAL` siguen `NUMERIC(13,3)`): cambiar tipos sería
  riesgo ALTO para el consumidor sin beneficio. `RESULTADO SMALLINT` y `MENSAJE_ERROR VARCHAR(500)` se agregan
  al final.
- **Todas las validaciones antes del primer `INSERT`/`GEN_ID`**. Con el contrato, el SP termina normalmente
  y el webservice confirma la transacción: una validación a mitad del `FOR` dejaría órdenes de otros
  proveedores grabadas. Por eso la de precio/cantidad es un `SELECT FIRST 1` sobre todos los renglones
  pendientes con proveedor, no un `IF` dentro del loop. En error: se limpian las salidas, `RESULTADO = 0`,
  `MENSAJE_ERROR`, `SUSPEND` y `EXIT`.
- **Criterio de "renglón pendiente"**: el mismo del `FOR` actual (`COD_COMPROBANTE_PROVEEDOR IS NULL` y
  `COD_PROVEEDOR` existente en `PROVEEDORES`). Renglones sin proveedor siguen ignorándose sin error, como hoy.
- **Cantidad nula también se valida** (supuesto agregado a la lista del desarrollador: produce el mismo
  neto nulo que un precio nulo). Cantidad 0 o negativa no se valida: hoy la grilla no la impide y no se
  pidió.
- **Mensajes** en lenguaje de usuario; el de precio/cantidad nombra el artículo (`COD_ARTICULO` y
  descripción).
- **Sin `WHEN ANY`** (convención de la casa): un error imprevisto sigue propagándose como excepción y el
  webservice devuelve el texto real.
- **Evento**: en el callback de éxito, si `resultados.length > 0 && resultados[0].RESULTADO == 0` →
  `BSAlert(resultados[0].MENSAJE_ERROR)`; si no, el comportamiento actual. `cargarGrid()` se llama en ambos
  casos.

## Risks / Trade-offs

- [El formulario está tomado por APELAEZ] → El evento no se puede modificar desde esta instancia hasta
  coordinarlo; el SP sí se puede aplicar en DESARROLLO antes.
- [SP desplegado sin el evento nuevo] → Ante un error de validación el evento viejo mostraría
  "Se generó el nro de comprobante: undefined". Se despliegan juntos en Plenitud.
- [Órdenes ya generadas siguen con el neto mal] → Fuera de alcance por decisión del desarrollador; en
  plenitud-test son 3.

## Migration Plan

1. Respaldo del SP vigente en `db-scripts/reasignar_articulos/rollback/proc-gene-ordenes-serv-sep-neto-cantidad-rollback.sql`.
2. Aplicar `pendientes/proc-gene-ordenes-serv-sep-neto-cantidad.sql` en DESARROLLO (`jkmate-apply`).
3. Modificar el evento con el formulario tomado y compilar.
4. Desplegar SP y formulario juntos en Plenitud.
5. Rollback: aplicar el script de `rollback/` y volver a la versión anterior del evento.
