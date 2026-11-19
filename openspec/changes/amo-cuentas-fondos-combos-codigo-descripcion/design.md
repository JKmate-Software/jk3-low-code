## Context

Ver proposal.md (Why). Estado actual en DESARROLLO (verificado el 2026-10-21 con `obtener_estado_formulario` y `extract_ddl`):

| Control | Tipo | DATASET actual | Clave | Desc. actual |
|---|---|---|---|---|
| `COD_CUENTA_CONTABLE` (100381519) | SELECT AJAX (17) | `select * from PROC_GET_CUENTAS` | `COD_CUENTA` | `DESCRIPCION` |
| `COD_CUENTA_FONDO` (100381520) | SELECT AJAX (17) | `select * from PROC_GET_CUENTAS_FONDOS` | `COD_CUENTA` | `DESCRIPCION` |
| `CONTROL_FORM_100381551` | SELECT AJAX (17) | `select * from PROC_GET_CUENTAS_NIF` | `COD_CUENTA_NIF` | `DESCRIPCION` |
| `CONTROL_GRID_100842081_8` (columna `CUENTA_DEPOSITO`) | SELECT AJAX (17) | `SELECT * FROM PROC_GET_CUENTAS_FONDOS` | `COD_CUENTA` | `DESCRIPCION` |

- `PROC_GET_CUENTAS` y `PROC_GET_CUENTAS_FONDOS` ya devuelven `CODIGO_DESCRIPCION` (en `CUENTAS` y `CUENTAS_FONDOS` es un campo calculado `CODIGO || ', ' || DESCRIPCION`). `PROC_GET_CUENTAS_FONDOS` ya ordena internamente por `DESCRIPCION`; `PROC_GET_CUENTAS` no.
- `PROC_GET_CUENTAS_NIF` devuelve solo `COD_CUENTA_NIF INTEGER` y `DESCRIPCION VARCHAR(40)`. La tabla `CUENTAS_NIF` sí tiene `CODIGO` y `CODIGO_DESCRIPCION` (calculado), pero el SP no los expone y los SP están fuera de alcance.
- En la BD el `DATASET` de los controles de formulario se guarda en texto plano; el VFS lo muestra en base64 en `form.json`. La columna de grilla lo muestra en texto plano.
- El formulario no está montado en `JK3-ADA/Forms/` de esta instancia.

## Goals / Non-Goals

**Goals:**
- Cambio solo de configuración en los 4 combos, sin cambios de BD.

**Non-Goals:**
- Tocar `PROC_GET_CUENTAS`, `PROC_GET_CUENTAS_FONDOS` o `PROC_GET_CUENTAS_NIF` (fuera de alcance de la tarea #6415).
- Mostrar o buscar por código en el combo NIF (ver D3).
- Limpiar datos de Plenitud (descripciones con espacios o guiones al inicio, o con el código repetido): lo corrige el cliente.
- Otros combos del formulario (`COD_BANCO`, `CONTROL_FORM_100381522`, `CONTROL_GRID_100842081_9`, etc.).
- Eventos: `eventos/100385028-FORM_SCRIPTS.js` solo lee `.val()` de estos controles, y la clave no cambia.

## Decisions

### D1. Mostrar `CODIGO_DESCRIPCION` cambiando `CAMPO_DESC_DATASET`
En `COD_CUENTA_CONTABLE`, `COD_CUENTA_FONDO` y `CONTROL_GRID_100842081_8` se cambia `CAMPO_DESC_DATASET` de `DESCRIPCION` a `CODIGO_DESCRIPCION` con `modificar_control` / `modificar_columna_grilla`. `CAMPO_CLAVE_DATASET` no se toca, así que lo grabado y la carga de registros existentes no cambian.
- Alternativa descartada: concatenar en el DATASET (`SELECT ..., CODIGO || ', ' || DESCRIPCION AS ...`). Duplica lo que ya resuelve el campo calculado de cada tabla.

### D2. Ordenar con `ORDER BY DESCRIPCION` en el DATASET
Se agrega `ORDER BY DESCRIPCION` al final del DATASET de los 4 combos, respetando el estilo actual de cada uno (minúsculas en los controles de formulario, mayúsculas en la columna de grilla). Hay precedentes en DESARROLLO de SELECT AJAX con `ORDER BY` sobre un SP, en controles (`SELECT * FROM PROC_GET_SUCURSALES ORDER BY NOMBRE ASC`, control 100841955) y en columnas de grilla con `CAMPO_FILTRO = 'A'` (`... ORDER BY DESCRIPCION`, control 100844923), así que no rompe el filtrado ajax.
- En `COD_CUENTA_FONDO` y la columna de grilla es redundante con el orden interno de `PROC_GET_CUENTAS_FONDOS`, pero se agrega igual: el orden de un `FOR SELECT` dentro del SP no garantiza el del `SELECT` exterior.
- Alternativa descartada: ordenar dentro de cada SP. Fuera de alcance y afecta a todos sus consumidores.

### D3. El combo NIF solo se ordena
Decisión de APELAEZ (2026-10-21), ante el hallazgo de que `PROC_GET_CUENTAS_NIF` no devuelve `CODIGO_DESCRIPCION`: en `CONTROL_FORM_100381551` solo cambia el DATASET (`ORDER BY DESCRIPCION`); `CAMPO_DESC_DATASET` queda en `DESCRIPCION`, así que sigue mostrando y buscando por nombre.
- Alternativa descartada: agregar `CODIGO`/`CODIGO_DESCRIPCION` a la salida de `PROC_GET_CUENTAS_NIF`. Los SP están fuera de alcance de la tarea.
- Alternativa descartada: SP nuevo solo para este combo. Es un cambio de BD que la tarea no prevé y duplica un SP casi idéntico.
- Alternativa descartada: DATASET directo sobre `CUENTAS_NIF`. Viola CTRL-01 (`docs/convenciones/preferencias-formularios.md`: el DATASET de un SELECT AJAX apunta a un SP) y la regla de acceso vía SP.

## Risks / Trade-offs

- [El combo NIF no permite elegir por código: el pedido del cliente queda cubierto solo en las cuentas contables y de fondos.] → Decisión explícita de la tarea (D3); si Plenitud lo necesita en NIF, se trata en una tarea aparte que habilite modificar `PROC_GET_CUENTAS_NIF`.
- [`PROC_GET_CUENTAS_NIF` declara `DESCRIPCION VARCHAR(40)` y la tabla tiene `VARCHAR(50)`: una descripción de más de 40 caracteres hace fallar el SP por truncamiento, y el combo NIF la sigue usando. Es un problema previo que este change no introduce ni corrige.] → Si aparece en Plenitud, se trata en un change aparte.
- [En DESARROLLO `CUENTAS_NIF` está vacía: el orden del combo NIF no se puede probar con datos reales acá.] → Se verifica que el combo abre sin error; la prueba con datos queda para Plenitud.
- [El formulario en Plenitud puede diferir de DESARROLLO.] → Antes de liberar, comparar los 4 DATASET con la versión de Plenitud (no hay `firebird-plenitud` ni copia en `databases/plenitud` en esta sesión).

## Migration Plan

1. Modificar los 4 combos, compilar y verificar.
2. Volver atrás: restaurar `CAMPO_DESC_DATASET = DESCRIPCION` en los 3 combos que lo cambian y el DATASET original de los 4 (tabla de Context), y compilar.
