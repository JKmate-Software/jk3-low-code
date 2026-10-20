## Context

Flujo actual de una NC en Cuenta Corriente en `ordenescompra` (`eventos/1002011537-FORM_SCRIPTS.js`):

```
BTNGRABAR -> grabarFacturaProveedor()
  -> setSemiProvUpdJK3                     (cabecera semi)
  -> seguirEjecutando()                    (NOTACREDITO + Cuenta Corriente va directo)
       -> guardarSemiComprteProv -> PROC_GUARDAR_SEMI_COMPPROVEEDOR
            SEMI_* -> COMPROBANTES_PROVEEDORES (mismo COD_COMPROBANTE_PROVEEDOR)
            NC sin mov. fondos -> INSERT SALDOS_A_FAVOR_PROV (MONTO = SALDO = TOTAL)
       -> PROC_SET_COMPR_ASOC_PROV, actualizarOrdenesComprasFacturadas,
          insertarStockComprobanteProveedor, delSemiYDetComprteProv, asiento
```

`seguirEjecutando()` encadena webservices síncronos sin transacción común, y hoy sigue ejecutando los
pasos posteriores aunque `guardarSemiComprteProv` devuelva error (el `return false` está dentro del
callback).

La lógica canónica de imputación ya existe en `imputacion_comprobantes_compras`:
- `PROC_CARGAR_CREDITOS_CUOTAS_JK3(COD_PROVEEDOR_ENTRA, FECHA_DESDE_ENTRA, FECHA_HASTA_ENTRA,
  COD_EMPRESA_ENTRA, SOLO_DEUDA)` genera una `TRANSACCION` y copia a `SEMI_CREDITOS_CUOTAS_PROV` las
  cuotas pendientes (`CRED_COD_COMPROBANTE_PROVEE` = factura, `COD_CREDITO_CUOTA` por fila).
- `PROC_SET_SEMICRECUOPROV_JK3(PCOD_CREDITO_CUOTA, TRANSACCION, MONTO_PAGADO, COD_MOVIMIENTO_FONDO,
  COD_COMPROBANTE_PROVEEDOR)` imputa una cuota: actualiza la semi y `CUOTAS_PROVEEDORES`, parte el pago
  si queda resto y recalcula `SALDOS_A_FAVOR_PROV.SALDO = TOTAL - SUM(MONTO_PAGADO)` de las cuotas con
  esa NC. Valida contra el `TOTAL` de la NC (no contra el remanente) y no verifica que la cuota real
  siga pendiente.
- La desimputación (`PROC_DESIMPUTAR_CUOTA_PROV`) y la baja (`PROC_BAJA_COMPROBANTES_PROV`, frenada por
  `FK_CUOTAS_PROVEEDORES2` RESTRICT) ya reconocen ese formato.
- `PROC_DESIMPUTAR_CUOTA_PROV` ya es una factorización de la rama de desimputación de
  `PROC_SET_SEMICRECUOPROV_JK3`: uso interno, sin validaciones propias, y con `TRANSACCION` nula solo
  toca `CUOTAS_PROVEEDORES` (con valor, replica en la semi). La rama de imputación sigue inline.
- `PROC_SET_SEMICRECUOPROV_JK3` solo lo consume el webservice homónimo desde
  `imputacion_comprobantes_compras` (`BTN_GRABAR_CLICK`); ningún SP ni trigger lo llama.

## Goals / Non-Goals

**Goals:**
- Imputar una NC a varias facturas al grabarla, con monto por factura, parcial u omitible.
- Staging en base: un SP llena el lote de facturas imputables y otro selecciona/deselecciona cada
  factura con su importe; el lote se identifica por `SEMI_COMPROBANTES_PROVEEDORES.FILTRO_IMPUTACION`.
- Grabado todo o nada: validaciones antes de empezar a guardar (sin `WHEN ... DO`), y NC + saldo a
  favor + imputaciones en la misma transacción.
