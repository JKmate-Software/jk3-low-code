## Why

La consulta del formulario `LibroBanco` (`abm/LibroBanco`, codProceso 1008010179) tarda unos 26 segundos, y ese tiempo no depende del rango de fechas que pide el operador: pedir 22 días tarda 26,3 s y pedir un solo día tarda 27,1 s. El filtro de fechas se aplica recién después de que `PROC_LIBRO_BANCOS` ya generó el histórico completo de la cuenta, y encima ese procedure se ejecuta dos veces por consulta.

Con los parámetros de prueba (cuenta 200, usuario 1000040, 2026-09-01 a 2026-09-22) se generan 78.157 filas — todo el histórico 2010-01-01 a 2026-12-01 — para devolver 124. El problema crece con la antigüedad de la cuenta, así que empeora solo con el paso del tiempo.

## What Changes

- `PROC_GET_LIBROBANCOS` deja de invocar `PROC_LIBRO_BANCOS` dos veces por consulta. Hoy hace una pasada completa para calcular `SALDOINICIAL` (`SUM(COALESCE(DEBE,0) - COALESCE(HABER,0))` sobre las filas con `FECHA <= FECHA_DESDE_ENTRA`) y otra para el detalle; los 26,3 s medidos son exactamente 2 × 13,4 s.
- El saldo inicial pasa a calcularse sin recorrer el procedure seleccionable: una agregación directa sobre `MOVIMIENTOS_FONDOS` / `DET_MOVIMIENTOS_FONDOS`, o bien acumulado dentro de la misma pasada del detalle.
- El filtro de fechas se empuja dentro de `PROC_LIBRO_BANCOS` en vez de aplicarse afuera con `WHERE P.FECHA BETWEEN ...`. Firebird no puede empujar un predicado dentro de un procedure seleccionable, así que mientras el filtro quede afuera el procedure se ejecuta entero sin importar el rango.
- Como consecuencia de lo anterior, se reduce drásticamente la cantidad de iteraciones del loop de `PROC_LIBRO_BANCOS` y con ellas el N+1 que hoy dispara un `SELECT MAX(COD_CHEQUE) FROM CHEQUES_MOVIMIENTOS` por cada una de las 78.157 filas, más 2-3 consultas adicionales y `DATOS_MONEDA()` cuando la fila tiene cheque.
- `SALDO` pasa a ser un saldo corrido por fecha de verdad, acumulado en `PROC_GET_LIBROBANCOS` después del `ORDER BY`. Hoy viene acumulado desde adentro de `PROC_LIBRO_BANCOS` **en orden de lectura del índice, no por fecha**, con lo cual la columna "Saldo" de la grilla salta entre -332 millones y +1.341 millones dentro del mismo día. Ver `design.md` - Decisión 4.
- El dataset devuelto no cambia salvo en dos columnas: mismas filas, mismo orden y mismos valores en las 29 columnas distintas de `SALDO` y `SALDOINICIAL`. Esas dos se redefinen a propósito (`SALDOINICIAL` pasa a ser set-based y con corte `<` en vez de `<=`, lo que sobre la cuenta 200 lo mueve 872,82 sobre 20,8 millones). La firma del webservice no cambia, así que ni el JS del formulario ni el reporte `CR_LibroBanco` requieren tocarse.

## Capabilities

### New Capabilities

- `librobanco/rendimiento-de-consulta`: el tiempo de respuesta de la consulta del libro de bancos debe escalar con el rango de fechas pedido y no con la antigüedad del histórico de la cuenta, sin alterar los datos devueltos.

### Modified Capabilities

<!-- Ninguna. Las capabilities existentes de librobanco (parametros-de-consulta,
     presentacion-de-importes, impresion-y-exportacion) describen qué cuentas se
     ofrecen, cómo se muestran los importes y qué acciones operan sobre la fila
     seleccionada. Ninguno de esos requisitos cambia: este change no toca el combo
     de cuentas, ni el formato de la grilla, ni las acciones sobre un registro. -->

## Impact

### Código / formulario afectado

- `JK3-ADA/Forms/1008010179-LibroBanco/` — el formulario en sí **no se modifica**. Su evento `FORM_SCRIPTS` (`eventos/1008010179-FORM_SCRIPTS.js`), función `ActualizarDatos()`, hace una única llamada síncrona `CallWebService("PROC_GET_LIBROBANCOS", datos)` y con el resultado llena `GRID_LIBRO_BANCO` y el control `txtsaldoinicial` desde `dsLibroBanco[0].SALDOINICIAL`. El cuello de botella es íntegramente de base de datos; el JS solo requeriría cambios si el diseño terminara alterando la firma del webservice, lo cual este change busca evitar.
- Webservice `PROC_GET_LIBROBANCOS` (tipo `DATASET_PROCEDURE`): sin cambios de parámetros ni de columnas de salida.

