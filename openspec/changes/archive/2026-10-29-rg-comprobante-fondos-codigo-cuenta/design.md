## Context

Motivación y diagnóstico: ver proposal.md (Why) y
`docs/explorations/75170-comprobante-ajustes-fondos-cuentas-validacion.md` ("Resultados en
MEDELLIN64").

Estado actual en DESARROLLO:

- **`CONS_MOVIMIENTO_DET(COD_MOVIMIENTO_FONDO)`**
  - Recorre `DET_MOVIMIENTOS_FONDOS` con `INNER JOIN CUENTAS_FONDOS` e `INNER JOIN CUENTAS`.
  - `CODIGO` es `NUMERIC(18,3)`, pero `CUENTAS.CODIGO` es `BIGINT`.
  - Por cada línea, emite primero las imputaciones de `IMPUTACIONES_DET_FONDOS` (centro de costo /
    sucursal) y después el remanente.
  - En la rama de centro de costo, `TOTAL_DEBE` suma `DEBE_CUENTA` en lugar de `DEBE`.
  - `TOTAL_DEBE_FMT` y `TOTAL_DEBE_MONTO_LETRAS` solo se calculan en la rama del remanente, así que
    cada fila lleva un acumulado parcial.
- **`CONS_MOVIMIENTO_ENCAB`**: hace `INNER JOIN CHEQUES` para sacar `MOTIVO_ANULACION` de
  `CHEQUES.OBSERVACIONES`. Un movimiento sin cheque no devuelve cabecera, y uno con N cheques devuelve
  N cabeceras.
- **`PROC_GET_NIT_DET_MOV_FONDOS(COD_MOVIMIENTO_FONDO, ITEM)`**: si la cabecera no tiene cliente ni
  proveedor, concatena `doc || ', ' || acumulado` por cada línea. Repite terceros y deja `", "` al
  final.
- **`CR_ComprobanteFondo` v1**:
  - `Text18 = {CONS_MOVIMIENTO_DET.CODIGO}`.
  - `Text30 = {CONS_MOVIMIENTO_DET.LEYENDA}`, un campo que el SP no devuelve y que tampoco está en el
    diccionario.
  - `Text30` y `Text10` (beneficiario) ocupan la misma posición, pero no se superponen: sus condiciones
    (`Enabled: false`) muestran la LEYENDA solo para PARQUESANTO DEL ECUADOR y SERVIES, y el
    beneficiario para el resto de las empresas.

El cliente Campos de Paz tiene versiones viejas de los tres SP y la v12 de `CR_ComprobanteFondo`,
personalizada en su diseñador.

## Goals / Non-Goals

**Goals:**
- Dejar los tres SP de DESARROLLO listos para desplegar en el cliente sin perder líneas ni cabeceras.
- Un JSON de reporte para Campos de Paz que corrija el código sin pisar su personalización.

**Non-Goals:**
- Unificar el diseño del reporte de DESARROLLO con la personalización del cliente (sucursal, NIT).
- Cambiar el reparto por centros de costo de `IMPUTACIONES_DET_FONDOS`. El signo invertido del
  remanente, anotado en la exploración, queda fuera.
- Aplicar nada en `MEDELLIN64` desde el agente.

## Decisions

1. **`LEFT JOIN CUENTAS` en `CONS_MOVIMIENTO_DET`.** `CUENTAS_FONDOS` sigue con `INNER JOIN`: toda
   línea tiene cuenta de fondos (FK).
   - Descartado: mantener `INNER JOIN CUENTAS`. Oculta líneas del comprobante sin avisar y el
     comprobante deja de cuadrar.
2. **`CODIGO BIGINT`.** Es el mismo tipo que `CUENTAS.CODIGO`. Un `NUMERIC(18,3)` puede llegar al JSON
   como `.000`, y el texto del reporte no tiene formato numérico.
   - Cambiar el tipo de un campo de salida es riesgo ALTO según la tabla de riesgos. Acá lo
     acotamos: solo lo consume `CR_ComprobanteFondo`, que lo trata como texto, y se verifica con
     vista previa.
   - Descartado: `VARCHAR`. Se desalinea de la columna de origen y no aporta nada.
3. **Total del debe calculado una sola vez.** Antes del `FOR`:
   - se hace `SELECT SUM(DEBE)` de `DET_MOVIMIENTOS_FONDOS` para el movimiento;
   - se formatea y se pasa a letras una sola vez, con las mismas funciones de hoy
     (`FORMATO_IMPORTES_CON_SEP`, `MONTO_IMPORTE_EN_LETRAS` / `MONTO_IMPORTE_EN_LETRAS_Y_DEC`);
   - todas las filas devuelven el mismo valor.

   Descartado: corregir el acumulado fila a fila. `reportePagare` lee el campo en la primera fila, así
   que un acumulado parcial le da un importe incorrecto.
4. **`LEYENDA` como última columna de salida de `CONS_MOVIMIENTO_DET`.** Al agregarla al final no
   cambia el orden de las columnas existentes, por si algún consumidor las lee por posición.
5. **`MOTIVO_ANULACION` por subconsulta `FIRST 1`** sobre `CHEQUES`, ordenada por `COD_CHEQUE`, en
   lugar del JOIN. Conserva el dato cuando hay cheque, sin filtrar ni duplicar la cabecera.
6. **Lista de terceros sin repetidos en `PROC_GET_NIT_DET_MOV_FONDOS`.**
   - Se recorre con `SELECT DISTINCT` sobre los pares (documento, nombre) de las líneas.
   - Se descartan los pares nulos, que antes anulaban toda la concatenación.
   - Se antepone cada tercero, como hoy, y el separador va solo entre elementos.
   - Se acumula en variables largas y se recorta al final, conservando los cortes a 145/75 caracteres
     con `...`. Antes la concatenación podía desbordar el `VARCHAR`.
   - El bloque por `ITEM` (`NRO_DOCUMENTO_DET` / `BENEFICIARIO_DET`) no cambia.
7. **Reporte de DESARROLLO: solo el diccionario.** Con `obtener_json_reporte` y después
   `modificar_json_reporte`, en la fuente `CONS_MOVIMIENTO_DET`:
   - se agrega la columna `LEYENDA` (`System.String`);
   - `CODIGO` queda `System.String`, como todas las columnas de la fuente (incluso `DEBE`/`HABER`):
     con el SP en `BIGINT` ya llega sin decimales.

   El diseño no se toca. Descartado: pasar `CODIGO` a `System.Int64` (decidido al aplicar): deja la
   columna distinta del resto sin aportar nada.
8. **Reporte del cliente: JSON derivado de su v12.** Se parte del blob v12 exportado de `MEDELLIN64` y
   se cambian solo dos cosas:
   - `Text18.Text.Value` → `{CONS_MOVIMIENTO_DET.CODIGO}`;
   - en la fuente `CONS_MOVIMIENTO_DET` del diccionario, se agregan `CODIGO` y `LEYENDA`
     (`System.String`).

   El resultado se guarda en `docs/explorations/75170-CR_ComprobanteFondo-camposdepaz.json` y el
   desarrollador lo publica en el cliente. Descartado: volver a la v1, porque se pierde la
   personalización del encabezado del 23/10.

Convenciones (`firebird-conventions`):
- Los tres SP conservan nombre y firma de entrada: renombrarlos rompe a sus consumidores.
- No se les agrega el contrato `RESULTADO`/`MENSAJE_ERROR`: son SP de lectura que consumen reportes u
  otros SP.
- Sí se agrega el encabezado de comentario `Nombre` / `Descripción` / `Última modificación`.
- Montos en `NUMERIC(18,3)`.

## Risks / Trade-offs

- [`CODIGO` cambia de tipo] → solo lo consume `CR_ComprobanteFondo`. Se actualiza su diccionario y se
  verifica con vista previa.
- [`TOTAL_DEBE_FMT` deja de ser acumulado en `reportePagare`] → es lo correcto para un pagaré. Se
  verifica con un movimiento de `abm/LiquidacionPaciente`.
- [Cambia el texto de `BENEFICIARIO_CAB` / `NRO_DOCUMENTO_CAB` para `COSTOS_CONTABILIDAD`,
  `LIST_ASIENTOS_CENTROS_COSTOS*`, `PROC_GET_DATOS_CHEQUE` y `PROC_GET_DATOS_MOVIMIENTO`] → solo se
  quitan los repetidos y la coma final, y la firma no cambia. Se prueban dos de esos consumidores
  (task 2.5).
- [Las versiones del cliente difieren de DESARROLLO en más de lo que vimos] → el despliegue reemplaza
  los tres SP completos. Antes de publicar, el desarrollador respalda los del cliente
  (`RDB$PROCEDURE_SOURCE`).
- [El JSON del cliente se edita fuera del diseñador] → se valida que sea JSON válido y que, en un diff
  contra la v12, cambien solo los nodos indicados.

## Migration Plan

1. Respaldar en `rollback/` el DDL actual de los tres SP en DESARROLLO y aplicar los scripts de
   `pendientes/` (flujo `jkmate-apply`).
2. Actualizar el diccionario de `CR_ComprobanteFondo` en DESARROLLO y verificar con vista previa.
3. Generar el JSON para el cliente.
4. Despliegue en Campos de Paz, a cargo del desarrollador: respaldar los tres SP del cliente, aplicar
   los nuevos y publicar el JSON. Se valida con el comprobante A-0001-00005047 (13050501 / 13050502).

Rollback:
- En DESARROLLO, los scripts de `rollback/`.
- En el cliente, los respaldos de los tres SP y la v12 del reporte, que queda en el historial de
  `REPORTES_WEB`.