- Compartir con `PROC_SET_SEMICRECUOPROV_JK3` la lógica de imputación de una cuota, factorizándola a
  `PRV_IMPUTAR_CUOTA_PROV` (mismo criterio que `PROC_DESIMPUTAR_CUOTA_PROV`), para que lo imputado sea
  desimputable/anulable con los procesos existentes y no haya dos copias de la lógica.

**Non-Goals:**
- Multimoneda; NC de contado; cambios en asociación, `imputacion_comprobantes_compras`,
  `baja_comprobantes_proveedores` o `PROC_IMPUTAR_NC`.
- Corregir el comportamiento de `seguirEjecutando()` para las demás modalidades (solo se corta el
  flujo cuando el grabado de la NC falla, ver D7).
- Testing automatizado (Playwright / Claude in Chrome): hoy no funcionan en este repo; la verificación
  queda manual.

## Decisions

**D1. Selección antes de grabar, aplicación dentro del SP de guardado (no después).**
Alternativa descartada: abrir `imputacion_comprobantes_compras` después de grabar. Es la opción con
menos código, pero no es atómica (una llamada por cuota), hace confirmar cuota por cuota, no valida la
suma y obliga a tocar un segundo formulario. Aplicar dentro de `PROC_GUARDAR_SEMI_COMPPROVEEDOR` da
atomicidad; el SP solo lo consume este formulario (`JKMT_DONDE_SE_USA`).

**D2. `FILTRO_IMPUTACION` en `SEMI_COMPROBANTES_PROVEEDORES` identifica el lote de staging.**
Columna nueva `FILTRO_IMPUTACION INTEGER` nullable (verificado: ningún SP inserta en la tabla sin lista de
columnas ni usa `SELECT *`). Su valor es la `TRANSACCION` que genera `PROC_CARGAR_CREDITOS_CUOTAS_JK3`:
un solo identificador sirve para el staging propio y para las filas de `SEMI_CREDITOS_CUOTAS_PROV`
que necesita `PROC_SET_SEMICRECUOPROV_JK3`. Alternativa descartada: generador propio (dos
identificadores para el mismo lote).

**D3. Tabla staging `SEMI_IMPUTACIONES_NC_PROV`: una fila por factura candidata.**
Columnas: `COD_SEMI_IMPUTACION_NC_PROV INTEGER` (PK, `GEN_SEMI_IMPUTACIONES_NC_PROV`),
`FILTRO INTEGER NOT NULL` (índice), `COD_COMPROBANTE_FACTURA INTEGER NOT NULL`, `NRO_COMPROBANTE`
(mismo tipo que en `SEMI_CREDITOS_CUOTAS_PROV`), `FECHA DATE`, `FECHA_VENCIMIENTO DATE` (el menor de
sus cuotas pendientes), `SALDO DECIMAL(18,3) NOT NULL` (suma de `MONTO_CUOTA` pendientes),
`SELECCIONADO SMALLINT DEFAULT 0 NOT NULL`, `MONTO DECIMAL(18,3) DEFAULT 0 NOT NULL`. Unique
`(FILTRO, COD_COMPROBANTE_FACTURA)` (también sirve de índice por `FILTRO`). Sin FK a la semi: el
vínculo es `FILTRO` = `SEMI_COMPROBANTES_PROVEEDORES.FILTRO_IMPUTACION`. PK con
`GEN_ID(GEN_SEMI_IMPUTACIONES_NC_PROV, 1)`. Nombres verificados con
31 caracteres o menos.

