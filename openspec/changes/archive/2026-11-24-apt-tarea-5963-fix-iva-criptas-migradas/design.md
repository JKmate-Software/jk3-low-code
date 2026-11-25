# Design

## Context

Ver proposal.md (Why) y spec `comprobantes/correccion-iva-exento-migrado`. Estado relevado en tepic-prod el
2026-11-23:

- Las agrupaciones 11003, 11014, 11015 y 11016 tienen todos sus artículos con
  `ARTICULOS.CONDICION_IMPUESTO_VENTA` Exento (11015 con un espacio final: `'Exento '`). Se filtra por
  agrupación, no por ese texto.
- Renglones con el síntoma (factura no anulada, `FECHA <= 2025-12-31`, IVA <> 0): 26.270, uno por factura.
  Hay una sola factura con otro renglón con IVA, y no tiene saldo.
- **Facturas con saldo** (ver D8): el vínculo con el crédito es `COMPROBANTES.COD_CREDITO`, el mismo que
  usa `PROC_CREDITO_DE_CONTRATO`. Por el plan de venta no hay ninguna.
  - 24.472 facturas no tienen crédito: todas son de contado (`COD_CONDICION_VENTA = 1`).
  - 1.798 tienen crédito: 187 en 2011 CANCELADO (con `FECHA_BAJA`), 103 en 2017 CONCLUIDO, 1.497 en
    2014 VIGENTE con todas las cuotas rendidas y **11 en 2014 VIGENTE con cuotas sin rendir**.
  - Alcance: **11 facturas, 11 renglones y 8 descuentos**, de 2007 a 2015, agrupaciones 11003, 11014 y
    11015. IVA de renglones 44.862,887; IVA de descuentos 3.419,834; IVA de cabeceras ≈ 41.443,05. No
    hay facturas mixtas.
  - Solo 2 de las facturas sin cuotas pendientes tuvieron cuotas rendidas en 2026 (IVA 27.408,828).
- En las facturas alcanzadas, la cabecera cumple `NETO + NO_GRAVADO + EXENTO + IVA + IMPUESTO = TOTAL`.
  Todos los descuentos están ligados al renglón alcanzado (`TABLA_DETALLE = 'DET_COMPROBANTES'`,
  `ORDEN_DETALLE = ORDEN`), y ni renglones ni descuentos tienen `IMPUESTO_*` ni `NO_GRAVADO` distintos
  de 0.
- En la cabecera, `IVA` = IVA del renglón − IVA del descuento. Ejemplo: 10407 M-0001-00068795, con
  6.756,965 − 905,49 = 5.851,476 (redondeo de 0,001). Su descuento tiene `IMPORTE` 6.564,8 y `TOTAL`
  13.129,6: el `TOTAL` calculado da el doble porque `EXENTO` = `IMPORTE` además de `NETO` + `IVA`, igual
  que en el resto.
- **Columnas calculadas (COMPUTED BY), de solo lectura** (relevado en el apply, 2026-11-23):
  - `DET_COMPROBANTES`: `TOTAL` = `NETO + IVA_NO_DISCRIMINADO + IMPUESTO_NO_DISCRIMINADO + IVA_DISCRIMINADO
    + IMPUESTO_DISCRIMINADO`; `NETO_CALC` = `TOTAL` − IVA − impuestos; `IVA_CALC` = `TOTAL − NETO_CALC`.
  - `DET_COMPROBANTES_DESCUENTOS`: `TOTAL` = `NETO + NO_GRAVADO + EXENTO + IVA_* + IMPUESTO_*`;
    `NETO_CALC` e `IVA_CALC` derivados de `TOTAL`.
  - `COMPROBANTES`: `TOTAL` = `NETO + NO_GRAVADO + EXENTO − DESCUENTO_* + RECARGO_* + IVA + IMPUESTO`.

  Ningún `UPDATE` ni `MERGE` puede escribirlas: un SP que lo intenta no compila (`Attempted update of
  read-only column`).
- Patrón destino: facturas exentas bien grabadas de 2025, como 10407 M-0001-00138329. Renglón `'Exento'`,
  `NETO = TOTAL`, `NETO_CALC = TOTAL`, IVA en 0. Descuento solo con `IMPORTE` (5.500) y todo lo demás en 0,
  `TOTAL` incluido. Cabecera con el total en `NETO`, `EXENTO` 0 e `IVA` 0.
