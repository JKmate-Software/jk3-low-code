# Design

## Context

Ver proposal.md (Why). Estado en tepic-prod, relevado el 2026-12-03 (solo lectura):

- **Universo.** Las NC de reemplazo vigentes de las dos tablas de traza:
  - `TEPIC_NCDOBLES_REHACER` (#6957): NC vigente =
    `COALESCE(NRO_REEMPLAZO_REEMPLAZO, NULLIF(NRO_COMPROBANTE_NUEVO, ''))`, con
    `CAST(COD_TALONARIO AS INTEGER)` (la columna es `VARCHAR`). Son 1.787, todas con `ANULADO = 0`. Es el mismo
    criterio de universo que la #6957 y la #7013.
  - `TEPIC_NCDESC_REHACER` (#6979): `NRO_COMPROBANTE_NUEVO` con `ESTADO = 'OK'`. Son 1.782, todas
    `SUSTITUCION`.
  - Las dos tablas no se solapan (0 NC en común).
- **Asiento.** En las 3.569 NC, el `ASIENTOS_MODULOS` de la NC vigente apunta al mismo
  `COD_ASIENTO_CONTABLE` que guarda la traza. Hay un único asiento de módulo por NC.
- **Timbrado.** Las 3.569 están en `TIMBRADOS_XML_WS` con UUID. El XML no se modifica.
- **Triggers de `COMPROBANTES`.** `TR_COMPROBANTES_UPD` solo completa `FECHA_HORA_CARGA` si es nula.
  `TR_COMPROBANTES_AU` solo actúa cuando `ANULADO` pasa a 1. Ninguno reacciona a la fecha.
- **Rendimiento en tepic-prod.** Los `EXISTS` correlacionados son lentísimos: se usan joins y una tabla
  intermedia con PK.

## Goals / Non-Goals

**Goals:**
- `FECHA` = `FECHA_CONTABLE` = `ASIENTOS.FECHA` en cada NC del universo.
- Rollback exacto con la fecha anterior de cada NC.

**Non-Goals:**
- Que la fecha del sistema coincida con la del CFDI (decisión del desarrollador, ver proposal).
- Revisar otras NC fuera de las dos trazas.

## Decisions

**D1. Fecha destino: `ASIENTOS.FECHA` del asiento contable, no la del asiento de módulo ni `FECHA_CONTABLE`.**
- Es la fecha del mayor, con la que la #7013 armó los períodos de ajuste.
- `FECHA_CONTABLE` no sirve como fuente: en 331 NC de la #6957 no coincide con el asiento.
- El asiento de módulo de las NC sustituidas conserva la fecha de la original, que debería ser la misma. El
  control C2 de 2.2 lo revisa y, si difiere, se informa sin cambiar nada.

**D2. Respaldo en una tabla con PK y update por `MERGE`.**
- `TMP_FNC_FECHA_BKP` (PK `COD_TALONARIO`, `NRO_COMPROBANTE`) guarda:
  - `ORIGEN` (`T6957` / `T6979`);
  - `FECHA_ANT` y `FECHA_CONTABLE_ANT`;
  - `COD_ASIENTO_CONTABLE` y `FECHA_ASIENTO`;
  - `APLICADO` (0/1) y `FECHA_PROCESO`.
- Se carga con dos `INSERT ... SELECT` con joins, uno por origen. La PK rechaza una NC repetida.
- El cambio es un `MERGE INTO COMPROBANTES USING TMP_FNC_FECHA_BKP` por PK, filtrado por `ORIGEN` y por mes
  del asiento si hace falta partirlo. Luego `APLICADO = 1` con el mismo filtro.
- **Alternativa descartada:** `UPDATE COMPROBANTES ... WHERE EXISTS (...)` sobre las trazas. Es lento en
  tepic-prod y no deja respaldo.
- **Alternativa descartada:** un SP. Son tres sentencias; no hace falta lógica por fila.

**D3. Rollback: el mismo `MERGE` con `FECHA_ANT` / `FECHA_CONTABLE_ANT`.** Está en el paso 99 del script. La
tabla queda hasta que el desarrollador da por buena la corrección y se borra con la limpieza de
`apt-limpieza-fin-excepcion-tepic-prod`.

**D4. Ejecución.** `firebird-clientes`, `base: "tepic-prod"`, una sentencia por llamada, con el parámetro
`change` en las que escriben. El DDL y cada `MERGE` llevan ok explícito del desarrollador. Si `validateSql`
rechaza una sentencia, no se reescribe: la corre el desarrollador a mano y confirma.

## Risks / Trade-offs

- **[La fecha del sistema y la del CFDI difieren]** → aceptado por el desarrollador. Queda anotado en la
  tarea y en el mensaje al cliente.
- **[Reportes ya declarados por período (ISR, DIOT, libro de ventas) cambian]** → las NC salen de noviembre y
  entran en enero a noviembre. Antes de aplicar se entrega el conteo y el total por mes (consulta R1), para
  que la contadora sepa qué períodos se mueven.
- **[La excepción de escritura en tepic-prod de #6957/#6979 venció alrededor del 2026-12-01]** → task 1.1
  pide el ok puntual para este change antes de escribir.
- **[Una NC sin asiento o con un asiento de fecha nula]** → hoy no hay ninguna. El `INSERT` usa `JOIN` con
  `ASIENTOS`, así que esa NC quedaría afuera. El control C1 compara las cantidades con las trazas.

## Migration Plan

Ok de la excepción → DDL de respaldo → carga del respaldo y R1 → ok sobre R1 → `MERGE` por origen → controles
C1–C3. Rollback: paso 99 (D3).
