## Context

Ver `proposal.md` - Why para la motivación. Lo que importa acá es la forma exacta del código actual, porque condiciona qué se puede y qué no se puede optimizar.

`PROC_GET_LIBROBANCOS` es un wrapper delgado sobre `PROC_LIBRO_BANCOS`:

```sql
FOR SELECT SUM(COALESCE(P.DEBE,0) - COALESCE(P.HABER,0))
    FROM PROC_LIBRO_BANCOS(:COD_CUENTA_ENTRA, :COD_USUARIO_CAJA_ENTRA) P
    WHERE P.FECHA <= :FECHA_DESDE_ENTRA
    INTO :SALDOINICIAL
DO
  IF (:TIPO_CONCEPTO_ENTRA = 1) THEN
    FOR SELECT ... FROM PROC_LIBRO_BANCOS(:COD_CUENTA_ENTRA, :COD_USUARIO_CAJA_ENTRA) P
        WHERE P.FECHA BETWEEN :FECHA_DESDE_ENTRA AND :FECHA_HASTA_ENTRA
        ORDER BY P.FECHA ...
  ELSE
    -- rama idéntica, solo cambia el literal CONCEP_MOVI de 1 a 2
```

Dos invocaciones completas del mismo procedure seleccionable. Ambas ramas del `IF` son el mismo `SELECT` salvo el literal `CONCEP_MOVI`.

`PROC_LIBRO_BANCOS(COD_CUENTA_INGRESO, COD_USUARIO_INGRESO)` no recibe fechas. Internamente tiene tres bloques:

1. Un `FOR SELECT` sobre `MOVIMIENTOS_FONDOS` + `DET_MOVIMIENTOS_FONDOS` + `CUENTAS_FONDOS_IMPUTABLES` filtrado por `DMF.COD_CUENTA = :COD_CUENTA_INGRESO`, con `SUSPEND` por fila y, para cuentas de tipo `Bancos`, un árbol de subconsultas por fila sobre `CHEQUES_MOVIMIENTOS` / `CHEQUES` / `DATOS_MONEDA()`.
2. Un bloque que solo corre si `CUENTAS_FONDOS.COD_CUENTA_FONDO` de la cuenta consultada no es nulo (variable `COD_CUENTA_CHEQUES`), que recorre los cheques de la cuenta de cheques asociada.
3. Un tercer `FOR` sobre la misma cuenta de cheques, también condicionado a `COD_CUENTA_CHEQUES`.

Mediciones sobre la cuenta 200 / usuario 1000040 (`analyze-query-performance`, 3 corridas cada una):

| Query | Tiempo |
|---|---|
| `PROC_GET_LIBROBANCOS(200, 1000040, '2026-09-01', '2026-09-22', 1)` | 26,3 s |
| Ídem con rango de un solo día (`2026-09-22` a `2026-09-22`) | 27,1 s |
| `PROC_LIBRO_BANCOS(200, 1000040)` completo | 13,4 s / 78.157 filas |
| Solo el `SELECT` base del bloque 1, sin el loop ni las subconsultas | 6,5 s |

Dos restricciones del código actual que condicionan todo el diseño, ambas verificadas con datos y no supuestas:

**(a) `FECHA` de salida no siempre es `MOVIMIENTOS_FONDOS.FECHA`.** El `SELECT` base la inicializa con `MF.FECHA`, pero después se reasigna a `CHEQUES.FECHA_COBRO` en las ramas de cheques y a `FECHA_MOV` cuando `TIPO_COMPROBANTE = 'Depósito'`. Medido sobre la cuenta 200: **188 de 78.158 filas (0,24%) salen con `FECHA <> FECHA_MOV`, con desvíos que van de -13 días a +3.080 días**. No es un caso marginal descartable ni algo que se cubra con un colchón de días alrededor del rango: ocho años de desvío máximo.

**(b) `SALDO` es acumulativo desde el origen del histórico, pero en orden de lectura, no por fecha.** Cada `SUSPEND` emite `saldo = :SALDO + :DEBE - :HABER` arrastrando lo anterior, así que el `SALDO` de una fila dentro del rango depende de todas las filas previas. Ahora bien — el `SELECT` base del bloque 1 **no tiene `ORDER BY`**: recorre por `FK_DET_MOVIMIENTOS_FONDOS2`, o sea aproximadamente orden de inserción. El `ORDER BY P.FECHA` recién aparece afuera, en `PROC_GET_LIBROBANCOS`, cuando el acumulado ya está calculado y congelado en cada fila.

