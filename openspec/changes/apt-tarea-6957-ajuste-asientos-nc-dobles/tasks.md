# Tasks

Todo se corre en **tepic-test restaurada del backup de prod del 25/11/2026**
(`firebird-clientes`, `base: "tepic-test"`). **Nunca en tepic-prod**: `TMP_NCD_REGENERAR` borra y
regenera asientos de módulo reales (design D1, D4). En tepic-prod solo se hacen las lecturas de
control de 1.1 y la corrección de alícuotas del grupo 0, que está aplicada y tuvo su propio ok.

- **DDL:** lo corre el desarrollador en IBExpert/isql (design D5).
- **Ejecuciones de `TMP_NCD_*` y consultas:** las corre el agente por MCP, sin parámetro `change`,
  porque es una base de cliente fuera del flujo de `db-scripts/`.
- **Scripts:** [tepic-test-01-regenerar-asientos-ncdobles.sql](../../../db-scripts/TEPIC_NCDOBLES_REHACER/otras-bases/tepic-test-01-regenerar-asientos-ncdobles.sql)
  y [tepic-test-02-comparacion-asientos-ncdobles.sql](../../../db-scripts/TEPIC_NCDOBLES_REHACER/otras-bases/tepic-test-02-comparacion-asientos-ncdobles.sql).

## 0. Corregir las alícuotas con 3 decimales (tepic-prod, design D7)

- [x] 0.1 Aplicar los pasos 0 a 3 de
  [tepic-prod-corregir-iva-alicuotas-3dec.sql](../../../db-scripts/TEPIC_NCDOBLES_REHACER/otras-bases/tepic-prod-corregir-iva-alicuotas-3dec.sql)
  con ok del desarrollador. Aplicado el 2026-11-25 por `firebird-clientes`, con parámetro `change`.

  Verificación:
  - paso 0: 1.743 NC / 3.695 filas / −2,537;
  - respaldo: las mismas cifras;
  - control: 0 filas;
  - N-0002-00005602: 8,85 + 7,90 + 5,92 = 22,67.
- [ ] 0.2 El área de NC reintenta el timbrado de las NC rechazadas. Verificación: con la misma consulta
  de la exploración (`TIMBRADOS_XML_WS` con UUID), no queda ninguna NC del lote fechada el 25/11 sin
  timbrar por CFDI40119/40221. Si alguna sigue rechazada, revisar su XML.
- [ ] 0.3 Cuando todas estén timbradas, el desarrollador confirma y se borra el respaldo con
  `DROP TABLE TMP_NCD_ALI_3DEC_BKP` (paso 5, con ok). Verificación: la tabla ya no figura en
  `RDB$RELATIONS`.

## 1. Preparar la copia

- [ ] 1.1 El desarrollador restaura el backup del 25/11/2026 en tepic-test (o informa otro alias en
  `list-databases`). El agente verifica que la copia coincide con prod con la misma consulta en las
  dos bases:
  - universo con `COALESCE(NRO_REEMPLAZO_REEMPLAZO, NULLIF(NRO_COMPROBANTE_NUEVO, ''))`: 1.787 NC con
    `ASIENTOS_MODULOS`, 167 con segunda reemisión, total vigente 611.503,15;
  - existe N-0000-00001421 en el talonario 10279.

  Verificación: los mismos números en tepic-test y en tepic-prod.
- [ ] 1.2 El desarrollador corre los pasos 1 (tablas) y 2 (SPs) de `tepic-test-01-...sql` contra
  tepic-test. Verificación: el agente consulta `RDB$RELATIONS`/`RDB$PROCEDURES` y ve las 3 tablas
  `TMP_NCD_*` y los SP `TMP_NCD_CARGAR` y `TMP_NCD_REGENERAR`, con `RDB$VALID_BLR = 1`.

## 2. Cargar y regenerar

- [ ] 2.1 Correr `SELECT * FROM TMP_NCD_CARGAR`. Verificación:
  - `NC_UNIVERSO` = 1.787, `CON_ASIENTO` = 1.787, `SIN_ASIENTO` = 0;
  - `SUM(HABER - DEBE)` de la cuenta 4104 en `TMP_NCD_ASI_ACTUAL` es igual a la misma suma calculada
    en prod sobre `DET_ASIENTOS` de esos asientos.
