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
- Las ex 0.2 (reintento del timbrado) y 0.3 (`DROP TABLE TMP_NCD_ALI_3DEC_BKP`) pasaron el 2026-11-26
  al change `apt-limpieza-fin-excepcion-tepic-prod` (tasks 2.1 y 2.2, y `objetos-a-borrar.md`), que
  junta la limpieza de tepic-prod al terminar la excepción. No bloquean el archivo de este change.

## 1. Preparar la copia

- [x] 1.1 El desarrollador restaura el backup del 25/11/2026 en tepic-test (o informa otro alias en
  `list-databases`). El agente verifica que la copia coincide con prod con la misma consulta en las
  dos bases:
  - universo con `COALESCE(NRO_REEMPLAZO_REEMPLAZO, NULLIF(NRO_COMPROBANTE_NUEVO, ''))`: 1.787 NC con
    `ASIENTOS_MODULOS`, 167 con segunda reemisión, total vigente 611.503,15;
  - existe N-0000-00001421 en el talonario 10279.

  Verificación: los mismos números en tepic-test y en tepic-prod.

  Hecho el 2026-11-26: la copia es el alias **`tepic-isr`** (`jardinestepic_isr.fdb`), no
  tepic-test; todo lo que sigue corre ahí. Coincide con prod: 1.787 NC, 167 con segunda reemisión,
  1.787 con `ASIENTOS_MODULOS`, total 611.503,15, existe N-0000-00001421. Es posterior a la corrección
  D7: N-0002-00005602 (talonario 10281) tiene 8,85 / 7,90 / 5,92, `TMP_NCD_ALI_3DEC_BKP` tiene
  3.695 filas / 1.743 NC, y ninguna NC del respaldo conserva 3 decimales. Las 318 filas con 3 decimales
  fechadas el 25/11 son de 258 comprobantes ajenos al lote (p. ej. 10268-F-0000-00002574).
- [x] 1.2 El desarrollador corre los pasos 1 (tablas) y 2 (SPs) de `tepic-test-01-...sql` contra
  tepic-test. Verificación: el agente consulta `RDB$RELATIONS`/`RDB$PROCEDURES` y ve las 3 tablas
  `TMP_NCD_*` y los SP `TMP_NCD_CARGAR` y `TMP_NCD_REGENERAR`, con `RDB$VALID_BLR = 1`.

## 2. Cargar y regenerar

- [x] 2.1 Correr `SELECT * FROM TMP_NCD_CARGAR`. Verificación:
  - `NC_UNIVERSO` = 1.787, `CON_ASIENTO` = 1.787, `SIN_ASIENTO` = 0;
  - `SUM(HABER - DEBE)` de la cuenta 4104 en `TMP_NCD_ASI_ACTUAL` es igual a la misma suma calculada
    en prod sobre `DET_ASIENTOS` de esos asientos.
- [x] 2.2 Prueba chica: `SELECT * FROM TMP_NCD_REGENERAR(5)`. Contra lo calculado a mano en la
  exploración, revisar N-0000-00001190: 4104 haber 168,31; 4751/4754/4756 debe 54,16/46,83/44,10;
  IVA 8,67/7,49/7,06. Si no está en las primeras 5, forzarla con
  `UPDATE TMP_NCD_UNIVERSO SET ESTADO = 'PENDIENTE'` solo para ella y procesarla. Anotar cuánto tardó
  la tanda para elegir `n`.

  Verificación: estado `OK`, balanceada y con 4104 = `TOTAL_NC_DESPUES`.

  Hecho el 2026-11-26 en `tepic-isr`: 5 OK, 0 errores, ~1 s. N-0000-00001190 coincide con lo
  calculado a mano (total 168,31 sin cambios, fecha 03/02/2026). Se eligió `n` = 200.
- [x] 2.3 Correr `SELECT * FROM TMP_NCD_REGENERAR(n)` en tandas hasta `PENDIENTES = 0`.
  - Si hay `ERROR`, revisar `SALIDO` en 1 o 2 casos y, si corresponde, reintentar como indica el
    paso 3 del script.

  Verificación: C1 de `tepic-test-02-...sql` muestra todo en `OK`, o lo que no está en `OK` tiene el
  motivo explicado.

  Hecho el 2026-11-26: tandas de 200, 400, 600 y 600 sin errores. C1: 1.787 `OK` (1.620 `2A-`,
  167 `1Z-`).

## 3. Comparar y controlar

