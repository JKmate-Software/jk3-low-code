## Context

`GRILLA_CARATULA` (SELGRID 111121374) se llena en `FORM_SCRIPTS.CargarGrilla()`, que llama al webservice `PROC_GET_CARTOLAS_X_CONCILIA` (111121173, `DATASET_PROCEDURE`, `SELECT * FROM PROC_GET_CARTOLAS_X_CONCILIA(@COD_CONCILIACION_ENTRA)`) y vuelca el resultado con `FuncionesGrillas.llenarGrilla`. Los procedures que nombra la tarea (`PROC_GET_MOVIMIENTOS_CARTOLAS`, `PROC_MODIFICAR_CARTOLA_BANCO`) no intervienen en esta grilla.

El SP lee `CARTOLAS_BANCOS` pero no devuelve `SALDO` (`NUMERIC(18,3)`) ni `GLOSA` (`VARCHAR(20)`). La grilla ya tiene una columna `GLOSA` (`CONTROL_GRID_111121374_14`, POSICION 13) que hoy sale vacía. `CargarGrilla()` formatea DEBE/HABER con `formatearNumeroinicio` y esas columnas no tienen clase; ver proposal.md, Fuera de alcance.

`CARTOLAS_BANCOS` no tiene filas en DESARROLLO.

Borrado (agregado al alcance tras la verificación; ver proposal.md, Why):
- `EliminarCartolaBanco` (`FORM_SCRIPTS`) llama con `CallWebService` al webservice `PROC_ELIMINAR_CARTOLA_BANCO` (111121192, `SELECT * FROM PROC_ELIMINAR_CARTOLA_BANCO(@COD_CARTOLA_BANCO)`). El SP hace `DELETE` y asigna `RESULTADO = 1`, pero no tiene `SUSPEND`, así que Firebird rechaza el `SELECT`.
- `CONTROL_FORM_11239854_CLICK` llama al webservice `PROC_ELIMINAR_CARTOLA_BANCOS` (112391093, `SELECT * FROM PROC_ELIMINAR_CARTOLA_BANCOS(@COD_CONCILIACION_BANCARIA)`), pero el procedure no existe. Ninguno de los dos callbacks lee el resultado, y el error se muestra con `alert`.
- Dos tablas apuntan a `CARTOLAS_BANCOS` con FK: `CARTOLAS_BANCOS_DET_CONCILIA` (`FK_CARTOLAS_BANCOS_DET_CONC2`, `RESTRICT`) y `CARTOLAS_BANCOS_ARCHIVOS` (`FK_CARTOLAS_BANCOS_ARCHIVOS2`, `NO ACTION`). Ninguna de las dos tiene triggers de usuario.

## Goals / Non-Goals

**Goals:**
- Que SALDO y GLOSA lleguen a la grilla sin tocar el JS de `CargarGrilla()`.
- Que Borrar y Eliminar Todo funcionen y expliquen por qué no borran, en vez de fallar con un error de Firebird.

**Non-Goals:**
- Agregar el contrato `RESULTADO`/`MENSAJE_ERROR` a `PROC_GET_CARTOLAS_X_CONCILIA`: es una consulta de dataset y sumarlo cambiaría lo que recibe `CargarGrilla()`.
- Reemplazar los `alert(error)` fuera de los dos callbacks de borrado (p. ej. el de `CargarGrilla()`).
- Linkear `PROC_GET_CARTOLAS_X_CONCILIA` en `dependencias/dependencias.json` (falta hoy; va aparte, con confirmación).

## Decisions

