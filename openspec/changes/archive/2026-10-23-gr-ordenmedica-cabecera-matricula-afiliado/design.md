## Context

Ver proposal.md - Why. Estado actual (2026-10-23):

- Cabecera de `1000010195-ordenmedica`: contenedor `CONTROL_FORM_11208982`, con
  - `COD_ORDEN_MEDICA` (10001666, orden 1),
  - `COD_TIPO_ORDEN_MEDICA` (10001661, SELECT AJAX, orden 2),
  - `divObservaciones` (11208985, orden 3),
  - el div del botón `BGENERAR` (11208983, orden 5).

  El encabezado del paciente (`nompacientedetalle`) está en el HTMLBOX `CONTROL_FORM_10001658`.
- `FORM_SCRIPTS.js`: `_cod_proveedor` sale de la sesión (`user.COD_MEDICO`). `insertarOrdenMedica()`
  arma los parámetros y llama `CallWebService('setInsertaOrdenMed', ...)` sin validar nada.
  `getOrdenMedica()` llama `CallWebService('getOrdenMedica', ...)` y carga tipo y observaciones.
- Recetario (`1000010155-recetario`): `cbo_matricula` (17, `col-md-4`) con el `DATASET` SQL,
  `CAMPO_CLAVE_DATASET` `COD_MATRICULA_MEDICO`, `CAMPO_DESC_DATASET` `NOMBRE`, `CAMPO_FILTRO`
  `COD_PROVEEDOR` y evento `CBO_MATRICULA_ONSEARCH`. `NRO_AFILIADO` es TEXT (1, `col-md-4`). Al
  reabrir usa `selectItem(COD_MATRICULA_MEDICO, MATRICULA_MEDICO)`, con la descripción que devuelve
  su SP de lectura.
- `setInsertaOrdenMed` ya recibe `COD_MATRICULA_MEDICO` y `NRO_AFILIADO`. `getOrdenMedica` (`select
  * from PROC_GET_ORDEN_MEDICA`) devuelve `COD_MATRICULA_MEDICO` y `NRO_AFILIADO`, pero no la
  descripción de la matrícula.
- `skills/esquema-eventos.json`: el evento 25 (`onSearch`) está permitido para el tipo de control 17.

## Goals / Non-Goals

**Goals:**
- Replicar los dos controles del Recetario con el mismo comportamiento de filtro y carga.
- Un solo cambio de BD, chico: la descripción de la matrícula en la lectura de cabecera.

**Non-Goals:**
- Bloquear la cabecera después de generar, o rehacer el flujo de `BGENERAR` (tarea aparte).
- Obra social, diagnóstico, indicaciones y confidencial (otras tareas de cabecera).
- Corregir el `obs` sin declarar que usa hoy `insertarOrdenMedica()` (comportamiento existente).

## Decisions

- **`DATASET` de `cbo_matricula` con el mismo SQL del Recetario** (decisión del desarrollador). Es
  una excepción a CTRL-01. Alternativa descartada: un SP `PROC_GET_MATRICULAS_X_MEDICO`.
- **Descripción al reabrir: salida nueva `MATRICULA_MEDICO` en `PROC_GET_ORDEN_MEDICA`**, con LEFT
  JOIN a `MATRICULAS_MEDICOS` y `TIPOS_MATRICULAS_MEDICOS`, la misma expresión que el combo
  (`T.CODIGO || M.MATRICULA`). Es el mismo patrón del Recetario. Alternativa descartada: buscar la
  descripción desde JS con una segunda consulta, porque no hay webservice de matrículas y BD-01 pide
  la lógica en la base. `getOrdenMedica` hace `select *` y no hay que tocarlo. Se declara
  `VARCHAR(40)`: `CODIGO` es `VARCHAR(10)` y `MATRICULA` es `VARCHAR(30)`. Si `CODIGO` es NULL, la
  concatenación da NULL, igual que en el combo del Recetario.
- **Ubicación**: `crear_control` agrega al final del contenedor, después del botón. Con
  `mover_control`, `cbo_matricula` queda justo después de `COD_TIPO_ORDEN_MEDICA` y `NRO_AFILIADO`
  justo después de `cbo_matricula`. Con `col-md-4`, en una orden nueva (`COD_ORDEN_MEDICA` oculto)
  quedan Tipo, Matrícula y Afiliado en una fila, igual que el mockup.
- **Validación en `insertarOrdenMedica()` con `BSAlert` y `return`**, antes de llamar al webservice.
  Se valida con `!valor` para cubrir `null`, `""` y `undefined`, que es lo que puede devolver
  `.val()` de un SELECT AJAX sin selección. El Recetario solo compara contra `null`. Mensajes: "Falta
  seleccionar la matrícula del médico" y "Falta el nro. de afiliado".
- **`REQUERIDO` de los controles queda en 0**: la obligatoriedad la resuelve el JS al generar, igual
  que en el Recetario. Así el aviso es explícito y no depende de la validación genérica de la
  plataforma.
- **El filtro usa `_cod_proveedor`**, la variable de este formulario. El Recetario usa
  `cod_proveedor`, que acá no existe.

## Risks / Trade-offs

- [`_cod_proveedor` se carga de forma asíncrona desde la sesión] → El filtro se aplica en
  `onSearch`, cuando el usuario despliega el combo, y para ese momento la sesión ya respondió. Si no
  respondió, el formulario ya redirige al login (comportamiento existente).
- [Si el médico no tiene matrículas cargadas, no puede generar la orden] → Es lo que pide la tarea
  ("por ahora todos los campos de cabecera son obligatorios"). El aviso dice qué falta. Las
  matrículas se cargan en `abm/profesionales`.
- [El SQL directo en el `DATASET` no pasa por SP] → Es una excepción aceptada y documentada en
  proposal.md.

## Migration Plan

1. Respaldo de `PROC_GET_ORDEN_MEDICA` y aplicación del script (`jkmate-apply`, con confirmación).
2. Controles, movimiento y evento `onSearch`. Edición de `FORM_SCRIPTS.js`.
   `compilar_y_previsualizar` y verificación de `form.json`/`form.html`.
3. Prueba manual de generar y reabrir.

Rollback: el respaldo de `PROC_GET_ORDEN_MEDICA`, más eliminar los dos controles
(`eliminar_control`) y volver `FORM_SCRIPTS.js` a la versión anterior. No hay tool para borrar el
evento `onSearch`: se elimina junto con su control.
