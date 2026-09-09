**Tarea JKmate:** #5953 -- Habilitar edición de Beneficiario en Modificar Fecha de Cobro de Cheques Propios

## Why

En el formulario "Modificar Fecha de Cobro de Cheques Propios" el campo Beneficiario se muestra
deshabilitado (solo informativo), por lo que un error de carga en el nombre del beneficiario no se
puede corregir desde ahí. El cliente pidió poder editarlo libremente para corregir estos errores de
carga, sin necesidad de tocar otro circuito.

## What Changes

- Habilitar la edición del campo `BENEFICIARIO` en el formulario (hoy pintado con
  `disabled` en `FORM_ONLOAD`).
- Enviar el valor editado de `BENEFICIARIO` al guardar, junto con el resto de los campos que ya se
  actualizan (fecha de emisión, fecha de cobro, fecha de vencimiento, número de cheque).
- Agregar el parámetro `BENEFICIARIO_ENTRA` al webservice y al procedure `UPDATE_FECHA_CHEQUES_PROPIOS`
  para persistir el nuevo valor en `CHEQUES.BENEFICIARIO`.
- Mantener sin cambios el bloqueo total de guardado cuando el cheque ya está presentado en
  conciliación bancaria (aplica también a `BENEFICIARIO` porque viaja en el mismo submit).

- **Corrección de bug preexistente (descubierto al implementar, autorizado por el desarrollador)**:
  el evento de guardado llamaba a `consultaConciliacion` con la key `COD_CHEQUERA_ENTRA`, que ese
  webservice no tiene registrada (solo `COD_CHEQUE_ENTRA`) -- el bloqueo por conciliación bancaria
  no se disparaba para ningún campo, no solo para Beneficiario. Se corrigió el nombre de la key
  (ver `tasks.md` 5.2 y `design.md`).

Fuera de alcance: el circuito de impresión de cheques propios, historial/auditoría de cambios de
beneficiario, y cualquier validación de formato sobre el nombre.

## Capabilities

### New Capabilities
- `modificar_fecha_cobro_cheques/edicion-beneficiario`: permite editar y persistir el campo
  Beneficiario de un cheque propio desde este formulario, sujeto a la misma condición de bloqueo por
  conciliación bancaria que ya rige para el resto de los campos.

### Modified Capabilities
(ninguna -- no existe spec previa para este formulario en `openspec/specs/`)

## Impact

- **Formulario**: `JK3-ADA/Forms/111161040-modificar_fecha_cobro_cheques/` (no está montado/checkeado
  en esta instancia de desarrollo a la fecha de esta propuesta -- verificar su `AGENTS.md` y estado
  real antes de implementar).
  - Evento `FORM_ONLOAD` (`111161040-FORM_ONLOAD.js`): quitar/condicionar el
    `$("#BENEFICIARIO").prop('disabled', true)`.
  - Evento de click del botón Guardar (`111161040-11116952-CONTROL_FORM_11116952_CLICK.js`): agregar
    `BENEFICIARIO_ENTRA: $("#BENEFICIARIO").val()` al llamado a `UPDATE_FECHA_CHEQUES_PROPIOS`.
  - Ambos son eventos ya existentes -- se editan directo en `eventos/`, sin pasar por
    `crear_evento_control`/`crear_evento_formulario`.
- **Tools MCP para el cambio estructural**: `modificar_webservice` (SSQL) +
  `agregar_parametro_webservice` sobre `UPDATE_FECHA_CHEQUES_PROPIOS` para declarar
  `BENEFICIARIO_ENTRA`. **Corrección post-aplicación**: sí hay un cambio de control existente (no
  un control nuevo) -- `modificar_control` sobre `BENEFICIARIO` (`11116951`) para pasar su
  `COD_TIPO_CONTROL` de `6` (STATIC) a `1` (INPUT TEXT); ver Decisions en `design.md`.
- **Cambios de BD**: sí -- alterar el procedure `UPDATE_FECHA_CHEQUES_PROPIOS` para recibir
  `BENEFICIARIO_ENTRA VARCHAR(150)` y persistirlo en las dos ramas del `UPDATE` sobre `CHEQUES` (rama
  con `NRO_CHEQUE_ENTRA` vacío y rama con `NRO_CHEQUE_ENTRA` con valor). No se crean tablas, índices
  ni triggers nuevos. Por protocolo del repo, el script va en
  `db-scripts/modificar_fecha_cobro_cheques/pendientes/` y requiere confirmación explícita del
  desarrollador antes de aplicarse (ver `db-scripts/README.md`).
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna -- el webservice
  `UPDATE_FECHA_CHEQUES_PROPIOS` ya está linkeado al formulario, solo se le agrega un parámetro.
- **Otros consumidores del procedure `UPDATE_FECHA_CHEQUES_PROPIOS`** (relevado con
  `JKMT_DONDE_SE_USA`, no contemplados en el alcance original de la tarea -- investigados a fondo
  antes de cerrar el change, ver `tasks.md` 7.1):
  - `abm/chequesPropiosImpresion` y `abm/movimientosfondos`/`abm/movimientosfondosV2` aparecían
    marcados riesgo **ALTO** (llamado al procedure vía webservice `actualizarCheque` sin
    `BENEFICIARIO_ENTRA`). Verificados los tres contra el código real y vigente (dos tomados y
    revisados en archivo, el tercero vía `query_database` de solo lectura sin necesidad de
    tomarlo): **los tres resultaron falsos positivos** -- ninguno invoca hoy el webservice
    `actualizarCheque` (uno tiene una referencia ya eliminada del código; otro tiene una función JS
    local con el mismo nombre que llama a un webservice distinto, `PROC_SET_CHEQUES_IMPRESION`; el
    tercero comparte ese mismo patrón). `JKMT_DONDE_SE_USA` es búsqueda de texto, no dependencia
    estructural garantizada -- confirma el disclaimer de la propia tool.
  - De todos modos, `BENEFICIARIO_ENTRA` se mantiene con `DEFAULT NULL` +
    `COALESCE(:BENEFICIARIO_ENTRA, C.BENEFICIARIO)` (ver `design.md` - Decisions) como protección de
    diseño correcta ante cualquier consumidor real, presente o futuro, que no envíe el parámetro.