### Tools MCP para el cambio estructural

Ninguna. Este change no crea, modifica, mueve ni elimina controles ni columnas de grilla, así que no se invoca `crear_control` / `modificar_control` / `mover_control` / `eliminar_control` ni las tools `*_columna_grilla`. Tampoco hace falta `compilar_y_previsualizar`, porque no se regenera nada del formulario.

### Cambios de BD

Sí, hay cambios de esquema a nivel de código de procedures (no de tablas):

- `CREATE OR ALTER PROCEDURE PROC_GET_LIBROBANCOS` — se elimina la doble invocación y se recalcula `SALDOINICIAL`. Misma firma: mismos 5 parámetros de entrada y mismas 31 columnas de salida.
- `CREATE OR ALTER PROCEDURE PROC_LIBRO_BANCOS` — se le incorpora acotamiento por fecha. Si esto requiere sumar parámetros de entrada, el impacto queda contenido porque su único consumidor es `PROC_GET_LIBROBANCOS`.

No se crean ni alteran tablas, vistas, triggers ni índices. En particular **no hace falta ningún índice nuevo**: `FK_CHEQUES_MOVIMIENTOS2` sobre `CHEQUES_MOVIMIENTOS.COD_MOVIMIENTO_FONDO`, `FK_DET_MOVIMIENTOS_FONDOS2` sobre `DET_MOVIMIENTOS_FONDOS.COD_CUENTA`, `PK_MOVIMIENTOS_FONDOS` e `IDX_MOVIMIENTOS_FONDOS_FECHA` ya existen. El problema es volumen de iteraciones, no falta de índices.

Los scripts van a `db-scripts/LibroBanco/pendientes/<nombre>.sql` y **no se ejecutan** contra la base sin confirmación explícita del desarrollador (`db-scripts/README.md`).

Tablas y vistas leídas por los procedures involucrados: `MOVIMIENTOS_FONDOS`, `DET_MOVIMIENTOS_FONDOS`, `CHEQUES`, `CHEQUES_MOVIMIENTOS`, `CHEQUERAS`, `TIPOS_COMPROBANTES`, `TIPOS_COMPRO_USU_ASIG`, `TALONARIOS`, `CLIENTES`, `PROVEEDORES`, `USUARIOS`, `CUENTAS_FONDOS` y la vista `CUENTAS_FONDOS_IMPUTABLES` (que es simplemente `CUENTAS_FONDOS WHERE IMPUTABLE = 1` y no aporta costo).

### Dependencias nuevas a declarar en dependencias.json

Ninguna. `PROC_GET_LIBROBANCOS` ya está declarado en `JK3-ADA/Forms/1008010179-LibroBanco/dependencias/dependencias.json` y no se incorpora ningún webservice, browser ni reporte nuevo.

### Consumidores del objeto modificado (JKMT_DONDE_SE_USA)

Resultado de `SELECT * FROM JKMT_DONDE_SE_USA('PROC_GET_LIBROBANCOS', NULL, NULL, NULL)`:

| Consumidor | Vía | Riesgo |
|---|---|---|
| Formulario `abm/LibroBanco`, evento `FORM_SCRIPTS` | `CallWebService("PROC_GET_LIBROBANCOS")` | MEDIO |
| Reporte `CR_LibroBanco` | webservice `PROC_GET_LIBROBANCOS` | MEDIO |

Riesgo MEDIO en ambos casos porque el change cambia solo lógica interna manteniendo la misma firma (mismos parámetros, mismas columnas de resultado). **Si durante la implementación el diseño terminara cambiando la firma de `PROC_GET_LIBROBANCOS`, el riesgo sube a ALTO para los dos consumidores** y el reporte `CR_LibroBanco` pasa a requerir verificación explícita antes de dar el change por terminado.

`PROC_LIBRO_BANCOS` no tiene otro consumidor que `PROC_GET_LIBROBANCOS` (confirmado con `JKMT_DONDE_SE_USA` y con `RDB$DEPENDENCIES`), así que cambiarle la firma es de bajo riesgo.

### Fuera de alcance

- Rediseñar la lógica de negocio del libro de bancos: qué movimientos entran, cómo se valúan los cheques, el manejo de cotizaciones vía `DATOS_MONEDA()`.
- Cambiar el layout o los controles del formulario `abm/LibroBanco`.
- Optimizar otros formularios que consulten movimientos de fondos.
