# Design

## Context

La motivación y el diagnóstico están en proposal.md (Why). Este design cubre cómo se obtiene el
asiento "como debió ser" de cada NC y cómo se arma la salida para la contadora.

Circuito actual del asiento de una NC de venta en Tepic (relevado de tepic-prod el 2026-11-25; los
fuentes se copiaron al scratchpad de esa sesión, que es temporal):

```
GENERAR_ASIENTO_COMPROBANTE(tal, nro, modelo, 'MOD_VENTAS')     <- lo llama la app o un SP masivo
  ├─ PROC_ACT_CONDICIONAL_COMP          reescribe COMPROBANTES_CONDICIONALES / DET_*_COND_CC
  │                                     (de la NC y, vía PRV_GEN_COPIAR_CONDICIONALES, de su factura)
  ├─ PROC_AJUSTAR_COMPROBANTES_COMP     redondea los renglones de la NC (NETO_CALC/IVA_CALC) y
  │                                     recalcula los totales de COMPROBANTES
  ├─ COMPROBANTES_VARIABLES 10/11       + PRV_REGENERAR_VARIABLES_COMP (PRJ_TEPIC)
  ├─ ASIENTOS_MODULOS                   fecha = COALESCE(FECHA_CONTABLE, FECHA) -> mes original
  ├─ por línea del modelo 87: PROC_GET_CUENTA_X_COND_REGLA + GUARDAR_DETALLE_ASIENTO_N
  │     43 CP_DARTNET (neto por renglón, Debe) | 22 descuentos (Haber) | 40 gastos (Debe)
  │     45 CP_DETIMPU (IVA por alícuota, Debe) | 19 CP_TOTAL -> 4104 CLIENTES CONTADO (Haber)
  ├─ PROC_GENERA_DIST_CENT_COND_RE      centros de costo (FORZAR_DISTRIBUCION_CC = 1 en Tepic)
  ├─ SUSPEND
  └─ JKMT_CHECAR_ASIENTO / JKMT_CHECAR_DIST_ASIENTO   redondeo a 2 decimales y cierre
PROC_IMPORTAR_ASIENTOS_CONTAB (en lote, más tarde)   -> ASIENTOS + DET_ASIENTOS: UNA línea por cuenta,
                                                      neta (Σdebe − Σhaber), en modo 'Por Comprobante'
```

Las cuentas no dependen solo del artículo, sino de reglas condicionales (plan, sucursal, CP vs CP PREV,
etc.). Las NC corregidas no tienen condicionales cargados, así que hay que regenerarlos para resolver
las cuentas.

## Goals / Non-Goals

**Goals:**
- Obtener el asiento "debió ser" con la misma lógica que usa el sistema, no con una aproximación.
- Comparar contra lo que hoy está en el mayor (el asiento contable), con la misma granularidad: neto
  por cuenta.
- Que el proceso pueda reanudarse en tandas y que cada NC con error quede aislada e identificada.

**Non-Goals:**
- Corregir los asientos en prod o reimportar a contabilidad.
- Centros de costo.
- Cambiar el generador.

## Decisions

### D1. Regenerar con el generador real en una copia de prod, no con una copia TMP_ del generador en prod

- **Alternativas descartadas:**
  - **Proporcional** (cada línea × total nuevo / total original): el reparto entre cuentas queda
    aproximado.
  - **Emparejar línea a línea por posición o por leyenda:** el asiento agrupa por cuenta y la cuenta
    no depende solo del artículo. Funcionaba en 1.580 de 1.787 NC y el resto quedaba para revisión
    manual.
  - **Copia TMP_ del generador en prod:** unas 50 líneas en el generador y 150 en 7 SPs auxiliares. Aun
    así escribe condicionales y variables reales, salvo que se copien unas 1.000 líneas más, y hay que
    neutralizar `PROC_AJUSTAR_COMPROBANTES_COMP`.
- **Elegida:** el backup de prod del 25/11/2026 restaurado en tepic-test. Ahí se corre el generador sin
  modificar, así que el resultado es exacto y prod no se toca. tepic-dev y tepic-test, tal como están
  hoy, no sirven: no tienen la segunda reemisión (falta N-0000-00001421 del 23/11) ni la columna
  `NRO_REEMPLAZO_REEMPLAZO`.

