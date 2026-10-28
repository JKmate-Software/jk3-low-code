## Context

Motivación y alcance: ver `proposal.md`. Estado actual de `PROC_INDEXAR_MES` en DESARROLLO (extraído con
`extract_ddl`, 2026-10-27):

- Selectable, sin contrato `RESULTADO`/`MENSAJE_ERROR`: señaliza error con la columna `ERROR
  VARCHAR(100)`. Salidas `AJUSTE` y `SALDO_CUENTA_TOTAL` en `DOUBLE PRECISION`, `INDICE` en `FLOAT`.
- Por cada cuenta `DE_MOVIMIENTO = 1` con índice del mes: `AJUSTE = SALDO_CUENTA * INDICE` en `DOUBLE`,
  `SALDO_CUENTA_TOTAL = SALDO_CUENTA_TOTAL + AJUSTE`, y `IF (AJUSTE <> 0)` inserta en `DET_ASIENTOS`
  (`DEBE = AJUSTE` si `SALDO_CUENTA > 0`, si no `HABER = AJUSTE * -1`) o hace `SUSPEND` con `GRABA = 0`.
- Al final inserta la contrapartida en `COD_CUENTA_IMPUTA` con `SALDO_CUENTA_TOTAL` (HABER si es
  positivo, DEBE con signo invertido si es negativo).
- `DET_ASIENTOS.DEBE`/`HABER` usan el dominio `T_MONEDA`: `NUMERIC(18,2)` en DESARROLLO; en la base del
  caso real (Casanovas Gisbert) son de escala 3, por eso ahí quedaban 3 decimales. En ambos casos cada
  renglón y el total se convierten por separado al grabar, y la suma de los renglones convertidos puede
  no coincidir con el total convertido.

## Goals / Non-Goals

**Goals:**
- Importes redondeados a 2 decimales en un único punto del cálculo y reutilizados para acumular, grabar y
  devolver, de modo que el resultado no dependa de la escala de `T_MONEDA` de cada base.

**Non-Goals:**
- Corregir el coeficiente cuando falta el índice del mes siguiente (`SELECT ... INTO` sin filas deja
  `INDICE_MES_PROX = 0` en vez de `NULL` y el ajuste da -100% del saldo; detectado en el change
  `amo-correcion-monetaria-abrir-imprimir-asiento`). Es un bug real pero cambia el cálculo del
  coeficiente, fuera del alcance de la tarea #6429.
- Tratamiento del signo con coeficiente negativo, ni la elección de `COD_CUENTA_IMPUTA` cuando hay varios
  índices con distinta cuenta imputa (hoy queda la del último índice recorrido en el `FOR`).
- Adoptar el contrato `RESULTADO`/`MENSAJE_ERROR`.

## Decisions

1. **Variables locales `DECIMAL(18,3)` para el ajuste y el total, con `ROUND(..., 2)`.**
   `AJUSTE_RED = ROUND(CAST(SALDO_CUENTA AS DOUBLE PRECISION) * CAST(INDICE AS DOUBLE PRECISION), 2)`
   asignado a una variable `DECIMAL(18,3)`, y `TOTAL_RED = TOTAL_RED + AJUSTE_RED` también en
   `DECIMAL(18,3)`. Los `INSERT` usan `AJUSTE_RED`/`TOTAL_RED`, y las salidas `AJUSTE` y
   `SALDO_CUENTA_TOTAL` se cargan desde ellas antes de cada `SUSPEND`.
   - Por qué decimal y no `DOUBLE` + `ROUND`: la suma de `DOUBLE` ya redondeados puede arrastrar ruido
     binario (p. ej. 0,30000000000000004); con aritmética decimal la suma es exacta y la contrapartida es
     exactamente la suma de los renglones.
   - Por qué escala 3: es el tipo de montos de la convención (`DECIMAL(18,3)`) y es compatible con bases
     cuyo `T_MONEDA` tiene escala 2 o 3; el valor siempre queda con el tercer decimal en 0.
   - `ROUND` de Firebird redondea la mitad alejándose de cero, así `ROUND(-x, 2) = -ROUND(x, 2)` y el
     `HABER = AJUSTE_RED * -1` no introduce asimetrías.
2. **Misma firma.** No se agregan ni quitan parámetros ni columnas, ni cambian sus tipos: los consumidores
   (`Indexar_Mes`, `Insertar_Indexar_Mes` en `abm/correcion_monetaria` y `abm/no_usar_ajustes_monetarios`)
   no se tocan. Alternativa descartada: pasar `AJUSTE`/`SALDO_CUENTA_TOTAL` a `DECIMAL` en la salida
   (cambio de tipo de un campo existente → riesgo ALTO, sin beneficio: el valor ya sale redondeado).
3. **El filtro `IF (AJUSTE <> 0)` pasa a evaluar el ajuste redondeado.** Un ajuste menor a 0,005 ya no
   genera un renglón de importe 0,00 y no incrementa `ITEM`; el total se mantiene consistente porque se
   acumula lo mismo que se graba (0).
4. **Leyendas sin cambios.** `'COEF. R.E.I. ' || INDICE` sigue concatenando el coeficiente `FLOAT`: no es
   un importe y está fuera del alcance.
5. **Encabezado de comentario** (`Nombre` / `Descripción` / `Última modificación`) por convención; no
   altera el comportamiento.
6. **Respaldo con `extract_ddl`.** El rollback se arma con el DDL que devuelve `extract_ddl` de
   `jk3-DESARROLLO` (mismo criterio que rollbacks previos: `isql -x` pide la password en línea de
   comandos). El cuerpo es solo ASCII, así que no depende del charset de ejecución.

## Risks / Trade-offs

- [La versión del cliente puede diferir de la de DESARROLLO] → la tarea pide comparar antes de publicar;
  queda como paso de publicación fuera de este change (los scripts de `db-scripts/` no se aplican en
  clientes).
- [En DESARROLLO hay una sola cuenta indexada con saldo y el saldo actual es 0, así que el desbalance no
  se reproduce con los datos existentes] → fixture en `datos-prueba/` con dos cuentas indexadas (1659,
  índice 4; 1073742143, índice 3) y saldos elegidos para que el cálculo actual desbalancee por 0,01.
- [Probar con `GRABA = 1` genera un asiento real en DESARROLLO] → el fixture trae su limpieza (borra el
  asiento de prueba y el asiento R.E.I. generado para 9/2024); la vista previa (`GRABA = 0`) no escribe y
  se usa para la comparación antes/después.
- [El pendiente `borrar-asiento-ajuste-prueba-96650.sql` de otro change cambia el saldo de 1659 si se
  aplica antes] → la verificación no depende de importes fijos: compara la vista previa anterior y nueva
  sobre los mismos datos y valida 2 decimales y balance.

## Migration Plan

1. Respaldo del SP actual en `rollback/`.
2. `CREATE OR ALTER PROCEDURE PROC_INDEXAR_MES` en DESARROLLO (vía `jkmate-apply`, con confirmación).
3. Rollback: ejecutar `rollback/20261027-proc-indexar-mes-redondeo-2-decimales-rollback.sql`. No hay migración de
  datos: los asientos ya generados no se tocan.