**D4. SP de llenado `PROC_INS_SEMI_IMPUT_NC_PROV` (público).**
Firma: `(P_COD_COMPROBANTE_PROV INTEGER)` -> `RESULTADO SMALLINT, MENSAJE_ERROR VARCHAR(500),
FILTRO INTEGER, CANTIDAD INTEGER`. Validaciones primero, después escritura:
1. Valida que exista la NC semi y lee proveedor, empresa, fecha y `FILTRO_IMPUTACION` anterior.
2. Si había `FILTRO` anterior, borra ese lote de `SEMI_IMPUTACIONES_NC_PROV` (reapertura del modal).
3. `PROC_CARGAR_CREDITOS_CUOTAS_JK3(proveedor, '1900-01-01', <fecha NC>, empresa, 1)` -> `TRANSACCION`.
4. Inserta en `SEMI_IMPUTACIONES_NC_PROV`, agrupado por `CRED_COD_COMPROBANTE_PROVEE`, con
   `FILTRO = TRANSACCION`, `SELECCIONADO = 0`, `MONTO = 0`.
5. `UPDATE SEMI_COMPROBANTES_PROVEEDORES SET FILTRO_IMPUTACION = TRANSACCION` para la NC.
Si `CANTIDAD = 0`, el JS no muestra el modal. Supuesto: el rango de fechas abierto hacia atrás cubre
todas las facturas con deuda; se ajusta si resulta lento.

**D5. SP de selección `PROC_SET_SEMI_IMPUT_NC_PROV` (público).**
Firma: `(P_FILTRO INTEGER, P_COD_COMPROBANTE_FACTURA INTEGER, P_SELECCIONADO SMALLINT,
P_MONTO DECIMAL(18,3))` -> `RESULTADO SMALLINT, MENSAJE_ERROR VARCHAR(500), IMPUTADO DECIMAL(18,3),
REMANENTE DECIMAL(18,3)`.
- Seleccionar (`P_SELECCIONADO = 1`): valida que la factura pertenezca al lote, `0 < P_MONTO <= SALDO`
  y que la suma de montos seleccionados del lote (reemplazando el de esta factura) no supere el `TOTAL`
  de la NC (la semi con `FILTRO_IMPUTACION = P_FILTRO`). Todas las validaciones antes del `UPDATE`.
- Deseleccionar (`P_SELECCIONADO = 0`): `SELECCIONADO = 0, MONTO = 0`. Con
  `P_COD_COMPROBANTE_FACTURA` nulo deselecciona todo el lote (Omitir).
- Devuelve el total imputado y el remanente del lote para refrescar el modal.
Un llamado por acción del operador (no hay loop de webservice).

**D6. SP de lectura `PROC_LIST_SEMI_IMPUT_NC_PROV(P_FILTRO)` (público, solo lectura).**
Devuelve las filas del lote para la grilla (factura, nro, fecha, vencimiento, saldo, seleccionado,
monto), ordenadas por vencimiento.

**D7. Validación previa + aplicación en `PROC_GUARDAR_SEMI_COMPPROVEEDOR`, sin `WHEN ... DO`.**
Según firebird-conventions no se usa `WHEN ... DO`: las validaciones se hacen antes de empezar a
guardar.
- Al inicio del SP, antes de cualquier escritura, si la NC semi (sin movimiento de fondos) tiene
  `FILTRO_IMPUTACION` y hay filas `SELECCIONADO = 1`: `SELECT MENSAJE_ERROR FROM PRV_VAL_IMPUT_NC_PROV(P_COD_COMPROBANTE_PROV)`. Si
  devuelve mensaje, `RESULTADO = -1` (el `-1` que ya usa el SP), `MENSAJE_ERROR = <mensaje>`,
  `SUSPEND; EXIT`: no se grabó nada.
- `PRV_VAL_IMPUT_NC_PROV(P_COD_COMPROBANTE_PROV)` -> `MENSAJE_ERROR VARCHAR(500)` (nulo = ok). Revalida
  suma <= `TOTAL`, cada monto <= `SALDO`, y que cada cuota del lote (`SEMI_CREDITOS_CUOTAS_PROV` con
  esa `TRANSACCION`) de las facturas seleccionadas siga pendiente en `CUOTAS_PROVEEDORES`
  (`FECHA_PAGO IS NULL`) con el mismo `MONTO_CUOTA` (protege contra pagos concurrentes). El mensaje
  identifica la factura.
