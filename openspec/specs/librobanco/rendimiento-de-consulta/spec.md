# rendimiento-de-consulta Specification

## Purpose

Define el comportamiento de rendimiento observable de la consulta del libro de bancos: el tiempo de respuesta debe escalar con el rango de fechas que pide el operador y no con la antigüedad del histórico de la cuenta, sin que eso altere ninguno de los datos devueltos.

## Requirements

### Requirement: El costo de la consulta escala con el rango de fechas pedido

El webservice `PROC_GET_LIBROBANCOS` SHALL acotar por `FECHA_DESDE_ENTRA` / `FECHA_HASTA_ENTRA` antes de materializar el detalle, de modo que el trabajo que realiza sea proporcional a la cantidad de movimientos comprendidos en el rango y no a la cantidad total de movimientos históricos de la cuenta.

Hoy el filtro se aplica afuera del procedure seleccionable (`FROM PROC_LIBRO_BANCOS(...) P WHERE P.FECHA BETWEEN :FECHA_DESDE_ENTRA AND :FECHA_HASTA_ENTRA`), y Firebird no puede empujar ese predicado hacia adentro: `PROC_LIBRO_BANCOS` se ejecuta completo y recién después se descartan las filas sobrantes.

#### Scenario: Un rango corto responde más rápido que un rango largo sobre la misma cuenta

- **WHEN** se invoca `PROC_GET_LIBROBANCOS` sobre la cuenta 200 con usuario 1000040, tipo de concepto 1, primero con el rango 2026-09-01 a 2026-09-22 y luego con el rango 2026-09-22 a 2026-09-22
- **THEN** la invocación del rango de un solo día responde en menos tiempo que la del rango de 22 días
- **AND** hoy ambas tardan lo mismo (26,3 s y 27,1 s respectivamente), que es precisamente el comportamiento que este requisito elimina

#### Scenario: Una consulta acotada responde por debajo del segundo

- **WHEN** se invoca `PROC_GET_LIBROBANCOS` con `COD_CUENTA_ENTRA = 200`, `COD_USUARIO_CAJA_ENTRA = 1000040`, `FECHA_DESDE_ENTRA = 2026-09-01`, `FECHA_HASTA_ENTRA = 2026-09-22` y `TIPO_CONCEPTO_ENTRA = 1`
- **THEN** la consulta responde en menos de 1 segundo

#### Scenario: Una cuenta con cuenta de cheques asociada queda fuera del objetivo de tiempo

- **WHEN** se consulta una cuenta con `CUENTAS_FONDOS.COD_CUENTA_FONDO` no nulo, que ejercita el segundo y el tercer bloque de `PROC_LIBRO_BANCOS`
- **THEN** el objetivo de menos de 1 segundo no aplica: esos bloques comparan dos columnas de fecha con un `OR` y quedan en scan completo de `MOVIMIENTOS_FONDOS` (6,9 s medidos), con lo cual la consulta se mantiene en el orden de 7-10 segundos
- **AND** el acotamiento por fecha que sí se les aplica garantiza que no emitan filas que antes no emitían, pero no que escalen con el rango
- **AND** esto queda como limitación conocida, documentada en `design.md` - Decisión 5; en esta base afecta a una sola cuenta, la 11334

### Requirement: El orden del detalle es determinista

`PROC_GET_LIBROBANCOS` SHALL ordenar el detalle por `FECHA` y, ante igualdad de `FECHA`, por `COD_MOVIMIENTO_FONDO`.

Es condición para que la columna `SALDO` del requisito siguiente sea reproducible: con `ORDER BY FECHA` a secas, las filas de un mismo día pueden salir en cualquier orden y el saldo corrido cambiaría entre dos corridas idénticas.

#### Scenario: Dos corridas idénticas devuelven el mismo saldo corrido