- [x] 3.1 Correr C2 y C3 de `tepic-test-02-...sql` y clasificar las NC listadas: error, sin cuenta,
  desbalanceada, total cambiado por el redondeo, 4104 que no cuadra, fecha distinta o asiento actual
  que no suma el total original (~22 casos). Verificación:
  - C3: `ACTUAL_4104` es aproximadamente `TOTAL_ORIGINAL` y `DEBIO_4104` es aproximadamente
    `TOTAL_VIGENTE`;
  - cada NC de C2 tiene su motivo anotado en la nota de 4.1.

  Hecho el 2026-11-26. **Corrección del script 02:** `TEPIC_NCDOBLES_REHACER.TOTAL_ORIGINAL` (y por
  lo tanto `TMP_NCD_UNIVERSO.TOTAL_ORIGINAL`) trae el total corregido, no el de la NC doble: suma
  611.510,92 y C2 marcaba las 1.787 NC. En A, C2 y C3 se reemplazó por `COMPROBANTES.TOTAL` de
  `NRO_ORIGINAL`. Con eso el 4104 actual cuadra en las 1.787 NC (los ~22 casos previstos no aparecen).

  - C3: `ACTUAL_4104` 1.343.846,13 = `TOTAL_ORIGINAL`; `DEBIO_4104` 611.346,05 contra
    `TOTAL_VIGENTE` 611.503,15. Los 157,10 de diferencia son de una sola NC.
  - C2: 331 NC, todas con la fecha del asiento regenerado distinta de la del contable vigente. No
    afectan el ajuste, porque el período sale de la fecha vigente (D2):
    - 167 `1Z-`: el generador las fecha el 19/10/2026, que es el `FECHA_CONTABLE` de la NC nueva.
    - 164 `2A-` en el mismo mes, salvo 1 que pasa de abril a mayo.
    - Una de las `2A-`, N-0001-00005591 (talonario 10280, original N-0001-00001420), además manda su
      total, 157,10, a 3974 DEVOLUCIONES A CLIENTES y no a 4104. La NC está balanceada. Hay que
      revisarla con la contadora.
    - Ninguna con error, sin cuenta, desbalanceada ni con el total modificado al regenerar.
- [x] 3.2 Correr B (resumen por período y cuenta). Verificación: en cada período,
  `SUM(AJUSTE_DEBE) = SUM(AJUSTE_HABER)` (±0,01), y la suma de `DIF` de la cuenta 4104 en todos los
  períodos es igual a `TOTAL_ORIGINAL − TOTAL_VIGENTE` de C3.

  Hecho el 2026-11-26: 8 períodos (202601 a 202608) y todos cierran exactos (suma de `DIF` = 0).
  `DIF` del 4104 suma 732.500,08 = `ACTUAL_4104 − DEBIO_4104`. Contra
  `TOTAL_ORIGINAL − TOTAL_VIGENTE` (732.342,98) la diferencia es de 157,10, la de N-0001-00005591.
  - Cuentas que solo están en el asiento actual: 50 IVA TRASLADADO, 249 IVA POR TRASLADAR VENTAS
    CONTADO, 1313/1316 (cuentas de orden, 1 peso por NC), 812/818 (CP UI).
  - Cuentas que solo aparecen al regenerar: 543, 548, 570 y 573 (cuentas de venta PREV) y 21
    DEVOLUCIONES. Las resuelve la configuración actual de reglas: se avisa en Notas.

## 4. Entregable para la contadora

- [x] 4.1 Generar `docs/explorations/6957-ajuste-asientos-nc-dobles.xlsx` (Python + openpyxl, script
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

  Hecho el 2026-11-26. El detalle se trajo por MCP en 7 consultas por período y el script quedó en el
  scratchpad (`gen_excel_6957.py`). Relectura:
  - 9.373 filas de detalle y 1.787 NC;
  - `DIF` por período y cuenta: 0 diferencias entre "Detalle" y "Ajuste mensual";
  - cada período cierra (de 60.161,00 en 202601 a 18.476,72 en 202608);
  - 331 controles, cada uno con su motivo.

  La hoja "Ajuste mensual" calcula el resumen a partir del detalle y coincide con B por período.
- [x] 4.2 Guardar en `docs/explorations/6957-ajuste-asientos-nc-dobles.md` el diagnóstico de Recupero
  de IVA (proposal, Why) y el resumen del resultado (totales por período, casos de control). Comentar
  la tarea #6957 con ese resumen y la ruta del Excel, con `agregar_comentario_tarea` y el texto
  mostrado antes al desarrollador. Verificación: `listar_comentarios_tarea(6957)` muestra el
  comentario.

  Hecho el 2026-11-26: el comentario se publicó con el ok del desarrollador (16:08) y figura en
  `listar_comentarios_tarea(6957)`.

## 5. Limpieza

- La ex 5.1 (paso 99 de `tepic-test-01-...sql`, que borra los `TMP_NCD_*` de la copia `tepic-isr`
  cuando la contadora tenga el Excel) pasó el 2026-11-26 al change
  `apt-limpieza-fin-excepcion-tepic-prod` (`objetos-a-borrar.md`, sección tepic-isr; task 2.3).

## Testing

- **Testing automatizado (Playwright):** no aplica. No se tocan formularios.
- **Verificación manual:** la contadora revisa el Excel (fuera del change).

## Workflow follow-up

- Fuera de alcance: decidir en otra tarea qué hacer con N-0002-00002967 en `PROC_LIST_RECUPERO_IVA`
  (filtrar NC anuladas o corregir el dato).
- Archivar el change con `jkmate-archive` cuando 4.1 y 4.2 estén entregados.
