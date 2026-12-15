## Context

Ver `proposal.md` (Why). Estado actual relevante (tomado de `dependencias/webservices/*.md`; se re-extrae el DDL vivo antes de modificar):

- `PROC_ADD_SEMI_PAGOS_CTAPAS_DEBE` ya tiene las prohibiciones (centro de costo si `ASIGNA_CENTRO_COSTO = 0`, y cada tipo de tercero si su `ASIGNA_CUENTA_*` es 0/nulo). No exige nada ni controla terceros múltiples. Devuelve `RESULTADO SMALLINT` / `MENSAJE_ERROR VARCHAR(100)`.
- `PROC_UPD_SEMI_PAGOS_PASI_JK3` valida tipo de comprobante, cuenta, caja abierta (si `ES_FONDOS = 1`), fecha y período cerrado, y recién después hace `GEN_ID(GEN_MOVIMIENTOS_FONDOS, 1)`. El renglón HABER se inserta sin tercero y no genera `IMPUTACIONES_DET_FONDOS`. Termina con `EXECUTE PROCEDURE PROC_ACT_TERCERO_MOV`.
- El panel del debe (`CONTROL_FORM_1117410313`) ya resuelve la UI equivalente: `selSucursal` (dataset `PROC_GET_SUCURSALES`), `selCentroCosto` (dataset `PROC_GET_CENTROS_COSTO_X_FON(@COD_CUENTA_FONDO, @COD_SUCURSAL)`), `CLIENTE_ENT`/`COD_PROVEEDOR_ENT`/`COD_EMPLEADO_ENT` (tipo 34, búsqueda) con sus `*_HIDDEN`, y `SELCUENTASFONDOS_ONSELECTITEM` que muestra/oculta terceros vía `PROC_GET_CTA_FONDOS_XUSUCTA_JK3`.
- `PROC_GET_CTA_FONDOS_XUSUCTA_JK3` devuelve la cuenta si es de fondos con caja abierta del usuario o si es no-fondos (`ES_FONDOS = 0`). Cubre las cuentas del haber: una cuenta de fondos sin caja abierta ya es rechazada por `PROC_UPD_SEMI_PAGOS_PASI_JK3`.

## Goals / Non-Goals

**Goals:**
- Una sola definición de las reglas, aplicada igual en los dos SPs.
- Un rechazo en el haber no deja rastros (ni numeración consumida ni filas parciales).
- UI del haber calcada del panel del debe para no introducir patrones nuevos.

**Non-Goals:**
- Validación en el cliente: la fuente de verdad es el SP; el JS solo muestra el mensaje.
- Extraer las reglas a un SP privado compartido (ver Decisiones).
- Uso de `CUENTAS.ASIGNA_TERCEROS`, obligatoriedad de sucursal, excepciones por `ES_FONDOS`.

## Decisiones

**D1 — Reglas duplicadas en los dos SPs, no en un `PRV_` compartido.**
Las firebird-conventions sugieren delegar en privados, pero la tarea limita el alcance a estos dos SPs ("no modificar otros SPs" / sin objetos nuevos) y son cinco `IF` cortos. Alternativa descartada: `PRV_VAL_TERCERO_CC_CTA_FONDO` con excepciones `EX_*` — agrega un objeto nuevo y cambia el estilo de error de SPs que hoy devuelven `MENSAJE_ERROR`. Si en el futuro un tercer formulario necesita las mismas reglas, se extrae entonces.

**D2 — Orden de evaluación fijo: CC exige → CC prohíbe → múltiples terceros → tipo no habilitado → tercero exige.**
Da mensajes deterministas y el más específico primero: con dos terceros cargados se informa "Solo puede asignar un tercero" antes que el tipo; "requiere tercero" va al final porque solo tiene sentido si no se cargó ninguno. Flags nulos con `COALESCE(..., 0)`. Si la cuenta de fondos no tiene cuenta contable (`COD_CUENTA_CONTABLE` nulo; 12 de 883 en DESARROLLO), no hay configuración de centro de costo: las reglas 1 y 2 no aplican (ni exige ni prohíbe), igual que el `EXISTS` con `INNER JOIN` actual. Los `ASIGNA_CENTRO_COSTO` nulos con cuenta contable se toman como 0 (hoy no hay ninguno).

**D3 — En `PROC_UPD_SEMI_PAGOS_PASI_JK3` las reglas van después de la validación de período cerrado y antes de `GEN_ID`.**
Todas las validaciones previas son sobre encabezado; las del haber cierran la lista. Así un rechazo no consume `GEN_MOVIMIENTOS_FONDOS` ni inserta `COMPROBANTES`.

**D4 — Nombres de parámetros sin prefijo `P_`.**
La convención pide `P_`, pero ninguno de los parámetros existentes de estos SPs lo usa; mezclar estilos en una misma firma es peor. Se usan los nombres de la tarea: `COD_SUCURSAL_HABER`, `COD_CENTRO_COSTO_HABER`, `COD_CLIENTE_HABER`, `COD_PROVEEDOR_HABER`, `COD_EMPLEADO_HABER` (todos `INTEGER`, ≤ 31 caracteres). Se agregan **al final** de la firma para que el orden posicional de los 9 existentes no cambie. El SQL del webservice se actualiza con `modificar_webservice` y los parámetros con `agregar_parametro_webservice`; se verifica contra `PARAMS_METODOS_WEBSERV` que los nombres registrados coincidan.

