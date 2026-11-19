## Context

- `BTNEXPORTAR_CLICK` (control `btnExportar`) llama al webservice `PROC_CUENTAS_X_COBRAR_PLENITUD`
  (111741674, `DATASET_SQL`, `SELECT * FROM PROC_CUENTAS_X_COBRAR_PLENITUD(...)`) y arma el Excel con
  `XLSX.utils.json_to_sheet(resultados)`: cada campo de resultado del procedure es una columna, con su
  nombre técnico como encabezado y en el orden de `RETURNS`.
- **Dos versiones del procedure**: en PLENITUD_TEST el fuente tiene 9879 caracteres (HASH
  171472975070649188); en DESARROLLO, 4577 (HASH 297155723202140260). La de Plenitud agrega la salida
  `COD_CONFIGURACION`, un bloque de movimientos de fondos con saldo a favor, otro de comprobantes con
  saldo a favor y otro de facturas de cuotas periódicas, y comenta los dos bloques de movimientos sin
  imputar. Copia de referencia: `docs/explorations/75098-PROC_CUENTAS_X_COBRAR_PLENITUD-plenitud.sql`.
- Todos los índices de los `PLAN` fijos y todas las columnas que usa la versión de Plenitud existen en
  DESARROLLO (verificado el 2026-11-16 contra `RDB$INDICES` y `RDB$RELATION_FIELDS`).
- `COMPROBANTES.OBSERVACIONES` es BLOB de texto; el más largo en PLENITUD_TEST tiene 558 caracteres.
  `MOVIMIENTOS_FONDOS` no tiene campo de observaciones.
- Los campos de salida se arrastran entre bloques del procedure (no se limpian entre un `FOR` y otro).

## Goals / Non-Goals

**Goals:**
- Un único fuente del procedure (el de Plenitud + `OBSERVACIONES`) que sirva igual en las dos bases.

**Non-Goals:**
- Renombrar el procedure a la convención `PROC_LIST_` ni agregarle el contrato
  `RESULTADO`/`MENSAJE_ERROR`: lo consume un webservice `DATASET_SQL` con `SELECT *` y cada campo nuevo
  se vuelve una columna del Excel del cliente.
- Usar `P_RESUMIDO`/`P_CON_EDADES` (no los usa ninguna de las dos versiones) y corregir
  `FECHA_CORTE_1` (ver Risks).
- Tocar los `PLAN` fijos, las condiciones o los cálculos existentes.

## Decisions

1. **Partir del fuente de Plenitud, no del de DESARROLLO.** El cambio se va a migrar a Plenitud: si se
   arma sobre DESARROLLO, al llegar a Plenitud pisaría los bloques de saldos a favor y cuotas
   periódicas. Aplicarlo en DESARROLLO deja a DESARROLLO alineado con Plenitud.
   *Alternativa descartada*: un script para DESARROLLO y otro distinto para Plenitud; duplica el
   mantenimiento y la migración sube un solo fuente.

2. **`OBSERVACIONES VARCHAR(1000)` al final de `RETURNS`.** Queda como última columna del Excel y no
   corre las existentes. `VARCHAR` en lugar de `BLOB SUB_TYPE 1` porque es un dato de salida para
   Excel, más simple de serializar por el webservice; 1000 da margen sobre el máximo actual (558).
   Conversión: `CAST(SUBSTRING(<blob> FROM 1 FOR 1000) AS VARCHAR(1000))`; el `SUBSTRING` evita el
   error de truncado de un `CAST` directo si aparece un texto más largo.

3. **Bloques con `GROUP BY` (crédito y cuotas periódicas): lookup en el `DO`.** Un
   `SELECT ... FROM COMPROBANTES WHERE COD_TALONARIO = :COD_TALONARIO AND NRO_COMPROBANTE =
   :NRO_COMPROBANTE INTO :OBSERVACIONES` dentro del `DO`, antes del `SUSPEND`, por PK. Es el mismo
   patrón de `FACT_PEND_COBRO` (Facturas Pendientes de Cobro).
   *Alternativa descartada*: agregar la expresión del `CAST` al `SELECT` y al `GROUP BY`; agranda la
   clave de agrupación y puede invalidar los `PLAN` fijos.

4. **Bloque de comprobantes con saldo a favor (sin `GROUP BY`): columna directa** en el `SELECT`,
   `CAST(SUBSTRING(M.OBSERVACIONES FROM 1 FOR 1000) AS VARCHAR(1000))`, en el `INTO`.

5. **Bloque de movimientos de fondos: `OBSERVACIONES = NULL` explícito** en el `DO`, antes del
   `SUSPEND`. Igual en todos los bloques: `OBSERVACIONES` se asigna siempre (lookup sin fila deja la
   variable como estaba, así que se pone en NULL antes del lookup) para no arrastrar el texto de otra
   fila.

6. **Encabezado de comentario** (`Nombre` / `Descripción` / `Última modificación`) al principio del
   cuerpo, por convención, solo con caracteres ISO-8859-1 (el trigger `DDL_AUDITAR_DB` aborta el DDL
   ante un carácter fuera de ese charset, incluso en comentarios).

## Risks / Trade-offs

- [El fuente de Plenitud cambia antes del pase] -> Antes de subir la migración, comparar `CHAR_LENGTH` y
  `HASH` de `RDB$PROCEDURE_SOURCE` en PLENITUD_TEST contra los registrados en Context; si difieren,
  rearmar el script sobre el fuente nuevo.
- [En DESARROLLO cambia la lógica, no solo la firma] -> Riesgo MEDIO para el único consumidor
  (`abm/cuentas_por_cobrar_plenitud`). Respaldo del DDL actual en `rollback/` para volver atrás.
- [Costo del lookup por fila] -> Acceso por PK de `COMPROBANTES`, una lectura por fila de los bloques
  agrupados; aceptable para un listado de cartera.
- [`FECHA_CORTE_1` sin asignar] -> Ya existe en Plenitud: su asignación quedó dentro de un bloque
  comentado, así que en el bloque de movimientos de fondos vale NULL y
  `COALESCE(MR.FECHA, :FECHA_CORTE_1) > :P_FECHA_CORTE` excluye los movimientos sin reversión. Se
  mantiene tal cual para no cambiar filas (requisito "El resto del Excel no cambia"); se informa al
  desarrollador para evaluarlo en otra tarea.

## Migration Plan

1. Respaldar el DDL actual de DESARROLLO en `rollback/`.
2. Aplicar el script en DESARROLLO (`jkmate-apply`, con confirmación) y verificar.
3. Al archivar, subir la migración con ClienteFlutterMigraciones (`jkmate-archive`); se aplica en
   Plenitud desde ahí.
4. Rollback en DESARROLLO: ejecutar el respaldo. En Plenitud, el rollback es su fuente actual
   (`docs/explorations/75098-PROC_CUENTAS_X_COBRAR_PLENITUD-plenitud.sql`, con `CREATE OR ALTER`).
