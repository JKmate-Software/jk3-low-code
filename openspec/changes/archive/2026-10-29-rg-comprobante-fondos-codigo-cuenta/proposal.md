**Ticket JKmate:** #75170 -- Comprobante de Ajustes de Fondos No muestra las cuentas

## Why

En Campos de Paz, el comprobante de un movimiento de fondos (`CR_ComprobanteFondo`, que se abre
desde "Ver Movimiento de Fondos") muestra la columna Código vacía o con el mismo código en todas las
líneas, aunque cada cuenta de fondos tiene su propia cuenta contable. Caso A-0001-00005047: 13050501
y 13050502.

La causa está documentada en `docs/explorations/75170-comprobante-ajustes-fondos-cuentas-validacion.md`:
- En el cliente se publicó la versión nueva del reporte, que lee `CONS_MOVIMIENTO_DET.CODIGO`, pero
  quedó la versión vieja del SP, que no devuelve esa columna.
- El 23/10 alguien parchó el reporte en el cliente apuntando la columna a
  `PROC_GET_DATOS_MOVIMIENTO.CODIGO_CUENTA_FONDO`, que repite la primera fila en todas las líneas.

Además, la versión de DESARROLLO de los SP del comprobante tiene defectos que conviene corregir antes
de llevarla al cliente.

## What Changes

- `CONS_MOVIMIENTO_DET`:
  - `LEFT JOIN CUENTAS`: una cuenta de fondos sin cuenta contable ya no desaparece del comprobante;
    la línea sale con el código vacío.
  - `CODIGO` pasa de `NUMERIC(18,3)` a `BIGINT`, el tipo de `CUENTAS.CODIGO`, para que no se imprima
    con decimales.
  - `TOTAL_DEBE_FMT` y `TOTAL_DEBE_MONTO_LETRAS` se calculan una sola vez con el total del debe del
    movimiento y salen iguales en todas las filas, también cuando hay centros de costo. Hoy son un
    acumulado parcial que solo se calcula en la rama sin centro de costo.
  - Nueva columna de salida `LEYENDA` (`DET_MOVIMIENTOS_FONDOS.LEYENDA`). `CR_ComprobanteFondo` ya la
    referencia en `Text30`, pero hoy sale vacía.
- `CONS_MOVIMIENTO_ENCAB`:
  - Se saca el `INNER JOIN CHEQUES`, que deja sin cabecera a los movimientos sin cheque.
  - `MOTIVO_ANULACION` pasa a una subconsulta `FIRST 1`.
- `PROC_GET_NIT_DET_MOV_FONDOS`: cuando la cabecera no tiene tercero, la lista de beneficiarios y
  documentos de las líneas sale sin repetidos y sin la `", "` final.
- `CR_ComprobanteFondo` en DESARROLLO: solo cambia el diccionario de `CONS_MOVIMIENTO_DET`. Se agrega
  la columna `LEYENDA` y `CODIGO` pasa a tipo numérico sin decimales. El diseño queda igual.
- JSON corregido de `CR_ComprobanteFondo` para Campos de Paz, armado a partir de su v12:
  - `Text18` vuelve a `{CONS_MOVIMIENTO_DET.CODIGO}`.
  - Se agregan `CODIGO` y `LEYENDA` al diccionario.
  - Se conserva la personalización del encabezado que hicieron el 23/10.
  - Lo publica a mano el desarrollador en el cliente.

## Capabilities

### New Capabilities
- `ver_movimientos_fondos/comprobante-movimiento-fondos`: contenido del comprobante impreso de un
  movimiento de fondos (código contable por línea, cabecera y beneficiario, totales).

### Modified Capabilities
(ninguna)

## Impact

- **Código / formulario afectado:**
  - Formularios: ninguno. `abm/ver_movimientos_fondos` (100841265) ya abre el comprobante vía
    `PROC_GET_FORMATO_COMPROBANTE` y no se toca.
  - Reporte `CR_ComprobanteFondo` (10080110): solo el diccionario.
- **Tools MCP:** `obtener_json_reporte` / `modificar_json_reporte` para el diccionario de
  `CR_ComprobanteFondo` en DESARROLLO; `abrir_vista_previa_reporte` para verificar.
- **Cambios de BD (DESARROLLO, `db-scripts/ver_movimientos_fondos/`):** `CREATE OR ALTER` de
  `CONS_MOVIMIENTO_DET`, `CONS_MOVIMIENTO_ENCAB` y `PROC_GET_NIT_DET_MOV_FONDOS`, con su respaldo en
  `rollback/`. No cambia el esquema de ninguna tabla.
- **Consumidores (`JKMT_DONDE_SE_USA` y `RDB$DEPENDENCIES`):**
  - `CR_ComprobanteFondo` (riesgo **ALTO**):
    - De `CONS_MOVIMIENTO_DET` usa `CODIGO`, que cambia de tipo, y `LEYENDA`, que es nueva.
    - También consume `CONS_MOVIMIENTO_ENCAB`.
    - Lo abren `abm/ver_movimientos_fondos`, `abm/LibroBanco`, `abm/imputyfacturacion`,
      `abm/pago_masivo_proveedores`, `abm/GestorPagosTrans` y `abm/ImportLoteTarjeta`.
  - `reportePagare` (riesgo **ALTO**), usado por `abm/LiquidacionPaciente`:
    - De `CONS_MOVIMIENTO_DET` no usa `CODIGO`, pero muestra `TOTAL_DEBE_FMT`, que pasa de acumulado
      parcial a total del movimiento.
    - De `CONS_MOVIMIENTO_ENCAB` usa `BENEFICIARIO_CAB`.
  - SP que llaman a `PROC_GET_NIT_DET_MOV_FONDOS` (riesgo **MEDIO**: la firma no cambia, cambia el
    texto de `BENEFICIARIO_CAB` / `NRO_DOCUMENTO_CAB`): `CONS_MOVIMIENTO_ENCAB`, `COSTOS_CONTABILIDAD`,
    `LIST_ASIENTOS_CENTROS_COSTOS`, `LIST_ASIENTOS_CENTROS_COSTOS2`, `LIST_ASIENTOS_CENTROS_COSTOS3`,
    `PROC_GET_DATOS_CHEQUE` y `PROC_GET_DATOS_MOVIMIENTO`.
- **Cliente Campos de Paz (`MEDELLIN64`):** el desarrollador despliega los tres SP y el JSON del
  reporte por el circuito habitual. El agente no aplica ningún script de este change en la base del
  cliente.
- **dependencias.json:** sin dependencias nuevas.
