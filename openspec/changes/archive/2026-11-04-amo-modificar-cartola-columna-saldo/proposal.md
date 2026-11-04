**Tarea JKmate:** #6616 -- Agregar columna SALDO en formulario Modificar Cartolas JK3 (abm/ModificarCartola)

## Why

Al revisar o depurar las cartolas de una conciliación en Modificar Cartolas JK3 (`abm/ModificarCartola`), el cliente Ramon Oviedo no ve el saldo de cada movimiento, aunque el dato ya existe en `CARTOLAS_BANCOS.SALDO`. Además, la columna GLOSA de la grilla sale siempre vacía porque el SP que la alimenta no la devuelve.

Al verificar el cambio se vio que el formulario tampoco puede eliminar cartolas. **Borrar** falla con *"Procedure PROC_ELIMINAR_CARTOLA_BANCO is not selectable"*: el webservice le hace `SELECT *` a un SP sin `SUSPEND`. **Eliminar Todo** llama al webservice `PROC_ELIMINAR_CARTOLA_BANCOS`, que apunta a un procedure que no existe. El desarrollador decidió arreglarlo en este mismo change.

## What Changes

- `PROC_GET_CARTOLAS_X_CONCILIA` agrega dos campos de salida: `SALDO` (`NUMERIC(18,3)`) y `GLOSA` (`VARCHAR(20)`), leídos de `CARTOLAS_BANCOS`. Misma entrada, mismos campos actuales.
- La grilla `GRILLA_CARATULA` (SELGRID 111121374) suma la columna **Saldo** (campo `SALDO`, clase `jk_Numero`, no editable), ubicada después de **Haber**. Las columnas siguientes (Concepto … Glosa) se corren un lugar.
- La columna **Glosa** existente empieza a mostrar el valor de `CARTOLAS_BANCOS.GLOSA`.
- Sin cambios en `FORM_SCRIPTS.CargarGrilla()`: el saldo se muestra con el valor del SP, formateado por la clase `jk_Numero` (sin formateo por JS, EVT-01).
- **Borrado de una cartola**: `PROC_ELIMINAR_CARTOLA_BANCO` pasa a ser selectable (`SUSPEND`) y devuelve `RESULTADO`/`MENSAJE_ERROR`. No borra, y lo informa con un mensaje, si la cartola está conciliada (`CARTOLAS_BANCOS_DET_CONCILIA`) o vinculada a un archivo procesado (`CARTOLAS_BANCOS_ARCHIVOS`).
- **Eliminar Todo**: se crea `PROC_ELIMINAR_CARTOLA_BANCOS(COD_CONCILIACION_BANCARIA)`, que devuelve `RESULTADO`/`MENSAJE_ERROR`. Borra los vínculos de `CARTOLAS_BANCOS_DET_CONCILIA` y todas las `CARTOLAS_BANCOS` de la conciliación. Si alguna cartola está vinculada a un archivo procesado, no borra nada e informa el motivo.
- **JS**: `EliminarCartolaBanco` (`FORM_SCRIPTS`) y `CONTROL_FORM_11239854_CLICK` leen `RESULTADO`/`MENSAJE_ERROR`. Si hay error, lo muestran con `BSAlert`; si salió bien, recargan la grilla.

Fuera de alcance:
- Calcular, recalcular o editar el saldo desde el formulario; `SALDO_INICIAL`.
- Migrar DEBE/HABER (formateados por JS con `formatearNumeroinicio`, sin clase) y los totales `stTotalDebe`/`stTotalHaber` (sin `jk_Numero`/`jk_Moneda`) a las clases de formato. Queda señalado como deuda de EVT-01/GRID-02/CTRL-02 para otra tarea.
- Tocar los movimientos conciliados (`DET_CONCILIACIONES_BANCARIAS`) o los vínculos con archivos procesados (`CARTOLAS_BANCOS_ARCHIVOS`, `ARCHIVO_RAPIPAGO_PROCESADO`): ninguno de los dos borrados los modifica.
- Corregir que `PERMITE_EDITAR` no se reinicia entre filas en `PROC_GET_CARTOLAS_X_CONCILIA`.

## Capabilities