Consecuencia, medida sobre la cuenta 200 en el rango de prueba y ordenada por fecha:

| COD_MOVIMIENTO_FONDO | FECHA | DEBE | HABER | SALDO |
|---|---|---|---|---|
| 896461 | 2026-09-01 | 0 | 11.780,00 | -332.590.597,77 |
| 897642 | 2026-09-01 | 0 | 6.650,04 | -26.118.130,06 |
| 897707 | 2026-09-01 | 0 | 6.000,00 | -332.947.787,77 |
| 899639 | 2026-09-01 | 8.586,07 | 0 | +1.341.315.401,94 |

La columna `SALDO` que hoy ve el operador en la grilla `GRID_LIBRO_BANCO` (columna "Saldo", `CONTROL_GRID_10080811_8`; el evento `GRID_LIBRO_BANCO_ONPINTARCELDA` es `return valor;`, no recalcula nada) salta entre -332 millones, -26 millones y +1.341 millones dentro del mismo día. **No es un saldo: es el acumulado de un recorrido en orden arbitrario.** Los ±cientos de millones vienen de las ramas de cheque, que emiten el mismo movimiento 2 y 3 veces revaluado por `COTIZACION`.

Esto no es un detalle de implementación: hace que "dataset idéntico incluida la columna `SALDO`" y "acotar por fecha adentro del procedure" sean mutuamente excluyentes, porque el `SALDO` de una fila del rango depende de ~78.000 filas previas en un orden que no es expresable en SQL. Ver Decisión 4.

Además, `CUENTAS_FONDOS.COD_CUENTA_FONDO` de la cuenta 200 es `NULL`, con lo cual los bloques 2 y 3 de `PROC_LIBRO_BANCOS` ni se ejecutan en las mediciones de arriba. Los 26 s son un piso, no un techo.

## Goals / Non-Goals

**Goals:**

- Que el trabajo de la consulta sea proporcional a los movimientos del rango, no al histórico completo de la cuenta.
- Mantener byte a byte el dataset devuelto **salvo `SALDO` y `SALDOINICIAL`**, que se redefinen deliberadamente (Decisión 4). El resto de las 29 columnas, la cantidad de filas y el orden no cambian.
- Mantener la firma de `PROC_GET_LIBROBANCOS` (5 parámetros de entrada, 31 columnas de salida) para no arrastrar al reporte `CR_LibroBanco` ni al JS del formulario.

**Non-Goals:**

- Reescribir `PROC_LIBRO_BANCOS` de cero, ni normalizar su lógica de valuación de cheques y cotizaciones.
- Renombrarlo a `PRV_LIBRO_BANCOS`, que es lo que le correspondería por `firebird-conventions` dado que su único invocador es otro SP. Es un cambio cosmético que agregaría riesgo sin aportar al objetivo.
- Unificar las dos ramas duplicadas del `IF (:TIPO_CONCEPTO_ENTRA = 1)` en `PROC_GET_LIBROBANCOS`, más allá de lo que salga naturalmente al tocar esa zona.
- Preservar el tiempo de respuesta de escenarios que hoy nadie usa (por ejemplo, pedir el histórico completo de una cuenta en una sola consulta): ese caso puede quedar igual o levemente peor.

## Decisions

### Decisión 1: separar el saldo inicial del recorrido del detalle

**Qué:** `SALDOINICIAL` deja de calcularse invocando `PROC_LIBRO_BANCOS` y pasa a una agregación set-based directa sobre `MOVIMIENTOS_FONDOS` / `DET_MOVIMIENTOS_FONDOS`, replicando los mismos filtros del bloque 1 (`DMF.COD_CUENTA`, exclusión de `Transferencia de fondos` y `Reversión de fondos`, `MF.COD_MOVIMIENTO_REVERTIDO IS NULL`) más los bloques 2 y 3 cuando la cuenta tiene `COD_CUENTA_FONDO`.

