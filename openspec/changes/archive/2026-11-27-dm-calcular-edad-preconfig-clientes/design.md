## Context

`PROC_SET_CLIENTE_PRECONFIG` (versión vigente en DESARROLLO, 8 parámetros) actualiza en
`PRE_CONFIG_CLIENTE` nombre, apellido, categoría, fecha de nacimiento y
`COD_USUARIO_CAMBIO_PRECONFIG`, y la categoría en `CONFIG_CUOTA_PER_CLI_TEMP`. No toca `EDAD`. Su único
consumidor es el webservice homónimo, llamado desde `guardarCliente()` en `FORM_SCRIPTS` de
`abm/solicitudes_posibles_editar`. El cálculo de edad ya existe en `PROC_CALC_EDAD(FECHA_NACIMIENTO,
FECHA_CALCULO)`. La tabla no tiene triggers.

## Goals / Non-Goals

**Goals:**
- Que la edad guardada salga del mismo SP que guarda la fecha, sin tocar el webservice ni el JS.

**Non-Goals:**
- Cubrir los otros SPs que escriben `PRE_CONFIG_CLIENTE.EDAD` (inserts del CRM y de JK3), que reciben
  la edad del llamador.
- Corregir datos existentes o recalcular cuotas.
- Adecuar el SP al contrato `RESULTADO`/`MENSAJE_ERROR`: cambiaría la firma de salida (`MENSAJE`).

## Decisions

- **Calcular en el SP, no en el JS ni en un trigger.** En el JS habría que agregar un parámetro al
  webservice (riesgo ALTO) y la regla quedaría en el navegador. Un trigger `BEFORE UPDATE` pisaría la
  edad que mandan los otros SPs, y eso es un cambio de comportamiento que no se pidió.
- **Reusar `PROC_CALC_EDAD` con `CURRENT_DATE`.** No se duplica la fórmula. La fecha actual es la
  decisión del desarrollador; no se usa la fecha de inicio de la renovación.
- **Variable local en vez de subselect dentro del `UPDATE`.** Primero
  `SELECT E.EDAD FROM PROC_CALC_EDAD(:FECHA_NACIMIENTO, CURRENT_DATE) E INTO :V_EDAD`, y después
  `P.EDAD = :V_EDAD` en el `UPDATE` existente. Es más legible y se calcula una sola vez. Con
  `FECHA_NACIMIENTO` nula, `V_EDAD` queda nula; el JS ya impide guardar sin fecha.
- **Mismo orden de sentencias.** `RESULTADO = ROW_COUNT` sigue después del `UPDATE` sobre
  `CONFIG_CUOTA_PER_CLI_TEMP`, igual que hoy. Se agrega el encabezado de comentario de la convención,
  que no cambia la firma.

## Risks / Trade-offs

- [Fechas de relleno (01/01/1900, 01.01.1970) dan edades de 126 o 56 años] → Se calculan igual, sin
  tratamiento especial (supuesto aceptado); el usuario las ve y las corrige en el mismo modal.
- [Una edad recalculada a hoy puede diferir de la que se usó para cotizar la renovación] → Aceptado:
  no se recalcula cuota. Queda documentado como fuera de alcance.
- [La versión del SP en la base del cliente puede ser distinta de la de DESARROLLO] → El script parte
  del DDL vigente en DESARROLLO (extraído el 26/11/2026). Antes de llevarlo a un cliente, compararlo
  con la versión de esa base.

## Migration Plan

1. Respaldar el DDL actual en `rollback/`.
2. Aplicar `pendientes/proc_set_cliente_preconfig_edad.sql` en DESARROLLO (con la confirmación de
   `jkmate-apply`).
3. Rollback: ejecutar el `CREATE OR ALTER` de `rollback/`. No hay cambio de esquema.