### New Capabilities
- `ModificarCartola/grilla-movimientos-cartola`: qué datos muestra la grilla de movimientos de cartola de una conciliación en Modificar Cartolas JK3 (saldo y glosa de cada movimiento) y cómo se eliminan esos movimientos (de a uno o todos).

### Modified Capabilities
_Ninguna._

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1111210213-ModificarCartola/` (`abm/ModificarCartola`, COD_PROCESO_SISTEMA 1111210213), grilla `GRILLA_CARATULA` (111121374) y botón `CONTROL_FORM_11239854` (Eliminar Todo).
- **Tools MCP**: `agregar_columna_grilla` + `modificar_columna_grilla` (columna SALDO), `modificar_columna_grilla` con `POSICION` (columnas Concepto a Glosa), `compilar_y_previsualizar`. Sin eventos nuevos.
- **JS** (eventos existentes, se edita el `.js` completo): `eventos/1111210213-FORM_SCRIPTS.js` (`EliminarCartolaBanco`) y `eventos/1111210213-11239854-CONTROL_FORM_11239854_CLICK.js`.
- **BD** (sin cambios de esquema en tablas):
  - `CREATE OR ALTER PROCEDURE PROC_GET_CARTOLAS_X_CONCILIA` con dos campos de salida nuevos (`db-scripts/ModificarCartola/aplicados/20261104-proc-get-cartolas-x-concilia-saldo-glosa.sql`, respaldo en `rollback/`).
  - `CREATE OR ALTER PROCEDURE PROC_ELIMINAR_CARTOLA_BANCO` (`pendientes/proc-eliminar-cartola-banco-bloqueo.sql`, respaldo en `rollback/`).
  - `CREATE OR ALTER PROCEDURE PROC_ELIMINAR_CARTOLA_BANCOS`, nuevo en DESARROLLO (`pendientes/proc-eliminar-cartola-bancos.sql`, con el `DROP` inverso en el encabezado).
- **Consumidores** (`JKMT_DONDE_SE_USA`):
  - `PROC_GET_CARTOLAS_X_CONCILIA` → `abm/ModificarCartola` (riesgo BAJO): llama al webservice en `FORM_SCRIPTS`; el cambio solo agrega campos de resultado.
  - `PROC_ELIMINAR_CARTOLA_BANCO` → `abm/ModificarCartola` (riesgo MEDIO): `FORM_SCRIPTS` lo llama. Cambia la lógica interna (bloqueos) y suma `MENSAJE_ERROR` al resultado. La coincidencia en `CONTROL_FORM_11239854_CLICK` es un falso positivo de la búsqueda por texto: ese evento llama a `PROC_ELIMINAR_CARTOLA_BANCOS`.
  - Webservice `PROC_ELIMINAR_CARTOLA_BANCOS` → `abm/ModificarCartola`, `CONTROL_FORM_11239854_CLICK`, su único consumidor. El SP es nuevo: no tiene consumidores anteriores.
- **Webservices**: `PROC_GET_CARTOLAS_X_CONCILIA` (111121173), `PROC_ELIMINAR_CARTOLA_BANCO` (111121192, parámetro `COD_CARTOLA_BANCO`) y `PROC_ELIMINAR_CARTOLA_BANCOS` (112391093, parámetro `COD_CONCILIACION_BANCARIA`) no cambian. Los tres son `DATASET_PROCEDURE` con `SELECT * FROM ...`, y los SP mantienen el nombre de sus parámetros.
- **Riesgo de despliegue**: no se pudo verificar si `PROC_ELIMINAR_CARTOLA_BANCOS` existe en la base de Ramon Oviedo (`firebird-clientes` desconectado). Antes de desplegar, comparar contra la base del cliente para no pisar una versión con otra lógica.
- **Dependencias**: los tres webservices se usan en eventos del formulario pero no figuran en `dependencias/dependencias.json`. No son nuevos y este change no los agrega; se pueden linkear aparte, con confirmación.
- **Datos de prueba**: `CARTOLAS_BANCOS` está vacía en DESARROLLO; se deja `db-scripts/ModificarCartola/datos-prueba/cartolas-con-saldo.sql` para verificar.