**1. Agregar las salidas al SP existente, al final de `RETURNS`.**
`SALDO NUMERIC(18,3)` y `GLOSA VARCHAR(20)`, con el mismo tipo que las columnas de `CARTOLAS_BANCOS` (igual que `DEBE`/`HABER`), después de `NRO_CARTOLA`. Al agregarlas al final, el orden de los campos actuales no cambia. El webservice usa `SELECT *`, así que no hace falta tocar el webservice ni sus parámetros.
Alternativa descartada: un SP nuevo para la grilla. Duplicaría la consulta sin ganar nada, porque el único consumidor es este formulario (`JKMT_DONDE_SE_USA`).
Se agrega el encabezado `Nombre` / `Descripción` / `Última modificación` que pide `firebird-conventions` y que el SP no tiene.

**2. Formato con la clase `jk_Numero` en la columna, sin JS.**
La columna SALDO se crea con `CLASE: "jk_Numero"` (GRID-02). `FuncionesGrillas` formatea con los decimales configurados (`D_CANT_DECIMALES`) y `apiJKMT.js` alinea `.jk_Numero` a la derecha, lo que cumple el criterio de aceptación sin agregar `formatearNumeroinicio` (EVT-01). `GRILLA_CARATULA_ONPINTARCELDA` solo transforma `FECHA` y termina en `return valor;`, así que SALDO pasa sin cambios.
Alternativa descartada: formatear SALDO en `CargarGrilla()` igual que DEBE/HABER. Contradice EVT-01 y fija el separador decimal.
Consecuencia aceptada: SALDO (con `jk_Numero`) y DEBE/HABER (formateados por JS) pueden verse con formato distinto según la configuración del cliente. Unificarlos es la deuda señalada en proposal.md.

**3. Posición: después de Haber, corriendo la POSICION de las columnas siguientes.**
`agregar_columna_grilla` crea la columna con el próximo `ORDEN` libre (15). Se le asigna `POSICION: 4` y se suma 1 a la `POSICION` de Concepto (4→5), Estado (5→6), Cuenta Corriente (6→7), Tipo Movimiento (7→8), Serial (8→9), Nro. Folio (9→10), Cód. Mov. Banco (10→11), Permite Editar (11→12), N° Cartola (12→13) y Glosa (13→14). Acción queda en 0.
El `ORDEN` de cada columna no se toca, porque identifica la columna. El evento de columna `GRILLA_CARATULA_ONPINTARCELDA` de Cuenta Corriente está atado a `ORDEN 6`, así que sigue en esa columna aunque cambie su POSICION.
Para que dos columnas no queden con la misma POSICION durante la operación, se renumera de atrás hacia adelante (Glosa primero) y se crea SALDO al final.

**4. Datos de prueba propios.**
Un script idempotente en `db-scripts/ModificarCartola/datos-prueba/` carga, sobre la conciliación abierta 719, tres cartolas: con SALDO y GLOSA, con SALDO en `NULL` y con valores decimales. Para el borrado suma dos casos más:
- **Conciliación 719:** la cartola 990000004, conciliada con un vínculo en `CARTOLAS_BANCOS_DET_CONCILIA` contra un `DET_CONCILIACIONES_BANCARIAS` de prueba (ORDEN 990000001).
- **Conciliación 689** (abierta, misma cuenta): la cartola 990000005, vinculada en `CARTOLAS_BANCOS_ARCHIVOS` a un `ARCHIVO_RAPIPAGO_PROCESADO` de prueba (990000001).

Con eso, Eliminar Todo sobre 719 tiene que borrar (y deshacer el vínculo de 990000004), y sobre 689 tiene que bloquearse.

**5. Los dos SP de borrado: selectables, con `RESULTADO`/`MENSAJE_ERROR`.**
Los webservices son `DATASET_PROCEDURE` con `SELECT *`, así que los SP necesitan `SUSPEND`. Los dos devuelven `RESULTADO SMALLINT` (1/0) y `MENSAJE_ERROR VARCHAR(500)`, que es el contrato de `firebird-conventions` para un SP que la app invoca directo. Los parámetros mantienen el nombre que tienen registrado los webservices (`COD_CARTOLA_BANCO`, `COD_CONCILIACION_BANCARIA`), así que los webservices no se tocan.
Alternativa descartada: cambiar el tipo de los webservices a uno no-dataset. No hay un tipo documentado para eso (`jk3-javascript-conventions`), y el resto del sistema usa SP selectables.