- Triggers: `TR_COMPROBANTES_UPD` (BU) solo completa `FECHA_HORA_CARGA` si es nula y no hay ninguna nula
  en el alcance. `TR_COMPROBANTES_AU` solo actúa al anular. `DET_COMPROBANTES` solo tiene trigger de
  borrado y `DET_COMPROBANTES_DESCUENTOS` no tiene triggers.

## Goals / Non-Goals

**Goals:**
- Una sola ejecución en tepic-prod que corrija las facturas con saldo (11 al relevamiento), reproducible
  en simulación y reversible.

**Non-Goals:**
- Corregir las facturas sin saldo (contado, créditos cancelados o concluidos, o sin cuotas sin rendir),
  aunque tengan el mismo IVA migrado.
- Corregir otras agrupaciones, otros años o la condición de renglones `'Gravado'` que ya tienen IVA 0.
- Regenerar asientos, timbrados o cuotas.
- Dejar el SP como herramienta genérica de corrección de IVA: es específico de esta migración.

## Decisions

**D1. Recorrido por renglón con `FOR SELECT` y `UPDATE` por clave primaria.** El cursor parte de
`SUBGRUPOS` (agrupaciones 11003, 11014, 11015 y 11016) → `ARTICULOS` → `DET_COMPROBANTES` → `COMPROBANTES`
→ `CREDITOS` (`COD_CREDITO`) → `ESTADOS_DEUDAS`, con los filtros del alcance y el criterio de saldo de D8.
Para cada renglón:
1. Suma el IVA de sus descuentos.
2. Respalda cabecera, renglón y descuentos.
3. Actualiza los descuentos, después la cabecera con `NETO = NETO + (IVA_RENGLON − IVA_DESCUENTOS)` e
   `IVA = IVA − (IVA_RENGLON − IVA_DESCUENTOS)`, y por último el renglón.

Los `UPDATE` escriben solo columnas físicas: en el descuento, `NETO`, `EXENTO` e IVA en 0; en la cabecera,
`NETO` e `IVA`; en el renglón, `CONDICION_IMPUESTO`, `NETO = TOTAL` (valor previo, que Firebird toma antes
del `UPDATE`) e IVA en 0. Nunca `TOTAL`, `NETO_CALC` ni `IVA_CALC`: se recalculan solos.

Alternativa descartada: `UPDATE` masivos con subconsultas correlacionadas. La convención prefiere
set-based, pero aquí la cabecera depende del IVA del renglón y de sus descuentos antes de corregirlos, así
que habría que ordenar cuatro `UPDATE` con `EXISTS` sobre todo `COMPROBANTES` hasta 2025. El recorrido por
clave primaria es predecible, deja el respaldo ligado a cada fila y ajusta bien la cabecera si apareciera
una factura mixta. El volumen es de 11 iteraciones. Firebird 3 mantiene la estabilidad del cursor ante los
`UPDATE` del mismo `DET_COMPROBANTES`.

**D2. Resumen calculado antes de escribir, igual en los dos modos.** Un `SELECT` agregado sobre el mismo
alcance calcula `FACTURAS` (`COUNT(DISTINCT)` de la clave del comprobante), `RENGLONES`, `DESCUENTOS`,
`IVA_RENGLONES` e `IVA_CABECERAS` (IVA de renglones menos IVA de descuentos). Con `P_SIMULAR = 1` devuelve
ese resumen y termina. Con 0, además ejecuta D1. Así la simulación y la ejecución real se comparan sin
interpretar nada.

**D3. Tabla `RESPALDOS_FIX_IVA_CRIPTAS`, una fila por fila tocada.** Columnas:
- `TABLA_ORIGEN VARCHAR(31)`, `COD_TALONARIO INTEGER`, `NRO_COMPROBANTE CHAR(15)`, `ORDEN INTEGER`
  (0 para la cabecera) y `FECHA_HORA_RESPALDO TIMESTAMP`. Las cinco forman la PK
  `PK_RESPALDOS_FIX_IVA_CRIPTAS`.