### D2. "Como está" = asiento contable vigente; "debió ser" = módulo regenerado, neto por cuenta

- **Como está:** `DET_ASIENTOS` del `COD_ASIENTO_CONTABLE` de la NC, que es lo que figura en el mayor.
  El asiento contable no se borra al regenerar, así que sigue disponible para comparar.
- **Debió ser:** `DET_ASIENTOS_MODULOS` del asiento regenerado, agrupado por cuenta con la misma regla
  que `PROC_IMPORTAR_ASIENTOS_CONTAB` (neto: debe si es positivo, haber si es negativo).
- **Por qué no se reimporta a contabilidad:** la reimportación crea `ASIENTOS` nuevos con `CODIGO`
  nuevo y exige que todo el rango esté balanceado. No aporta nada al análisis.
- **Mes del ajuste:** el de `ASIENTOS.FECHA` vigente, que coincide con `FECHA_CONTABLE` de la NC.
  Qué asiento de ajuste se carga y con qué fecha lo decide la contadora.

### D3. Universo desde `TEPIC_NCDOBLES_REHACER`

- **Universo:** `COALESCE(NRO_REEMPLAZO_REEMPLAZO, NULLIF(NRO_COMPROBANTE_NUEVO, ''))`. En prod son
  1.787 NC: 1.620 reemitidas una vez y 167 con segunda reemisión. Todas tienen asiento, y el
  `COD_ASIENTO_CONTABLE` de la tabla coincide con el de `ASIENTOS_MODULOS`.
- **Por qué no la consulta original:** `COALESCE(NRO_REEMPLAZO_REEMPLAZO, NRO_COMPROBANTE)` devuelve
  la NC original anulada.
- **Tipo de dato:** `COD_TALONARIO` es VARCHAR en esa tabla, por eso se usa `CAST(TRIM(...) AS INTEGER)`.
- **Excluidas:** las 15 filas con `NRO_COMPROBANTE_NUEVO = ''` son NC anuladas sin asiento.

### D4. Mecánica de `TMP_NCD_REGENERAR`

- **Por cada NC:**
  1. Borra `DET_ASIENTOS_MOD_COND` (su FK a `ASIENTOS_MODULOS` es NO ACTION).
  2. Borra `ASIENTOS_MODULOS`. El detalle y las imputaciones se borran en cascada; `ASIENTOS` no se
     toca.
  3. Llama al generador.
- **Cómo se consume el generador:** con `FOR SELECT`, no con un singleton. El generador hace `SUSPEND`
  antes de `JKMT_CHECAR_ASIENTO`, así que hay que consumirlo entero para que redondee.
- **Tandas:** de `P_CANTIDAD` NC por llamada, una transacción por llamada, para no superar el timeout
  del MCP.
- **`WHEN ANY DO` por NC:** es una excepción a la convención, autorizada por el desarrollador el
  2026-11-25 para este SP descartable. Firebird deshace solo el bloque de esa NC (su asiento anterior
  queda igual), la marca `ESTADO = 'ERROR'` con SQLCODE/GDSCODE/SQLSTATE y sigue con la próxima. Sin
  esto, una NC con error abortaría la tanda y bloquearía las siguientes, porque va primera en el orden.
- **Estados:** `OK`, `SIN_ASI` (el generador no devolvió asiento), `SIN_AM` (la NC no tenía asiento) y
  `ERROR`.
- **Total de la NC:** se guarda `TOTAL_NC_ANTES` y `TOTAL_NC_DESPUES` para detectar si
  `PROC_AJUSTAR_COMPROBANTES_COMP` cambió la NC al redondear.

### D5. Ejecución: el DDL a mano, las corridas por MCP

- **DDL (tablas y SPs):** el filtro `validateSql` de `firebird-clientes` bloquea los CREATE de SP con
  `INSERT`/`DELETE`. Los pasos 1 y 2 de `tepic-test-01-...sql` los corre el desarrollador en
  IBExpert/isql, contra tepic-test.