**6. Validar en el SP antes de borrar.**
Respeta BD-01: la lógica va en la base.
- `PROC_ELIMINAR_CARTOLA_BANCO` primero chequea `CARTOLAS_BANCOS_DET_CONCILIA` y después `CARTOLAS_BANCOS_ARCHIVOS`. Si alguna tiene fila, devuelve 0 con el mensaje que corresponda y no borra. El chequeo de conciliación cubre cualquier conciliación, no solo la elegida, porque la FK aplica igual.
- `PROC_ELIMINAR_CARTOLA_BANCOS` valida que llegue la conciliación y cuenta las cartolas vinculadas a archivos. Si hay alguna, devuelve 0 sin borrar nada. Si no, borra los vínculos de `CARTOLAS_BANCOS_DET_CONCILIA` de esas cartolas y después las cartolas.

Todo corre en la transacción de la llamada al webservice: o se borra todo o nada.
Alternativa descartada: dejar que la FK falle y mostrar el error de Firebird. El mensaje es técnico, y en Eliminar Todo el usuario no sabría qué cartola lo bloqueó.

**7. JS: `WebserviceJKMT.Ejecutar` + `BSAlert`, sin otra lógica.**
`EliminarCartolaBanco` reemplaza `CallWebService` por `WebserviceJKMT.Ejecutar` (la forma estándar). Los dos callbacks hacen lo mismo:
- `RESULTADO` 1: recargan con `CargarGrilla()`.
- `RESULTADO` 0 o respuesta vacía: muestran `MENSAJE_ERROR` con `BSAlert(..., "error")`.
- Error del webservice: `BSAlert` en lugar de `alert`.

La línea de `CallWebService` que se reemplaza queda comentada con fecha y número de tarea (convención "no borrar código, comentarlo").

## Risks / Trade-offs

- [`JKMT_DONDE_SE_USA` busca por texto y solo ve la última versión de cada evento] → El único consumidor encontrado es `abm/ModificarCartola`. El cambio solo agrega campos de resultado (riesgo BAJO), así que un consumidor no detectado que lea los campos por nombre no se rompe.
- [El `CREATE OR ALTER` pisa el cuerpo actual] → Antes de aplicarlo se extrae el respaldo a `rollback/`.
- [Los datos de prueba dependen de la conciliación abierta 719 (cuenta 1073741825) de DESARROLLO] → Si se cierra o se borra, en el script se cambia por otra conciliación abierta. Las cartolas usan `COD_CARTOLA_BANCO` fijos (990000001-3) y `UPDATE OR INSERT`, así que el script se puede volver a correr.
- [`PROC_ELIMINAR_CARTOLA_BANCOS` puede existir en la base de Ramon Oviedo con otra lógica: no se pudo verificar, porque `firebird-clientes` estaba desconectado] → Se crea igual en DESARROLLO, por decisión del desarrollador. Antes de desplegar, comparar contra la base del cliente.
- [Eliminar Todo deshace la conciliación de las cartolas de la conciliación elegida (borra sus filas de `CARTOLAS_BANCOS_DET_CONCILIA`)] → Es lo que anuncia la confirmación del botón ("eliminar todas las cartolas importadas y conciliadas"). Los movimientos de `DET_CONCILIACIONES_BANCARIAS` no se tocan.
- [Observación fuera de alcance: en el SP, `PERMITE_EDITAR` no se reinicia entre iteraciones] → Si la consulta de `CARTOLAS_BANCOS_DET_CONCILIA` no trae fila, el `SELECT ... INTO` deja el valor de la fila anterior, así que un movimiento no conciliado que va después de uno conciliado puede mostrar 1. El script respeta la lógica tal cual. Se señala para corregirlo aparte.