- Factorización `PRV_IMPUTAR_CUOTA_PROV(COD_CREDITO_PROVEEDOR, CUOTA, PAGO, TRANSACCION,
  PCOD_CREDITO_CUOTA, MONTO_PAGADO, SALDO, FECHA_PAGO, COD_MOVIMIENTO_FONDO, COD_COMPROBANTE_PROVEEDOR,
  COD_TALONARIO, NRO_COMPROBANTE, NRO_COMPROBANTE_FONDO, CODIGO)`: es el bloque "Actualizo la semi y la
  real" + "Si aún hay saldo, creo un pago más" de la rama de imputación de
  `PROC_SET_SEMICRECUOPROV_JK3`, movido tal cual. Mismo criterio que `PROC_DESIMPUTAR_CUOTA_PROV`: uso
  interno, sin validaciones propias, sin recalcular `SALDOS_A_FAVOR_PROV` (queda a cargo del llamador),
  y la semi se toca solo si `TRANSACCION IS NOT NULL`. Nombre con prefijo `PRV_` según
  firebird-conventions; los parámetros conservan los nombres de `PROC_SET_SEMICRECUOPROV_JK3` (como
  `PROC_DESIMPUTAR_CUOTA_PROV`).
- `PROC_SET_SEMICRECUOPROV_JK3` se modifica solo para delegar ese bloque en `PRV_IMPUTAR_CUOTA_PROV`
  (con su `TRANSACCION`). Misma firma, mismas validaciones y mismo recálculo de saldo a favor: refactor
  sin cambio de comportamiento para `imputacion_comprobantes_compras`. La base es la versión vigente
  del SP (6 parámetros, con `P_FECHA_APLICACION` y la validación `PRJ_TEPIC`); la fecha de pago que
  recibe `PRV_IMPUTAR_CUOTA_PROV` es `COALESCE(P_FECHA_APLICACION, FECHA_PAGO)`. La copia inicial de
  DESARROLLO estaba desactualizada (5 parámetros) y se corrigió durante la verificación.
- Después del `INSERT` en `SALDOS_A_FAVOR_PROV` (la NC y su saldo ya existen):
  `EXECUTE PROCEDURE PRV_APLICAR_IMPUT_NC_PROV(P_COD_COMPROBANTE_PROV)`. Privado, sin validación propia
  (confía en la previa, diseño por contrato) y sin excepción propia. Toma de la NC ya grabada `FECHA`,
  `NRO_COMPROBANTE` y `CODIGO` (los mismos datos que usa `PROC_SET_SEMICRECUOPROV_JK3` para un
  comprobante). Por cada factura `SELECCIONADO = 1` recorre sus cuotas del lote en orden `CUOTA, PAGO` y
  reparte el monto de la más vieja a la más nueva con `PRV_IMPUTAR_CUOTA_PROV(..., TRANSACCION = NULL,
  ...)`: solo `CUOTAS_PROVEEDORES`, el lote de `SEMI_CREDITOS_CUOTAS_PROV` es el snapshot que se recorre
  y no se modifica. Después recalcula `SALDOS_A_FAVOR_PROV.SALDO` de la NC una sola vez con la misma
  fórmula que `PROC_SET_SEMICRECUOPROV_JK3` (`TOTAL - SUM(MONTO_PAGADO)` de las cuotas con esa NC) y
  borra el lote de `SEMI_IMPUTACIONES_NC_PROV`. Un error del motor en este tramo sube sin capturar y la
  transacción del webservice se revierte completa.
- Sin `FILTRO_IMPUTACION` no hace nada; sin filas seleccionadas solo borra el lote del staging y deja
  el saldo a favor en `TOTAL` (compatibilidad total). Las salidas anticipadas existentes
  (`SUSPEND; EXIT` del movimiento de fondos) no cambian.