**Por qué:** es la mitad exacta del costo actual (26,3 s = 2 × 13,4 s) y es la parte del problema que no tiene ninguna sutileza: un `SUM` no necesita el loop fila por fila ni las subconsultas de cheques, porque los importes que suma ya salen del `SELECT` base. `firebird-conventions` pide explícitamente preferir set-based sobre cursores.

**Alternativa considerada:** acumular `SALDOINICIAL` en una variable durante la misma pasada del detalle, emitiéndolo en cada fila. Es más simple y garantiza por construcción que el saldo inicial y el detalle vean exactamente los mismos datos, pero obliga a seguir recorriendo todo el histórico hasta `FECHA_DESDE_ENTRA` — resuelve la duplicación pero no el escalado. Queda como fallback si la Decisión 2 resultara inviable: por sí sola ya baja de 26 s a ~13 s sin tocar ningún valor devuelto.

**El solapamiento existente sí se corrige (revisión 2026-09-22):** hoy `SALDOINICIAL` usa `P.FECHA <= :FECHA_DESDE_ENTRA` (inclusive) mientras el detalle usa `BETWEEN :FECHA_DESDE_ENTRA AND :FECHA_HASTA_ENTRA` (también inclusive). Los movimientos del propio día `FECHA_DESDE_ENTRA` se cuentan **en los dos lados** — sobre la cuenta 200 son 11 filas del 2026-09-01.

La versión original de este diseño decía no tocarlo, porque el criterio de aceptación era "el dataset no cambia". Con la Decisión 4 ese criterio cae para `SALDO`, y el solapamiento deja de ser invisible: si `SALDO` pasa a ser un saldo corrido de verdad, arrancar desde un `SALDOINICIAL` que ya incluye el primer día y después volver a sumar ese día en el detalle da un saldo visiblemente mal desde la primera fila. Decisión del desarrollador (2026-09-22): **la agregación usa `MF.FECHA < :FECHA_DESDE_ENTRA`**, o sea el saldo anterior al rango, que es lo que hace cualquier libro banco.

**Valor resultante.** Medido sobre la cuenta 200 con corte 2026-09-01:

| Cálculo | Valor |
|---|---|
| Hoy, recorriendo `PROC_LIBRO_BANCOS` (78.042 filas emitidas) | -20.792.176,69 |
| Set-based sobre `DET_MOVIMIENTOS_FONDOS` (74.732 renglones, cada uno una vez) | -20.793.049,51 |
| Diferencia | 872,82 (0,004%) |

Los ±cientos de millones de las ramas de cheque se cancelan casi enteros al sumar (26.534 + 2.027 + 3.825 emisiones extra contra 45.656 filas limpias); ese resto de 872,82 es lo que queda de la revaluación por `COTIZACION` y de las filas cuya `FECHA` emitida se reasignó a `FECHA_COBRO` y cruza el corte. El número set-based es el defendible: cada renglón de `DET_MOVIMIENTOS_FONDOS` contado exactamente una vez. Decisión del desarrollador (2026-09-22): se acepta la diferencia.

### Decisión 2: empujar el acotamiento de fecha al `SELECT` base, con predicado que cubra la fecha reasignada

**Qué:** agregar a `PROC_LIBRO_BANCOS` parámetros de fecha (`FECHA_DESDE_INGRESO` / `FECHA_HASTA_INGRESO`, nullables para preservar el comportamiento sin filtro) y aplicarlos en el `WHERE` de los tres bloques internos. El predicado no puede ser `MF.FECHA BETWEEN ...` a secas: tiene que ser la unión de los dos orígenes posibles de la columna `FECHA` de salida, es decir `MF.FECHA` en rango **OR** existe un cheque asociado al movimiento cuya `FECHA_COBRO` cae en rango.

**Por qué no alcanza con `MF.FECHA`:** por la restricción (a) del Context. 188 filas con desvío de hasta 3.080 días significa que filtrar solo por `MF.FECHA` perdería filas que hoy aparecen y traería filas que hoy no. Eso viola el requisito de dataset idéntico.

