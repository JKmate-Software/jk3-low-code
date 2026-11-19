# Design

## Context

- `abm/movimientosfondos` (1002011621) se abre en un iframe modal desde otros formularios con `AbreDesdeOtroForm = true`. El llamador le pasa `movFondo.Total` y `SALDO_HABER` por la sesión `MOVIMIENTO_FONDO`. Al grabar desde un llamador, el movimiento queda en las tablas semi (`SEMI_MOVIMIENTOS_FONDOS` / `SEMI_DET_MOVIMIENTOS_FONDOS`), y el SP del llamador lo pasa a las tablas reales con `PROC_GRABAR_MOV_FONDOS_JK3`.
- `DatosValidosParaGrabar()` (`FORM_SCRIPTS`, líneas ~2603-2640) hoy exige `sumaDebe = sumaHaber` y rechaza solo `sumaDebe < Total` o `sumaHaber < Total`. Ese `<` lo introdujo la versión VCS 27893 (2026-03-30). La 27513 (2026-02-03) usaba `!==`.
- En `abm/imputyfacturacion`, `movFondo.Total = IMPUTYFACT.TOTAL = Σ CANCELA` de las cuotas seleccionadas en `GRILLACUOTAS`, que antes se persisten en `SEMI_PAGOS_MOSTRADOR` con `PROC_ACT_PAGO_CUOTA_SEMI`. `PROC_PROCESAR_PAGOS_YF` imputa por `SEMI_PAGOS_MOSTRADOR.CANCELA` y nunca mira el total del movimiento.
- `PROC_PROCESAR_PAGOS_YF` no usa el contrato `RESULTADO`/`MENSAJE_ERROR` estándar. Devuelve `RESULTADO` + `ERROR` en un dataset ancho, y el JS (`continuarMovimientoFondoGuardado`) hace `BSAlert(ERROR)` cuando `ERROR` no está vacío.
- `abm/movimientosfondosV2` (1126613965) no tiene el bloque de `movFondo.Total` y no se toca.

## Goals / Non-Goals

**Goals:**
- Igualdad exacta del total en el formulario compartido, para todos los llamadores.
- Una defensa en la base para el flujo de imputación y facturación que no dependa del JS.

**Non-Goals:**
- Validar en la base los movimientos de los otros 14 llamadores: cada uno tiene su propio SP de grabación y su propia noción de "importe esperado". Quedan cubiertos solo por el JS.
- Convertir un excedente en saldo a favor. La regla es rechazar, no absorber.
- Tocar `abm/movimientosfondosV2` ni el código de `abm/imputyfacturacion`.

## Decisions

### 1. JS: volver a `!==` y validar Debe y Haber contra el total

En `DatosValidosParaGrabar()` se reemplazan las dos comparaciones `<` por `!==` contra `totalEsperado`, ambas redondeadas a 2 decimales con `toFixed(2)` como hoy, y se mantiene el chequeo Debe = Haber. Orden de las validaciones: Debe contra total, Haber contra total, Debe contra Haber, para que el mensaje apunte al lado que falla. Las líneas reemplazadas se comentan con fecha y nombre del change, sin borrarlas (convención JK3). El comentario "permitir guardar aunque el saldo no sea 0" se reescribe para reflejar la regla.

*Alternativa descartada*: exceptuar a Promed con `existePrecompilador`. El desarrollador confirmó que la regla es sin excepción.

### 2. SP: validación al inicio de `PROC_PROCESAR_PAGOS_YF`, antes de cualquier escritura

Va como primer bloque de lógica, después de inicializar `PASO`/`ERROR` y de leer los precompiladores, y antes del `MERGE INTO SALDOS_A_FAVOR`, de `PROC_GRABAR_MOV_FONDOS_JK3` y de cualquier `UPDATE`/`INSERT`. Así un rechazo con `SUSPEND; EXIT;` no deja escrituras parciales. El SP no usa excepciones para cortar, y una salida tardía haría commit de lo ya escrito.

Condición: `:COD_MOVIMIENTO_FONDO IS NOT NULL`, existe `SEMI_MOVIMIENTOS_FONDOS` con ese código y no existe `PRJ_SANAGUS_TUC` en `TABLA_PRECOMPILADORES`. Cálculo:

- `IMPORTE_IMPUTAR = SUM(S.CANCELA)` de `SEMI_PAGOS_MOSTRADOR` con `SELECCION = 1` y `COD_TRANSACCION = :COD_TRANSACCION`.
- `TOTAL_DEBE_MOV = SUM(DEBE)` y `TOTAL_HABER_MOV = SUM(HABER)` de `SEMI_DET_MOVIMIENTOS_FONDOS`.
- Rechazo si `ABS(TOTAL_DEBE_MOV - IMPORTE_IMPUTAR) > 0.005` o `ABS(TOTAL_HABER_MOV - IMPORTE_IMPUTAR) > 0.005`, con `COALESCE(...,0)` en las tres sumas.
- Mensaje: `'El total del movimiento de fondos (Debe ' || debe || ' / Haber ' || haber || ') no coincide con el importe a imputar a las cuotas (' || importe || '). No se grabó el cobro.'`

Las variables nuevas se declaran `DECIMAL(18,3)`, el tipo de montos de la convención. `DEBE`/`HABER` son `NUMERIC(18,3)` y `CANCELA` es `NUMERIC(18,2)`.

*Por qué Σ CANCELA y no un parámetro nuevo*: es la validación más fuerte porque no depende de un valor que manda el cliente, y no cambia la firma de `PROC_PROCESAR_PAGOS_YF` ni del webservice `setProcesarPagosYF`. La eligió el desarrollador.

*Por qué no en `PROC_GRABAR_MOV_FONDOS_JK3`*: es genérico, lo comparten varios llamadores y no conoce el importe esperado.

*Por qué no extraer un `PRV_VAL_*`*: los privados señalizan con excepciones `EX_*`, que acá cortarían la transacción del webservice con un error genérico en lugar del `ERROR` legible que el JS ya muestra. La lógica es corta y se deja inline.

### 3. Excepciones de la validación del SP

- **Saldo a favor**: el JS llama con `COD_MOVIMIENTO_FONDO = COD_MOVIMIENTO_FONDO_A_FAVOR`, un movimiento ya grabado sin semi. Lo excluye la condición de existencia en `SEMI_MOVIMIENTOS_FONDOS`.
- **`PRJ_SANAGUS_TUC`**: con promoción, `movFondo.Total = TOTAL_PROMOCION` y el descuento de la promoción no se graba en `SEMI_PAGOS_MOSTRADOR`, así que Σ `CANCELA` no es el importe esperado. Se exceptúa por precompilador, siguiendo el patrón ya usado en el SP (`PRJ_NN`, `PRJ_PLENITUD`, `PRJ_PARQUES_DE_CHILE`). Confirmado por el desarrollador.

## Risks / Trade-offs

- [Llamadores que hoy cobran de más (Promed u otros) dejan de poder hacerlo] → Es la regla de negocio confirmada. Se documenta en el Impact del proposal con la lista de los 15 llamadores.
- [`SEMI_PAGOS_MOSTRADOR.CANCELA` podría no reflejar lo que el usuario ve en `GRILLACUOTAS` si `PROC_ACT_PAGO_CUOTA_SEMI` falla en silencio] → En ese caso el SP rechaza y el usuario ve el `ERROR` con los dos importes. Es preferible a imputar mal.
- [Tras el rechazo del SP, el movimiento queda en las tablas semi sin grabar] → Es el mismo estado que hoy cuando `PROC_GRABAR_MOV_FONDOS_JK3` devuelve error. Las semi se limpian en la próxima corrida y no afectan caja.
- [Retenciones u otras cuentas extra en el Debe] → Igual tienen que sumar al total: es la regla. Si un llamador las agrega fuera del total, lo rechaza el JS, no el SP.
- [Versión de `PROC_PROCESAR_PAGOS_YF` desactualizada al aplicar] → El script parte de `aplicados/20261117-pago-parcial-descuento-PROC_PROCESAR_PAGOS_YF.sql`, la última versión aplicada en DESARROLLO. La task de rollback extrae el DDL vigente y lo compara contra esa base antes de aplicar. Si difiere, se rehace el script sobre lo vigente.
- [Archivo con caracteres fuera de `ISO8859_1` aborta el DDL por `DDL_AUDITAR_DB`] → El script se guarda en UTF-8 sin caracteres fuera de latin-1 (verificado al generarlo). Los literales `'Imputación'` del cuerpo original se conservan.

## Migration Plan

1. Extraer el rollback de `PROC_PROCESAR_PAGOS_YF`.
2. Aplicar `db-scripts/imputyfacturacion/pendientes/proc-procesar-pagos-yf-valida-total-mov.sql` en DESARROLLO (`jkmate-apply`, con confirmación).
3. Editar `DatosValidosParaGrabar()` en `abm/movimientosfondos` y compilar.
4. Rollback: aplicar `rollback/proc-procesar-pagos-yf-valida-total-mov-rollback.sql` y restaurar la versión anterior del evento desde VCS.
