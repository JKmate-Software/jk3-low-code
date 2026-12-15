**Tarea JKmate:** #7142 -- Analizar eliminación de otorgamientos en Gestión de contratos (Funeraria) - mensaje engañoso
**Ticket JKmate:** #74950 -- ERROR al eliminar otorgamientos en gestion de contratos

# Proposal

## Why

En `abm/funeraria_contratos` (100385092), cuando el usuario elimina un contrato vinculado al servicio de sepelio
(link "Eliminar" de `GRIDPRENECESIDAD`), confirma "Desea Eliminar el Contrato?" y la fila sigue en la grilla sin
ningún aviso. `PROC_DEL_SER_SEP_CONTRATO` rechaza la desvinculación con `SALIDA = 2` ("El contrato esta facturado
en liquidación, no puede desasociarse"), pero `eliminarCon()` ignora `SALIDA`/`MENSAJE_SALIDA` y solo recarga. Se
confirmó en la base de Tepic (DESARROLLO URBANO DE TEPIC) que ese es el caso del ticket. "Guardar" tiene el mismo
problema: los errores se descartan y siempre dice "Cambios Guardados".

## What Changes

- **Eliminar** (`eliminarCon()` en `FORM_SCRIPTS`): el confirm nativo pasa a `BSConfirmAsync` con un texto que
  diga lo que realmente hace (desasociar el contrato del servicio, no borrar el contrato). Se lee `SALIDA` de
  `Eliminar_Cont_Sepelio`: si no es 0 se muestra `MENSAJE_SALIDA` y la grilla queda igual; si es 0 se avisa que se
  desasoció y se recarga. El callback de error muestra el error con `BSAlert`.
- **Guardar** (click del control 100382275): solo se envían a `Insertar_Contrato_Prenecesidad` los contratos
  agregados desde el buscador en esta edición (marcados al agregarlos en el click del control 100382274), no los
  ya guardados, que hoy fallan en silencio por PK. Se reactivan los callbacks de error de
  `Insertar_Contrato_Prenecesidad` y `Eliminar_Art_Cob_Sepelio`; "Cambios Guardados" se muestra solo si no hubo
  errores y, si los hubo, se listan los contratos que no se guardaron con el motivo.
- `alert()` nativos de los flujos tocados pasan a `BSAlert`.

Fuera de alcance:
- Restaurar el estado anterior del contrato/propuesta al desasociar: el estado previo no se guarda en ningún
  lado; confirmado con el desarrollador que no se hace.
- Cambiar la validación de `PROC_DEL_SER_SEP_CONTRATO` (bloquear contratos facturados en liquidación es correcto).
- El borrado de artículos y coberturas que pregunta "Guardar" (`Eliminar_Art_Cob_Sepelio`): se mantiene la lógica
  actual, solo se hace visible su error.
- Declarar en `dependencias.json` los webservices que el formulario ya usa sin declarar.

## Capabilities

### New Capabilities
- `funeraria_contratos/vinculacion-contratos-servicio-sepelio`: vincular y desvincular contratos de prenecesidad a
  un servicio de sepelio, con avisos al usuario que reflejen el resultado real de cada operación.

### Modified Capabilities
_Ninguna._

## Impact

- **Código / formulario**: `JK3-ADA/Forms/100385092-funeraria_contratos/`
  - `eventos/100385092-FORM_SCRIPTS.js` (`eliminarCon`; `cargarData` sin cambios de comportamiento).
  - `eventos/100385092-100382275-CONTROL_FORM_100382275_CLICK.js` (Guardar).
  - `eventos/100385092-100382274-CONTROL_FORM_100382274_CLICK.js` (marca de contrato nuevo al agregarlo).
- **Tools MCP**: ninguna estructural; son eventos existentes, se editan los `.js` y se compila con
  `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema ni de SPs. Se consumen tal cual `PROC_DEL_SER_SEP_CONTRATO`,
  `PROC_AGREGAR_CONTRATO_SERV_SEP` y `PROC_ELIM_ART_ENT_SEPELIOS`.
- **Dependencias**: ninguna nueva. Nota: `Eliminar_Cont_Sepelio`, `Insertar_Contrato_Prenecesidad`,
  `Get_Contrato_Ser_Sep_Prenecesidad` y otros ya se usan sin estar en `dependencias/dependencias.json`; queda fuera
  de este change.