**Nullables y no obligatorios:** así `PROC_LIBRO_BANCOS` sigue sirviendo para el cálculo de saldo inicial de la Decisión 1 si se termina usando el fallback, y cualquier otro uso futuro sin acotar sigue funcionando. Su único consumidor actual es `PROC_GET_LIBROBANCOS`, así que el riesgo de cambiarle la firma es bajo.

**Consecuencia sobre `SALDO`:** al filtrar adentro, el acumulador arranca en cero dentro del rango. La versión original de este diseño resolvía eso pasándole a `PROC_LIBRO_BANCOS` una semilla `SALDO_INICIAL_INGRESO`, para que la columna siguiera dando los mismos valores. La Decisión 4 lo reemplaza por algo más simple y que además arregla la columna: **el acumulado se hace en `PROC_GET_LIBROBANCOS`, después del `ORDER BY P.FECHA`**. `PROC_LIBRO_BANCOS` no necesita entonces el parámetro de semilla — solo las dos fechas — y su columna `SALDO` queda ignorada por el wrapper.

**Alternativa considerada:** materializar el histórico en una tabla de apoyo o vista materializada actualizada por trigger, y consultar sobre eso. Resuelve el escalado de raíz y serviría también a otros consumidores, pero es un cambio de modelo de datos con su propia consistencia a mantener, muy por encima del alcance de este change. Descartada.

**Alternativa considerada:** dejar el filtro afuera y atacar solo el N+1 (bloque 1) convirtiendo las subconsultas por fila en `LEFT JOIN`. Bajaría de 13,4 s a algo cercano a los 6,5 s del `SELECT` base, pero el costo seguiría siendo proporcional al histórico: en dos años el problema vuelve. Sirve como optimización complementaria, no como solución.

### Decisión 3: el N+1 se ataca por reducción de iteraciones, no reescribiéndolo

**Qué:** no se reestructuran las subconsultas por fila del bloque 1 (el `SELECT MAX(COD_CHEQUE) FROM CHEQUES_MOVIMIENTOS` y el árbol de `FOR SELECT` sobre `CHEQUES` con `DATOS_MONEDA()`). Se dejan como están.

**Por qué:** con la Decisión 2 el loop pasa de 78.157 iteraciones a ~125 para el caso de prueba — tres órdenes de magnitud menos. El N+1 deja de ser un problema medible sin tocar la lógica más delicada del procedure, que es justamente la de valuación de cheques y cotizaciones. Reescribirla es donde vive casi todo el riesgo de romper importes, y el beneficio marginal después de la Decisión 2 es despreciable.

**Si después de implementar la Decisión 2 el objetivo de 1 s no se alcanza,** recién ahí se evalúa reescribir estas subconsultas como joins. No antes: sería optimizar a ciegas.

### Decisión 4: `SALDO` se redefine como saldo corrido por fecha, acumulado en el wrapper

**Agregada el 2026-09-22, durante la implementación.** Reemplaza la parte de las Decisiones 1 y 2 que hablaba de preservar `SALDO` byte a byte.

**Qué:** `PROC_GET_LIBROBANCOS` deja de emitir el `SALDO` que viene de `PROC_LIBRO_BANCOS` y lo calcula él mismo, acumulando sobre el resultado ya ordenado:

```
SALDO = :SALDOINICIAL;                    -- set-based, Decisión 1
FOR SELECT ... FROM PROC_LIBRO_BANCOS(:COD_CUENTA, :COD_USUARIO, :FECHA_DESDE, :FECHA_HASTA) P
    WHERE P.FECHA BETWEEN :FECHA_DESDE_ENTRA AND :FECHA_HASTA_ENTRA
    ORDER BY P.FECHA
DO BEGIN
  SALDO = :SALDO + COALESCE(:DEBE,0) - COALESCE(:HABER,0);
  SUSPEND;
END
```

**Por qué:** por la restricción (b) del Context, el `SALDO` actual es el acumulado de un recorrido en orden de inserción, no un saldo. Preservarlo byte a byte era preservar un valor roto, y encima era técnicamente imposible una vez que se acota adentro. Acumular después del `ORDER BY` da por construcción lo que el operador espera leer en la columna "Saldo", y no depende de ninguna fila fuera del rango.