- En JS, `seguirEjecutando()` MUST cortar (`return`) cuando `guardarSemiComprteProv` no devuelve
  `RESULTADO == 1`, en vez de seguir con asociación, stock, borrado de semi y asiento. El corte se
  limita a NOTACREDITO para no alterar el comportamiento de las otras modalidades.

**D8. UI: modal nuevo con el mismo patrón que `MODALMOVFONDOS`.**
Controles nuevos vía `crear_control` (contenedor modal, labels de total NC / imputado / remanente,
grilla `GRILLA_IMPUT_NC` en multiselección, donde la selección es la columna SEL nativa (eventos
`SeleccionFila` / `SeleccionMultiple`; la columna `SELECCIONADO` queda oculta), con factura, fecha y
vencimiento en `DD/MM/YYYY` (`onPintarCelda`), saldo y monto editable (`LONGITUD` > 0: con 0 el input
se genera con `maxlength="0"` y no deja tipear), botones `BTNACEPTARIMPUTNC` / `BTNOMITIRIMPUTNC`). Al
abrir: `PROC_INS_SEMI_IMPUT_NC_PROV` y luego `PROC_LIST_SEMI_IMPUT_NC_PROV(FILTRO)`. Al marcar una
factura el JS propone como importe `min(saldo, remanente)` (el check del encabezado marca en orden hasta
agotar el remanente); cada cambio de SEL o de monto llama a `PROC_SET_SEMI_IMPUT_NC_PROV` y repinta
totales con `IMPUTADO`/`REMANENTE`, actualizando solo la fila afectada para no perder la página de la
grilla (si falla, `BSAlert` y se revierte la fila). Aceptar cierra y llama a
`seguirEjecutando()` (la selección ya está en base). Omitir llama a `PROC_SET_SEMI_IMPUT_NC_PROV` con
factura nula y `P_SELECCIONADO = 0` y, en el callback de éxito, cierra y sigue. Funciones en
`FORM_SCRIPTS`, los eventos solo las invocan; jQuery para el DOM y `BSAlert` para mensajes.

## Risks / Trade-offs

- [Modificar el SP de guardado central del circuito de compras] -> Mitigación: solo lo usa este
  formulario, y sin selección se comporta igual; probar las 3 modalidades de comprobantes de proveedor.
- [Columna nueva en `SEMI_COMPROBANTES_PROVEEDORES`, que usan muchos SPs] -> Mitigación: nullable, y
  ningún SP inserta en la tabla sin lista de columnas ni usa `SELECT *` (verificado en
  `RDB$PROCEDURES`).
- [Snapshot de cuotas desactualizado entre modal y grabado] -> Mitigación: revalidación contra
  `CUOTAS_PROVEEDORES` en `PRV_VAL_IMPUT_NC_PROV` antes de grabar; el operador reintenta.
- [Refactor de `PROC_SET_SEMICRECUOPROV_JK3`, que usa `imputacion_comprobantes_compras`] -> El bloque se
  mueve sin cambios a `PRV_IMPUTAR_CUOTA_PROV` y el SP conserva firma, validaciones y recálculo de saldo;
  verificar una imputación y una desimputación manual desde ese formulario.
- [Error no previsto dentro de `PRV_APLICAR_IMPUT_NC_PROV` después de insertar la NC] -> Sin `WHEN`, el
  error del motor sube y revierte la transacción del webservice completa; el JS muestra el error. Los
  casos de negocio (monto > saldo, cuota ya pagada) los corta antes `PRV_VAL_IMPUT_NC_PROV`.
- [Lotes huérfanos en `SEMI_IMPUTACIONES_NC_PROV` / `SEMI_CREDITOS_CUOTAS_PROV` si se abandona el
  modal] -> Al reabrir el modal para la misma NC se reemplaza el lote; los que quedan por abandono se
  comportan igual que en `imputacion_comprobantes_compras` hoy; se acepta.