- [ ] 2.2 Prueba chica: `SELECT * FROM TMP_NCD_REGENERAR(5)`. Contra lo calculado a mano en la
  exploración, revisar N-0000-00001190: 4104 haber 168,31; 4751/4754/4756 debe 54,16/46,83/44,10;
  IVA 8,67/7,49/7,06. Si no está en las primeras 5, forzarla con
  `UPDATE TMP_NCD_UNIVERSO SET ESTADO = 'PENDIENTE'` solo para ella y procesarla. Anotar cuánto tardó
  la tanda para elegir `n`.

  Verificación: estado `OK`, balanceada y con 4104 = `TOTAL_NC_DESPUES`.
- [ ] 2.3 Correr `SELECT * FROM TMP_NCD_REGENERAR(n)` en tandas hasta `PENDIENTES = 0`.
  - Si hay `ERROR`, revisar `SALIDO` en 1 o 2 casos y, si corresponde, reintentar como indica el
    paso 3 del script.

  Verificación: C1 de `tepic-test-02-...sql` muestra todo en `OK`, o lo que no está en `OK` tiene el
  motivo explicado.

## 3. Comparar y controlar

- [ ] 3.1 Correr C2 y C3 de `tepic-test-02-...sql` y clasificar las NC listadas: error, sin cuenta,
  desbalanceada, total cambiado por el redondeo, 4104 que no cuadra, fecha distinta o asiento actual
  que no suma el total original (~22 casos). Verificación:
  - C3: `ACTUAL_4104` es aproximadamente `TOTAL_ORIGINAL` y `DEBIO_4104` es aproximadamente
    `TOTAL_VIGENTE`;
  - cada NC de C2 tiene su motivo anotado en la nota de 4.1.
- [ ] 3.2 Correr B (resumen por período y cuenta). Verificación: en cada período,
  `SUM(AJUSTE_DEBE) = SUM(AJUSTE_HABER)` (±0,01), y la suma de `DIF` de la cuenta 4104 en todos los
  períodos es igual a `TOTAL_ORIGINAL − TOTAL_VIGENTE` de C3.

## 4. Entregable para la contadora

- [ ] 4.1 Generar `docs/explorations/6957-ajuste-asientos-nc-dobles.xlsx` (Python + openpyxl, script
  en el scratchpad) con 4 hojas:
  - **Ajuste mensual:** B.
  - **Detalle:** A, por comprobante y cuenta.
  - **Controles:** C2.
  - **Notas:** criterio (asiento contable vigente contra el regenerado con el generador del sistema
    sobre la NC corregida, neto por cuenta), signos (`DIF > 0` va al debe), universo, exclusiones (15
    NC anuladas sin asiento) y aviso de que las cuentas se resuelven con la configuración actual.

  El detalle (~14.000 filas) se trae por MCP paginado por período o lo exporta el desarrollador desde
  IBExpert. Verificación: el agente relee el Excel y comprueba que los totales por período de
  "Detalle" coinciden con "Ajuste mensual" y que el conteo de NC es 1.787.
- [ ] 4.2 Guardar en `docs/explorations/6957-ajuste-asientos-nc-dobles.md` el diagnóstico de Recupero
  de IVA (proposal, Why) y el resumen del resultado (totales por período, casos de control). Comentar
  la tarea #6957 con ese resumen y la ruta del Excel, con `agregar_comentario_tarea` y el texto
  mostrado antes al desarrollador. Verificación: `listar_comentarios_tarea(6957)` muestra el
  comentario.

## 5. Limpieza

- [ ] 5.1 Cuando la contadora confirme que tiene el Excel, el desarrollador corre el paso 99 de
  `tepic-test-01-...sql` en tepic-test. Verificación: `RDB$RELATIONS`/`RDB$PROCEDURES` ya no muestran
  `TMP_NCD_*`.

## Testing

- **Testing automatizado (Playwright):** no aplica. No se tocan formularios.
- **Verificación manual:** la contadora revisa el Excel (fuera del change).

## Workflow follow-up

- Fuera de alcance: decidir en otra tarea qué hacer con N-0002-00002967 en `PROC_LIST_RECUPERO_IVA`
  (filtrar NC anuladas o corregir el dato).
- Archivar el change con `jkmate-archive` cuando 4.1 y 4.2 estén entregados.