- **Corridas:** `SELECT * FROM TMP_NCD_CARGAR` y `SELECT * FROM TMP_NCD_REGENERAR(n)` sí pasan. Las
  corre el agente con `base: "tepic-test"`.
- **Scripts en `otras-bases/`:** no se aplican en DESARROLLO ni en prod, así que no siguen el flujo
  `pendientes/` → `aplicados/` (mismo criterio que `exportar_diot/otras-bases/`).

### D6. Salida

- **Archivo:** Excel generado por el agente (Python + openpyxl) en `docs/explorations/`, con el
  resultado de las consultas A, B y C de `tepic-test-02-comparacion-asientos-ncdobles.sql`.
- **Hojas:**
  - Detalle: comprobante y cuenta, con NC vigente, original e intermedia.
  - Ajuste mensual: período y cuenta, con columnas de ajuste debe y haber. Cada período cierra.
  - Controles.
  - Notas: criterio y signos.
- **Volumen:** el detalle tiene unas 14.000 filas y por el MCP se trae paginado por período. Si es muy
  pesado, el desarrollador lo exporta desde IBExpert y el agente solo da formato.

### D7. Alícuotas con 3 decimales: igualarlas al IVA del renglón, no redondearlas

- **Por qué no `ROUND(IMPORTE, 2)`:** en 14 NC el IVA termina en 5 (8,495, 9,575…). `ROUND` lo sube
  (8,50) y queda 1 centavo arriba del renglón, que está grabado como 8,49.
- **La regla elegida:** alícuota = `DET_COMPROBANTES.IVA_DISCRIMINADO` del renglón (`ORDEN_DETALLE`).
  Con ella, la suma de las alícuotas da `COMPROBANTES.IVA` en las 1.743 NC sin tocar renglones, cabecera
  ni asiento.
- **Las NC ya timbradas no se tocan,** porque su XML ya se emitió.
- **Cómo se aplicó:** respaldo en una tabla y luego `MERGE` condicionado al valor respaldado. Así el
  script es idempotente y el rollback no pisa cambios posteriores.
- **Efecto en el análisis de asientos (D1–D6):** el backup del 25/11 es posterior a esta corrección (verificarlo en 1.1: N-0002-00005602 con 7,90 / 5,92).
  El generador usa las alícuotas para las líneas de IVA (variable 45), así que "debió ser" sale a 2
  decimales.

## Risks / Trade-offs

- **[La copia no es idéntica a prod en el momento de correrla]** → Antes de regenerar, comparar
  universo y totales con prod: 1.787 NC, total vigente 611.503,15, y cantidad y suma del 4104 actual.
- **[El generador hoy resuelve cuentas con la configuración actual de reglas y artículos, que pudo
  cambiar desde ene–ago]** → Es lo mismo que pasaría al regenerar en prod. Se avisa en la hoja de
  notas. Si hay cuentas inesperadas, aparecen como líneas solo en "debió ser" y se revisan con la
  contadora.
- **[`PROC_AJUSTAR_COMPROBANTES_COMP` redondea los renglones de la NC en la copia]** → El control C2
  lista las NC cuyo total cambió. La comparación usa `TOTAL_NC_DESPUES`.
- **[El generador no resuelve una cuenta]** → La línea queda con `COD_CUENTA` 0, `CON_CUENTA` = 0, y
  aparece en C2.
- **[~22 NC cuyo asiento actual no suma el total original]** (`SUMA_DET_ASIENTO` ≠ `ORIG_TOTAL` en el
  Excel del área) → Igual se comparan contra lo que está en el mayor, y C2 las lista.
- **[Timeout del MCP en tandas grandes]** → Arrancar con `TMP_NCD_REGENERAR(5)` para medir y ajustar
  `n`.

## Migration Plan

No hay deploy. Limpieza: el paso 99 del script borra los objetos `TMP_NCD_*` de la copia cuando la
contadora tenga el Excel.

## Open Questions

- ¿Se resuelve en otra tarea el caso N-0002-00002967 de Recupero de IVA (filtro `N.ANULADO = 0` en
  `PROC_LIST_RECUPERO_IVA` o corrección del dato)? No afecta este change.