**Efecto sobre el contrato:** la firma de `PROC_GET_LIBROBANCOS` no cambia (5 parámetros, 31 columnas, mismo orden). Cambian los **valores** de dos columnas: `SALDO` y `SALDOINICIAL`. Las otras 29, la cantidad de filas y el orden quedan idénticos. El reporte `CR_LibroBanco` no se rompe, pero va a mostrar otros importes en la columna de saldo — entra en los criterios de aceptación.

**Ventaja colateral:** `PROC_LIBRO_BANCOS` se simplifica. No hace falta `SALDO_INICIAL_INGRESO`; alcanza con `FECHA_DESDE_INGRESO` / `FECHA_HASTA_INGRESO` nullables.

**Alternativa considerada:** quedarse solo con la Decisión 1 (sacar la doble invocación) y no tocar `SALDO`. Baja de 26 s a ~13 s sin cambiar ningún valor, pero no alcanza el objetivo de <1 s y deja la columna rota. Descartada por el desarrollador el 2026-09-22.

### Decisión 5: los bloques 2 y 3 se acotan pero no se reescriben

**Agregada el 2026-09-22, durante la implementación.**

**Qué:** a los bloques 2 y 3 de `PROC_LIBRO_BANCOS` se les agrega el predicado de fecha como conjunción aditiva antes de su cláusula `PLAN`, sin tocar el `PLAN` forzado y sin reestructurarlos como `UNION ALL`. Eso garantiza que nunca emitan filas que antes no emitían, pero **no los hace escalar**: una consulta sobre una cuenta con `COD_CUENTA_FONDO` queda en el orden de 7-10 s.

**Por qué:** ahí la `FECHA` emitida sale de `CHEQUES.FECHA_COBRO` (bloque 2) o de `MF.FECHA` (bloque 3), así que el predicado necesita un `OR` entre dos columnas de fecha. Medido el 2026-09-22 sobre la cuenta de cheques 11075: **6,9 s incluso sacándole el `PLAN` forzado**, porque el `OR` deja el plan en `FK_MOVIMIENTOS_FONDOS05`, que es scan completo de `MOVIMIENTOS_FONDOS` (768.200 filas). Arreglarlo pide el mismo `UNION ALL` de dos ramas que el bloque 1.

No se hace en este change por la razón del riesgo: esos bloques **emiten 0 filas en esta base** (ver Risks), así que una reescritura no se puede validar contra datos — el riesgo se concentraría exactamente en el código que nadie puede verificar. Y el universo afectado es una sola cuenta de toda la base, la 11334, que ni siquiera es una cuenta bancaria (`TIPO_CUENTA = 'Otras'`, 2 movimientos).

**Consecuencia sobre el spec:** el requisito de <1 s se cumple para cuentas sin `COD_CUENTA_FONDO`, que hoy son todas menos una. Queda asentado como limitación conocida y candidato a change aparte, no como incumplimiento silencioso.

### Decisión 6: el `ORDER BY` del detalle lleva desempate

**Agregada el 2026-09-22, durante la implementación.**

**Qué:** el `FOR SELECT` del detalle pasa de `ORDER BY P.FECHA` a `ORDER BY P.FECHA, P.COD_MOVIMIENTO_FONDO`.

**Por qué:** con la Decisión 4 el `SALDO` de cada fila depende del orden de las filas anteriores. `ORDER BY P.FECHA` solo no es un orden total: las filas de un mismo día pueden salir en cualquier orden, y entonces el saldo corrido sería distinto entre dos corridas idénticas. El desempate lo vuelve determinista y reproducible, que es condición para poder verificarlo.

**Efecto observable:** cambia el orden de las filas dentro de un mismo día respecto de hoy. Hoy ese orden ya era arbitrario (lo fijaba el recorrido del índice), así que no había nada estable que preservar.

## Risks / Trade-offs

**El predicado de fecha con `OR` sobre cheques puede impedir el uso de índices y degradar el `SELECT` base** → El `WHERE` actual ya filtra por `DMF.COD_CUENTA` usando `FK_DET_MOVIMIENTOS_FONDOS2`, y existe `IDX_MOVIMIENTOS_FONDOS_FECHA` sobre `MF.FECHA`. Medir el `SELECT` base acotado con `analyze-query-performance` antes de dar la tarea por terminada; si el `OR` fuerza un natural scan, reformularlo como `UNION ALL` de las dos condiciones con `DISTINCT` sobre `COD_MOVIMIENTO_FONDO`.

