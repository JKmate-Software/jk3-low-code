# Design

## Context

Ver proposal.md (Why). Estado relevado en tepic-prod el 2026-11-16:

- tepic-prod ya tiene las versiones vigentes de los dos SP: el borrador con comisiones bancarias y 34
  salidas, y `PROC_EXPORTAR_DIOT` agrupando por `B.COD_PROVEEDOR`. Son las mismas que
  `db-scripts/exportar_diot/aplicados/20261113-01-*` y `20261113-02-*` en DESARROLLO.
- Los cuatro casos del cliente ya salen en el borrador y en la DIOT, todos en `P_COL_50`:
  - `PROC_EXPORTAR_DIOT` manda a "exento" toda la base de los renglones sin IVA;
  - `PRV_FORMATEAR_RENGLON_DIOT` tiene `P_COL_51` fija en 0 y arma `P_COL_52` con `P_NO_GRAVADO`, pero
    `PROC_EXPORTAR_DIOT` le pasa 0.
- Una factura con IVA 16% se graba así: base en `DET_COMPROBANTES_PROVEEDORES.NETO`, IVA en `IVA`, y una
  fila en `DET_COMPROBANTES_PROV_ALICUOTAS` con `ORDEN` correlativo por comprobante, `ORDEN_DETALLE`
  = `ORDEN` del renglón, `COD_ALICUOTA`, `COD_TIPO_ALICUOTA` (el del artículo en
  `ARTICULOS_TIPOS_ALICUOTAS`), `IMPORTE`, `DETALLE` = descripción de la alícuota, `ES_IVA` = 1 y
  `ES_PERCEPCION` = 0. Según confirmó el desarrollador, el IVA 0% se graba igual, con `IMPORTE` 0
  (caso a).
- Alícuota 102 "IVA 0%", `TIPO_ALICUOTA` 'IVA'. La tienen CAFE-0899 y CAFE-0909 como compra y venta,
  con `COD_TIPO_ALICUOTA` 55. CAFE-0910 no tiene alícuota.
- A corregir en tepic-prod (no anulados, `EXENTO` > 0 y sin alícuota):
  - octubre: 80 renglones de CAFE-0899 (27,933) y 7 de CAFE-0909 (44,460);
  - noviembre: 31 de CAFE-0899 (11,533) y 3 de CAFE-0909 (20,520).

  Todos tienen `NETO` = 0 y `IVA` = 0.
- `COMPROBANTES_PROVEEDORES` solo tiene triggers BEFORE INSERT. `DET_COMPROBANTES_PROVEEDORES` y
  `DET_COMPROBANTES_PROV_ALICUOTAS` no tienen triggers. Un `UPDATE` no dispara recálculos ni asientos.
- La base es Firebird 3.0.10.

## Goals / Non-Goals

**Goals:**
- Que la DIOT reparta los actos sin IVA en las columnas 50, 51 y 52 según el dato del renglón.
- Dejar los comprobantes de octubre y noviembre igual que una carga nueva con la alícuota 102.

**Non-Goals:**
- Leer el XML del CFDI (`TipoFactor`/`ObjetoImp`). El criterio es la alícuota del artículo, que el
  cliente define.
- Corregir comprobantes anteriores a octubre de 2026.
- Asignar la alícuota 102 a otros artículos. Es configuración de Tepic.
- Tocar el formulario de carga de comprobantes de proveedores. Ya graba el caso (a).
- Cambiar el criterio de período del borrador (fecha de pago).

## Decisions

**D1. Destino: DESARROLLO por el flujo normal, después tepic-prod a mano.**
Lo decidió el desarrollador el 2026-11-16. La copia local de tepic es del 13/10 y no tiene los casos.
- Los dos SP se aplican en DESARROLLO con `firebird-desarrollo`, el parámetro `change` y ok
  explícito.
- El desarrollador corre a mano en tepic-prod los mismos scripts desde `aplicados/`, más la
  corrección de datos, y el agente valida con `SELECT` por `firebird-clientes` (solo lectura).
- Los respaldos de tepic-prod van en `rollback/tepic-prod-*`.

**D2. Tasa 0% = fila de la alícuota 102 en el renglón, con el código como constante del SP.**
`IMPORTE_TASA_0` = `NETO` del renglón si existe la fila con `COD_ALICUOTA` = 102 y `ES_IVA` = 1. El
código va en la variable `V_ALICUOTA_TASA_0` con un comentario, igual que los códigos de comisiones
(change `ap-diot-iva-comisiones-bancarias`, D2).
Alternativas descartadas:
- "Fila `ES_IVA` = 1 con `IMPORTE` 0": cualquier error de carga en una alícuota de 16% saldría como
  tasa 0%.
- Leer el porcentaje de la alícuota: `ALICUOTAS` no tiene columna de porcentaje.
- Leer el XML: Firebird 3 no tiene `BASE64_DECODE`, y el cliente eligió el criterio por artículo.

Se toma `NETO` y no `IMPORTE_BASE`: un renglón tasa 0% puede tener también `NO_GRAVADO`, y ese importe
va a la columna 52.