**D5 — Contrato de retorno sin cambios.**
No se toca `RETURNS` (cambiar tipo de un campo de salida sería riesgo ALTO). Los mensajes nuevos entran en `VARCHAR(100)`.

**D6 — Imputación del haber.**
`INSERT INTO IMPUTACIONES_DET_FONDOS (COD_MOVIMIENTO_FONDO, COD_CUENTA, COD_CENTRO_COSTO, ITEM, DEBE, PORCENTAJE, MONTO, COD_SUCURSAL)` con `ITEM` del renglón haber, `DEBE = 0`, `PORCENTAJE = 100`, `MONTO = IMPORTE_TOTAL` y `COD_SUCURSAL = COALESCE(CENTROS_COSTOS.COD_SUCURSAL, :COD_SUCURSAL_HABER)`, mismo criterio que el debe. El tercero se agrega al `INSERT` del renglón HABER existente; `PROC_ACT_TERCERO_MOV` se sigue llamando igual al final.

**D7 — UI del haber: nuevos controles en `CONTROL_FORM_111749714`, eventos calcados del debe, lógica en `FORM_SCRIPTS`.**
IDs: `selSucursalHaber`, `selCentroCostoHaber`, `CLIENTE_HABER_ENT`, `COD_PROVEEDOR_HABER_ENT`, `COD_EMPLEADO_HABER_ENT`, `COD_CLIENTE_HABER_HIDDEN`, `COD_PROVEEDOR_HABER_HIDDEN`, `COD_EMPLEADO_HABER_HIDDEN`. Mismos `COD_TIPO_CONTROL`, `DATASET`, `CAMPO_CLAVE_DATASET`/`CAMPO_DESC_DATASET`/`CAMPO_FILTRO` que sus pares del debe; `RESPONSIVE` `col-md-4` (selects y búsquedas) y ocultos como sus pares. `selCentroCostoHaber` se filtra con `COD_CUENTA_FONDO = selCuenta` + `COD_SUCURSAL`. Para que cada grupo ocupe su propia fila (mockup), los controles van dentro de dos DIV `col-md-12` nuevos: `DIV_HABER_CENTRO_COSTO` (sucursal y centro de costo) y `DIV_HABER_TERCEROS` (terceros y ocultos). Para ocultar un tercero se usa `.closest(".form-group")` y no `.parent()`, porque el `.parent()` de un INPUT SEARCH es el `input-group` y dejaría visible la etiqueta.
Por jk3-javascript-conventions, la lógica va en funciones de `FORM_SCRIPTS` (`limpiarHaberTerceroCentroCosto()`, `mostrarTercerosHaber(codCuenta)`) y los eventos solo las llaman; DOM con jQuery, `let`, `BSAlert` en código nuevo (el `alert` preexistente no se toca), parámetros vacíos como `undefined`.

## Risks / Trade-offs

- [Muchas cuentas de caja/banco tienen `ASIGNA_CENTRO_COSTO = 1` (842/883 en DESARROLLO): pagos que hoy pasan empiezan a pedir centro de costo en el haber] → comportamiento pedido explícitamente por la tarea; se deja advertido en el resumen para comunicarlo a usuarios/soporte.
- [El SP y el webservice cambian de firma a la vez: si se publica uno sin el otro, `BTN_PAGAR` falla] → se aplican en la misma tanda; el evento se actualiza después de que el webservice tenga los parámetros.
- [El DDL de `dependencias/*.md` puede estar desactualizado] → la primera tarea re-extrae el DDL vivo con `extract_ddl` y el script se construye sobre él.
- [Reglas duplicadas en dos SPs pueden divergir] → mismos mensajes y orden documentados en la spec; cubiertos por el mismo set de casos Playwright en debe y haber.

- [Bug previo, fuera de alcance: sin talonario, `PROC_UPD_SEMI_PAGOS_PASI_JK3` asigna `'0-0001-AAAAMMDD'` a `NRO_COMPROBANTE` en vez de a `NRO_COMPROBANTE_FONDO`, lo que viola `CK_MOVIMIENTOS_FONDOS`: todo pago sin talonario falla, con o sin este change] → el desarrollador pidió corregirlo dentro de este change con un fix de 1 renglón en el `INSERT INTO MOVIMIENTOS_FONDOS` (task 2.4): sin talonario, `NRO_COMPROBANTE` va nulo y el número y la `SERIE` van a `NRO_COMPROBANTE_FONDO`. El caso de pago de Playwright usa talonario.
- [`IMPUTACIONES_DET_FONDOS.COD_SUCURSAL` es NOT NULL y existe 1 centro de costo sin sucursal] → el SP del haber rechaza con mensaje claro si no hay sucursal del centro de costo ni seleccionada (agregado durante apply con confirmación del desarrollador).

## Migration Plan

1. Scripts de ambos SPs en `db-scripts/pagos_pasivos_financieros/pendientes/`; ejecución solo tras confirmación explícita, luego mover a `aplicados/` con prefijo de fecha.
2. Actualizar SQL y parámetros del webservice `PROC_UPD_SEMI_PAGOS_PASI_JK3`.
3. Controles + eventos + compilar.
Rollback: volver a aplicar el DDL original de los dos SPs (se guarda al extraerlo en `rollback/` dentro del change, con la misma confirmación explícita) y quitar los 5 parámetros del webservice (`eliminar_parametro_webservice`); los controles nuevos del haber quedan inertes si el evento vuelve a su versión anterior.