**El dataset cambia sin que nadie lo note, sobre todo en el 0,24% de filas con fecha reasignada** → La comparación antes/después es obligatoria y sobre dos cuentas: una con `COD_CUENTA_FONDO` nulo (la 200) y otra con `COD_CUENTA_FONDO` cargado. Y no basta con comparar cantidad de filas: hay que comparar columna por columna. Con la Decisión 4, `SALDO` y `SALDOINICIAL` quedan **excluidas** de la comparación de igualdad (cambian a propósito) y se verifican por separado: que `SALDO` de cada fila sea exactamente el `SALDO` de la anterior más `DEBE - HABER`, y que la primera fila sea `SALDOINICIAL + DEBE - HABER`. Las otras 29 columnas sí tienen que dar diferencia vacía en los dos sentidos.

**No hay ninguna cuenta en la base que ejercite de verdad los bloques 2 y 3** → Verificado el 2026-09-22: la **única** cuenta con `CUENTAS_FONDOS.COD_CUENTA_FONDO` no nulo es la **11334**, que apunta a la 11075. Esos bloques se ejecutan (recorren las 125 filas de la 11075) pero **emiten 0 filas**, porque la 11075 es `TIPO_CUENTA = 'Otras'` y el bloque 3 solo hace `SUSPEND` cuando es `'Bancos'`. O sea: la equivalencia de salida de esos bloques no se puede validar contra datos en esta base. Mitigación: el acotamiento por fecha que se les agrega es una restricción puramente aditiva en el `WHERE` (nunca agrega filas), y la 11334 sirve igual como caso de regresión de que el procedure no se rompe. Dejarlo asentado explícitamente al cerrar el change.

**La comparación antes/después se hace contra una base viva y da falsos positivos** → Ya se observó: dos conteos del mismo rango con minutos de diferencia dieron 124 y 125 filas, y el total de la cuenta pasó de 78.157 a 78.158. Hay altas concurrentes. La comparación debe hacerse capturando el "antes" y el "después" lo más cerca posible en el tiempo, o mejor, volcando ambos resultados a tablas temporales dentro de una ventana sin operación.

**Cambiar la firma de `PROC_LIBRO_BANCOS` sin actualizar todos sus llamadores** → Verificado con `JKMT_DONDE_SE_USA` y con `RDB$DEPENDENCIES`: su único consumidor es `PROC_GET_LIBROBANCOS`. Los parámetros nuevos van nullables de todos modos.

**El reporte `CR_LibroBanco` se rompe** → Mientras la firma de `PROC_GET_LIBROBANCOS` no cambie (Goal explícito), el reporte no debería enterarse. Igual entra en los criterios de aceptación: emitirlo antes y después y comparar.

**El `ORDER BY P.FECHA` sobre el procedure sigue materializando y ordenando** → Con ~125 filas en vez de 78.157, ordenar deja de ser relevante. No se toca.

## Migration Plan

1. Escribir el script `CREATE OR ALTER PROCEDURE` de ambos procedures en `db-scripts/LibroBanco/pendientes/`. No se ejecuta nada contra la base sin confirmación explícita del desarrollador (`db-scripts/README.md`).
2. Antes de aplicar, capturar el dataset "antes" para los dos juegos de parámetros de prueba (cuenta con `COD_CUENTA_FONDO` nulo y cuenta con `COD_CUENTA_FONDO` cargado).
3. Aplicar el script tras la confirmación, y mover el archivo a `db-scripts/LibroBanco/aplicados/` con prefijo `AAAAMMDD-`.
4. Capturar el dataset "después" y compararlo columna por columna contra el "antes".
5. Medir con `analyze-query-performance` los mismos tres casos del Context.
6. Emitir `CR_LibroBanco` y comparar contra una emisión previa.

**Rollback:** el `CREATE OR ALTER` previo de ambos procedures, guardado antes de aplicar. Como no hay cambios de esquema de tablas ni migración de datos, volver atrás es re-aplicar el DDL anterior — sin pérdida de información.