**D3. Columnas nuevas al final del borrador.**
`IMPORTE_TASA_0` e `IMPORTE_NO_GRAVADO`, `NUMERIC(18,3)`, después de `COD_PROVEEDOR`, para no correr
posiciones (riesgo BAJO). `IMPORTE_BASE` no cambia.
- Bloque de contado: se toman directo del renglón.
- Bloque de crédito: se multiplican por `:COEFICIENTE`, como la base.
- Bloque de comisiones: valen 0. Antes de cada `SUSPEND` se asignan explícitamente en los tres
  bloques, porque las salidas conservan el valor del renglón anterior.

**D4. Reparto en `PROC_EXPORTAR_DIOT` solo sobre renglones sin IVA.**
El `GROUP BY` suma `IIF(B.IMPORTE_IVA <> 0, 0, B.IMPORTE_TASA_0)` (T) e
`IIF(B.IMPORTE_IVA <> 0, 0, B.IMPORTE_NO_GRAVADO)` (N). El exento pasa a ser
`SUM(IIF(B.IMPORTE_IVA <> 0, 0, B.IMPORTE_BASE))` - T - N. Así:
- un renglón con IVA conserva toda su base en la columna 12, como hoy;
- la suma de 50 + 51 + 52 de un proveedor es igual a la columna 50 anterior (±1 por truncado).

`P_NO_GRAVADO` recibe N, y `PRV_FORMATEAR_RENGLON_DIOT` arma la columna 52 sin cambios. `P_COL_51` se
pisa después de la llamada con `CAST(TRUNC(COALESCE(T, 0)) AS INTEGER)`, como ya se hace con las
columnas 22, 23 y 36. Así no se modifica el formateador.
Se descartó agregar un parámetro a `PRV_FORMATEAR_RENGLON_DIOT`, que también usan los changes
anteriores: hubiera sido un cambio de firma, de riesgo ALTO.

**D5. Corrección de datos idempotente y reversible, con un `DETALLE` propio.**
`EXECUTE BLOCK` en `db-scripts/exportar_diot/otras-bases/`. Por cada renglón que cumple el
requirement (artículo con `ARTICULOS_TIPOS_ALICUOTAS.COD_ALICUOTA_COMPRA` = 102, sin listar artículos):
1. Inserta la fila de la alícuota 102:
   - `ORDEN` = máximo del comprobante + 1;
   - `ORDEN_DETALLE` = `ORDEN` del renglón;
   - `COD_TIPO_ALICUOTA` = el del artículo;
   - `IMPORTE` 0, `ES_IVA` 1 y `ES_PERCEPCION` 0;
   - `DETALLE` = 'IVA 0% AJUSTE T6818'.
2. En el renglón, `NETO` = `EXENTO` y `EXENTO` = 0.
3. En la cabecera, `NETO` + importe y `EXENTO` - importe.

`COD_CUENTA_TRASLADO_IVA_1` queda nulo. El borrador ya llama a `PRV_ACT_CTAS_PROV_ALI` para completarlo,
y el SP no lo usa para la tasa 0%.

El `DETALLE` propio permite revertir con exactitud: el script inverso busca esas filas, devuelve
`NETO` a `EXENTO` en el renglón y la cabecera, y las borra. El prefijo "IVA 0%" se mantiene para que
cualquier listado que muestre el detalle lo lea igual. La condición `NETO` = 0 sin fila de alícuota
hace que el script sea reejecutable.

La corrección no pasa por `pendientes/` → `aplicados/`: es DML sobre datos de un cliente, fuera del
flujo de DESARROLLO (`db-scripts/README.md`). Se usa `otras-bases/`, como en
`generadorAsientosCompras`.

**D6. El asiento contable no se toca.**
Pasar de `EXENTO` a `NETO` no cambia el total ni las cuentas del asiento (proveedores contra gasto).
Solo cambia cómo se ve el comprobante en el libro de IVA compras (gravado al 0% en lugar de exento),
que es lo buscado.

**D7. Convenciones.**
Tipos `NUMERIC(18,3)`, como el resto de las salidas del borrador. El contrato `RESULTADO`/`MENSAJE_ERROR`
no aplica: son SP de dataset (firebird-conventions). Sin caracteres por encima de U+00FF en los
scripts (trigger `DDL_AUDITAR_DB`).

## Risks / Trade-offs

- [Artículos tasa 0% sin la alícuota 102 asignada siguen saliendo como exentos] → Es configuración del
  cliente. Se avisa en el ticket.
- [El criterio por artículo contradice al CFDI en algún caso; por ejemplo, el 9399 está timbrado
  "Exento"] → Lo eligió el cliente: "si un artículo tiene IVA 0%, es así para todo el mundo". Queda
  documentado.
- [Código fijo 102] → Si Tepic cambia la alícuota, hay que actualizar el SP. Va en una constante
  comentada.
- [La corrección escribe en producción] → La corre el desarrollador a mano, después de revisar el
  conteo previo (task 3.1), con reversión probada por diseño (D5).
- [Truncado] → 50 + 51 + 52 puede diferir en ±1 de la columna 50 anterior, por truncar cada columna
  por separado.

## Migration Plan

1. Respaldo del DDL de los dos SP, de DESARROLLO y de tepic-prod.
2. DESARROLLO: borrador y después `PROC_EXPORTAR_DIOT`.
3. tepic-prod, a mano: conteo previo, corrección de datos, los dos SP en el mismo orden y validación de
   octubre y noviembre.
4. Rollback en tepic-prod: los SP en orden inverso desde `rollback/tepic-prod-*` y después el script
   de reversión de datos. En DESARROLLO: los SP en orden inverso.