- **WHEN** se invoca `PROC_GET_LIBROBANCOS` dos veces seguidas con los mismos parámetros y sin altas concurrentes
- **THEN** ambas devuelven las filas en el mismo orden y con los mismos valores de `SALDO`

#### Scenario: Una cuenta con más historia no penaliza una consulta del mismo tamaño

- **WHEN** se consulta el mismo rango de fechas sobre dos cuentas con cantidades comparables de movimientos dentro de ese rango pero con volúmenes de histórico muy distintos
- **THEN** los tiempos de respuesta son del mismo orden de magnitud entre ambas cuentas

### Requirement: El procedure base se recorre una sola vez por consulta

`PROC_GET_LIBROBANCOS` SHALL obtener el saldo inicial y el detalle del período sin ejecutar `PROC_LIBRO_BANCOS` más de una vez por invocación.

Hoy lo ejecuta dos veces: una pasada completa para calcular `SALDOINICIAL` como `SUM(COALESCE(P.DEBE, 0) - COALESCE(P.HABER, 0))` sobre las filas con `P.FECHA <= :FECHA_DESDE_ENTRA`, y otra pasada completa para emitir el detalle. Ese solo hecho duplica el tiempo de respuesta.

#### Scenario: Una invocación del webservice dispara una sola pasada del procedure base

- **WHEN** se invoca `PROC_GET_LIBROBANCOS` con cualquier combinación válida de parámetros
- **THEN** `PROC_LIBRO_BANCOS` se recorre a lo sumo una vez durante esa invocación

#### Scenario: El saldo inicial es el saldo anterior al rango

- **WHEN** se invoca `PROC_GET_LIBROBANCOS` con los parámetros de prueba (cuenta 200, usuario 1000040, 2026-09-01 a 2026-09-22, tipo 1)
- **THEN** la columna `SALDOINICIAL` devuelve la suma de `DEBE - HABER` de los renglones de `DET_MOVIMIENTOS_FONDOS` de la cuenta anteriores a `FECHA_DESDE_ENTRA`, contando cada renglón exactamente una vez
- **AND** el control `txtsaldoinicial` del formulario `abm/LibroBanco` muestra ese valor

### Requirement: El contrato de datos del webservice no cambia

`PROC_GET_LIBROBANCOS` SHALL conservar su firma actual — los cinco parámetros de entrada `COD_CUENTA_ENTRA`, `COD_USUARIO_CAJA_ENTRA`, `FECHA_DESDE_ENTRA`, `FECHA_HASTA_ENTRA`, `TIPO_CONCEPTO_ENTRA` y sus 31 columnas de salida, en el mismo orden — y SHALL devolver para cualquier conjunto de parámetros las mismas filas, en el mismo orden, con los mismos valores en las 29 columnas distintas de `SALDO` y `SALDOINICIAL`.

Esto cubre en particular `DEBE`, `HABER`, `SALDO_MOV`, `FECHA`, `FECHA_MOV` y `CONCEP_MOVI`. Es relevante porque `FECHA` no siempre coincide con `MOVIMIENTOS_FONDOS.FECHA`: se reasigna a `CHEQUES.FECHA_COBRO` en las ramas de cheques y a `FECHA_MOV` cuando el tipo de comprobante es `Depósito`.

`SALDO` y `SALDOINICIAL` quedan expresamente fuera de esta garantía: cambian de valor por el requisito siguiente.

#### Scenario: Las 29 columnas restantes son idénticas en una cuenta sin cuenta de cheques asociada

- **WHEN** se compara la salida completa de `PROC_GET_LIBROBANCOS` antes y después del cambio para la cuenta 200 (que tiene `CUENTAS_FONDOS.COD_CUENTA_FONDO` en `NULL`) sobre un rango con movimientos
- **THEN** ambos conjuntos de filas son idénticos en cantidad, en orden y en cada columna salvo `SALDO` y `SALDOINICIAL`

#### Scenario: Las 29 columnas restantes son idénticas en una cuenta con cuenta de cheques asociada