- Valores previos, todos `DECIMAL(18,3)` salvo `CONDICION_IMPUESTO VARCHAR(10)`: `NETO`, `NO_GRAVADO`,
  `EXENTO`, `IVA`, `IVA_DISCRIMINADO`, `IVA_NO_DISCRIMINADO`, `TOTAL`, `NETO_CALC` e `IVA_CALC`. Cada fila
  usa las columnas que aplican a su tabla y deja el resto en `NULL`. `TOTAL`, `NETO_CALC` e `IVA_CALC`
  son calculadas en origen: se respaldan solo como información para verificar, y el rollback no las
  restaura.

`FECHA_HORA_RESPALDO` se toma una vez al inicio (`CURRENT_TIMESTAMP`). Con eso, una ejecución posterior a
un rollback no choca con la PK y la cabecera se respalda una sola vez por ejecución (`NOT EXISTS` con esa
marca). Alternativa descartada: tres tablas de respaldo, una por tabla origen. Sería más tipado, pero
triplica el DDL para un respaldo de un solo uso.

**D4. Idempotencia por el propio filtro.** Solo se toman renglones con IVA distinto de 0. Uno corregido
queda con IVA 0 y no vuelve a entrar. No hace falta marca de "procesado".

**D5. Contrato y nombres.** `PROC_FIX_IVA_CRIPTAS_MIGRADAS` (29 caracteres) lo invoca directamente el
desarrollador, así que lleva `RESULTADO`/`MENSAJE_ERROR`. `fix` no está en el catálogo de prefijos de la
convención: se mantiene `PROC_` (público) y el verbo describe la operación puntual.
- Parámetros: `P_FECHA_HASTA DATE` y `P_SIMULAR SMALLINT`, validados con `IF`, sin `WHEN ... DO`. Un error
  de base deshace toda la invocación.
- Montos de salida en `DECIMAL(18,3)`.
- El tope de 2025-12-31 está fijo en el SP: no se puede extender a 2026 por parámetro.

**D6. Ejecución en tepic-prod por `firebird-clientes`.** Igual que en el change
`apt-tarea-5963-cruce-recupero-iva-mayor`, dentro de la excepción de recupero de IVA:
- Se ejecuta con `SELECT * FROM PROC_FIX_IVA_CRIPTAS_MIGRADAS(...)`, base `tepic-prod`, con ok puntual del
  desarrollador para cada script.
- El DDL lleva `change` para la auditoría. La ejecución del SP es DML y no lo necesita.

**D8. Solo facturas con saldo (decisión del desarrollador, 2026-11-23).** El renglón entra si
`COMPROBANTES.COD_CREDITO` apunta a un crédito que cumple todo esto:
- `CREDITOS.FECHA_BAJA IS NULL` y `CREDITOS.ANULADO = 0` (no dado de baja);
- `ESTADOS_DEUDAS.ACTIVA = 1` para su `COD_ESTADO_DEUDA` (la columna es `ACTIVA`). Hoy esto incluye 1
  ACTIVO y 2014 VIGENTE, y deja fuera 2011 CANCELADO y 2017 CONCLUIDO;
- `EXISTS` de una cuota con `CUOTAS.COD_CREDITO` igual, `ANULADO <> 1` y `FECHA_RENDICION IS NULL`.

Una factura sin crédito (contado) no tiene saldo y queda fuera. El criterio se evalúa en el momento de
ejecutar, igual en simulación y en ejecución real (D2). Alternativas descartadas:
- filtrar `COD_ESTADO_DEUDA = 1`: hoy dejaría 0 facturas, porque las 11 están en 2014 VIGENTE;
- exigir que ninguna cuota esté rendida: no refleja "tiene saldo".

**D7. Rollback.** `db-scripts/comprobantes/rollback/fix-iva-criptas-migradas-rollback.sql` tiene tres
`MERGE` (Firebird 3) desde `RESPALDOS_FIX_IVA_CRIPTAS`, filtrados por un `FECHA_HORA_RESPALDO` que se
completa al usarlo. Restauran solo columnas físicas: `NETO`, `NO_GRAVADO`, `EXENTO` e `IVA` en la cabecera;
`CONDICION_IMPUESTO`, `NETO`, `IVA_DISCRIMINADO` e `IVA_NO_DISCRIMINADO` en el renglón; `NETO`,
`NO_GRAVADO`, `EXENTO`, `IVA_DISCRIMINADO` e `IVA_NO_DISCRIMINADO` en el descuento. El SP y la tabla tienen su `DROP` en el
encabezado de sus scripts. El script sirve mientras la tabla exista. Después, la reversión es el volcado
de D9.

