**Ticket JKmate:** #74977 -- Error en la carga de asientos manuales de contabilidad

# Proposal

## Why

En `abm/ingreso_asientos` no se puede guardar un asiento nuevo: la plataforma corta el alta con "Debe indicar un valor para Nro registro". El control "Nro registro" (`asiento`, 100202288) sigue marcado `REQUERIDO = 1`, pero desde el change `ap-ingreso-asientos-proximo-codigo-por-ejercicio` (2026-09-22) queda vacío a propósito durante el alta, porque el `COD_ASIENTO` lo asigna el trigger `CRE_ASIENTOS` (`GEN_ID(GEN_ASIENTOS, 1)`) recién al insertar la fila. Ese change dejó de llenar el control pero no le quitó la obligatoriedad.

Además, al abrir el alta, el script del formulario tira `Cannot set properties of undefined (setting 'LEYENDA')`. El temporizador de `FORM_SCRIPTS` llama a `completarGrillaDetAsientos()` en cuanto `FuncionesGrillas.data("GRILLA_DET_ASIENTOS").filas.length > 0`, pero en el alta `filas` llega como `[undefined]` (un array de largo 1 con el elemento vacío) y el loop intenta escribir `LEYENDA` sobre esa fila. Es un error de JS en la página que hace fallar el smoke de Playwright del formulario.

Por último, cuando una validación de `FORM_ONBEFOREINSERTRECORD`/`FORM_ONBEFOREUPDATERECORD` corta el guardado (asiento desbalanceado o `PROC_VALIDAR_FECHA_ASIENTO` con `RESULTADO = 0`), la columna "Cuentas" de `GRILLA_DET_ASIENTOS` pasa a mostrar `undefined`. Ambos eventos borran `CUENTA` de cada fila antes de validar, y `GRILLA_DET_ASIENTOS_ONPINTARCELDA` pinta `data[fila].CUENTA`.

## What Changes

- El control "Nro registro" (`asiento`, `COD_PROCESO_SISTEMA_CONTROL` 100202288) deja de ser obligatorio (`REQUERIDO = 0`).
- `completarGrillaDetAsientos()` (`eventos/1002011628-FORM_SCRIPTS.js`) saltea las filas `undefined` (`if (!data[i]) continue;`) en sus dos loops: el que completa `LEYENDA` y las descripciones, y el que suma los totales Debe/Haber.
- En `FORM_ONBEFOREINSERTRECORD` y `FORM_ONBEFOREUPDATERECORD`, la limpieza de `ELIMINAR`/`CUENTA` de las filas se mueve después de las validaciones (justo antes de `return true`) y saltea filas `undefined`.
- No cambia nada más: el control `asiento` sigue sin `CAMPO`, el alta lo sigue dejando vacío y la edición lo sigue mostrando con el `COD_ASIENTO` del registro (`FORM_ONLOADRECORD`).
- Fuera de alcance: no se pone el control `asiento` en solo lectura, porque el esquema de propiedades de controles no ofrece esa propiedad.

## Capabilities

### New Capabilities
- `ingreso_asientos/nro-registro-alta`: cómo se comporta "Nro registro" en el alta y en la edición de un asiento: no es obligatorio, queda vacío en el alta y muestra el `COD_ASIENTO` en la edición.

### Modified Capabilities

(ninguna)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1002011628-ingreso_asientos/` (`abm/ingreso_asientos`), control 100202288 (`asiento`).
- **Tools MCP**: `modificar_control` (formId `1002011628`, controlId `100202288`, `{"REQUERIDO": 0}`) y después `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema y sin scripts en `db-scripts/`.
- **JS de eventos**: `eventos/1002011628-FORM_SCRIPTS.js` (función `completarGrillaDetAsientos`), `eventos/1002011628-FORM_ONBEFOREINSERTRECORD.js` y `eventos/1002011628-FORM_ONBEFOREUPDATERECORD.js`.
- **Dependencias**: no hay que declarar nada nuevo en `dependencias.json`. El change no modifica ningún SP, webservice, browser ni reporte, así que no corresponde `JKMT_DONDE_SE_USA`.