- **WHEN** se compara la salida completa de `PROC_GET_LIBROBANCOS` antes y después del cambio para la cuenta 11334, única de la base con `CUENTAS_FONDOS.COD_CUENTA_FONDO` no nulo, que recorre el segundo y el tercer bloque de `PROC_LIBRO_BANCOS` vía `COD_CUENTA_CHEQUES = 11075`
- **THEN** ambos conjuntos de filas son idénticos en cantidad, en orden y en cada columna salvo `SALDO` y `SALDOINICIAL`
- **AND** queda asentado que esos dos bloques emiten 0 filas en esta base (la cuenta 11075 es `TIPO_CUENTA = 'Otras'` y el tercer bloque solo emite cuando es `'Bancos'`), así que la comparación cubre que el procedure no se rompe, no que la salida de esos bloques sea equivalente

#### Scenario: El reporte sigue emitiendo lo mismo salvo la columna de saldo

- **WHEN** se emite el reporte `CR_LibroBanco`, que consume `PROC_GET_LIBROBANCOS`, con los mismos parámetros antes y después del cambio
- **THEN** el reporte produce el mismo contenido salvo los importes de la columna de saldo, que reflejan el saldo corrido nuevo

### Requirement: La columna SALDO es un saldo corrido por fecha

`PROC_GET_LIBROBANCOS` SHALL emitir en `SALDO` el saldo acumulado del período: para la primera fila del resultado, `SALDOINICIAL + DEBE - HABER`; para cada fila siguiente, el `SALDO` de la fila anterior más `DEBE - HABER`. El acumulado SHALL calcularse sobre el resultado ya ordenado por `FECHA` y SHALL NO depender de ninguna fila fuera del rango consultado.

Antes de este cambio, `SALDO` venía acumulado desde adentro de `PROC_LIBRO_BANCOS`, cuyo `SELECT` base no tiene `ORDER BY`: el acumulado seguía el orden de lectura del índice `FK_DET_MOVIMIENTOS_FONDOS2` (aproximadamente orden de inserción) y el `ORDER BY FECHA` se aplicaba después, con los valores ya congelados. Sobre la cuenta 200 eso daba saltos entre -332.590.597,77, -26.118.130,06 y +1.341.315.401,94 dentro del mismo día 2026-09-01. La columna "Saldo" de `GRID_LIBRO_BANCO` mostraba esos valores tal cual, sin recálculo en `GRID_LIBRO_BANCO_ONPINTARCELDA`.

#### Scenario: El saldo de cada fila cierra contra el de la anterior

- **WHEN** se invoca `PROC_GET_LIBROBANCOS` sobre un rango con varios movimientos
- **THEN** para toda fila distinta de la primera, `SALDO` es igual al `SALDO` de la fila inmediatamente anterior más `DEBE` menos `HABER`
- **AND** para la primera fila, `SALDO` es igual a `SALDOINICIAL` más `DEBE` menos `HABER`

#### Scenario: El saldo del primer día no cuenta dos veces los movimientos de ese día

- **WHEN** se invoca `PROC_GET_LIBROBANCOS` con un `FECHA_DESDE_ENTRA` que tiene movimientos propios
- **THEN** `SALDOINICIAL` corresponde a los movimientos **anteriores** a `FECHA_DESDE_ENTRA` (corte `<`, no `<=`)
- **AND** los movimientos de `FECHA_DESDE_ENTRA` aparecen una sola vez, en el detalle

#### Scenario: El formulario no requiere cambios

- **WHEN** el operador usa el formulario `abm/LibroBanco` después del cambio
- **THEN** la función `ActualizarDatos()` del evento `FORM_SCRIPTS` sigue haciendo una única llamada `CallWebService("PROC_GET_LIBROBANCOS", datos)` con los mismos cinco parámetros
- **AND** la grilla `GRID_LIBRO_BANCO` se llena con las mismas columnas que antes