**D9. Objetos temporales (decisión del desarrollador, 2026-11-23).** `PROC_FIX_IVA_CRIPTAS_MIGRADAS` y
`RESPALDOS_FIX_IVA_CRIPTAS` son del change y no quedan en la base. Una vez validado el resultado (task
4.2), y con ok explícito del desarrollador:
1. Se vuelcan las filas de `RESPALDOS_FIX_IVA_CRIPTAS` (unas 30) a
   `db-scripts/comprobantes/rollback/fix-iva-criptas-migradas-respaldo-volcado.sql`, como `UPDATE` por
   clave primaria sobre `COMPROBANTES`, `DET_COMPROBANTES` y `DET_COMPROBANTES_DESCUENTOS`, con los
   valores previos de las columnas físicas (las mismas que D7). Se genera con un `SELECT` sobre la tabla
   y se versiona.
2. `DROP PROCEDURE PROC_FIX_IVA_CRIPTAS_MIGRADAS`, después `DROP TABLE RESPALDOS_FIX_IVA_CRIPTAS`, uno
   por `execute-query` en tepic-prod, con `change`.

No se suben al repositorio de migraciones, y `jkmate-archive` no los adopta. Como se crean y se borran
dentro del change, en DESARROLLO no hay nada que replicar. Alternativa descartada: conservarlos como
herramienta. Ya estaba fuera de los objetivos (Non-Goals) y dejaría en producción un SP que escribe
comprobantes.

## Risks / Trade-offs

- [Bloqueo puntual] Son unas 30 escrituras. Solo chocarían si alguien edita una de esas 11 facturas en
  el mismo momento. → Si un `UPDATE` choca, el error se propaga, se deshace todo y se reintenta. Conviene
  ejecutar fuera de horario, pero no es obligatorio.
- [Alcance móvil] Si un crédito termina de rendir sus cuotas o pasa a CANCELADO antes de ejecutar, sale del
  alcance. Lo contrario no pasa: un crédito no recupera cuotas sin rendir. → La simulación de 2.1 se
  compara contra la lista de 11 facturas del relevamiento. Si hay diferencias, se explican antes de 2.2.
- [Facturas sin saldo con IVA migrado] Siguen con el IVA mal grabado. Si se reimprimen o consultan, o si
  algún reporte de períodos pasados las lee, el IVA sigue apareciendo. 2 de ellas tuvieron cuotas rendidas
  en 2026 (IVA 27.408,828), así que todavía pesan en el recupero de IVA de esos meses. → Es una decisión
  del desarrollador. Se avisa a la contadora en la verificación.
- [Cambio visible en reportes de períodos ya presentados] El reporte de recupero de IVA de meses ya
  cerrados en 2026 da otro resultado al volver a correrlo. → Es el efecto buscado. Se avisa a la contadora
  en la verificación.
- [Descuento ligado a otro renglón] Hoy no existe ninguno (relevado). → Si apareciera, la cabecera
  igualmente cuadra, porque se resta solo el IVA de los descuentos ligados. La verificación posterior
  revisa `NETO + IVA = TOTAL` en todas las cabeceras tocadas.
- [`PROC_LIST_RECUPERO_IVA` prorratea contra la suma del detalle] Con los descuentos en 0 de `NETO_CALC`,
  el detalle sigue por encima del total, como en las facturas exentas nativas. Ya lo resuelve el
  prorrateo vigente (aplicado el 2026-11-21).

## Migration Plan

1. Aplicar en tepic-prod la tabla y el SP (ok del desarrollador sobre el grupo).
2. Simular (`P_SIMULAR = 1`) y comparar con el relevamiento.
3. Ejecutar (`03-...sql`, ok puntual) y verificar.
4. Revisar las 8 facturas de 2026 con la contadora.
5. Rollback si hace falta: el script de `rollback/` con el `FECHA_HORA_RESPALDO` de la ejecución.
6. Con el resultado validado: volcar el respaldo y borrar el SP y la tabla (D9).
