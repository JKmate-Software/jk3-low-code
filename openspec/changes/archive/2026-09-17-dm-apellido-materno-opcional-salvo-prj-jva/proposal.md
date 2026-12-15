## Why

En `abm/frame_editar_prospecto_crm`, los campos "Apellido materno" y "Dirección" son obligatorios por defecto para todos los proyectos (PRJ), con excepciones ya codificadas (`PRJ_ROVIEDO`/`PRJ_PY_JDPAZ` para apellido materno; `PRJ_ROVIEDO` para dirección). El negocio necesita invertir esa regla para ambos campos: que el dato sea opcional para todos los PRJ salvo `PRJ_JVA`, que sí debe seguir exigiéndolos.

## What Changes

- El control `FRAME_PROSPECTO_txtApellidoMaterno` deja de traer el asterisco en su label por defecto: pasa a ser opcional para cualquier PRJ.
- El control `FRAME_PROSPECTO_txtDireccion` deja de traer el asterisco en su label por defecto: pasa a ser opcional para cualquier PRJ.
- Cuando el precompilador activo es `PRJ_JVA`, el label de ambos controles vuelve a mostrar el asterisco ("Apellido materno*" / "Dirección*") y ambos campos vuelven a ser obligatorios al guardar.
- Se elimina la lógica puntual que hoy le saca el asterisco a "Apellido materno" para `PRJ_ROVIEDO`/`PRJ_PY_JDPAZ`, porque queda redundante con el nuevo default (el resto de ese bloque, que renombra el label de Email para esos PRJ, no se toca).
- La validación de guardado de Dirección (hoy exige el dato salvo `!existePrecompilador("PRJ_ROVIEDO")`) cambia su condición a `existePrecompilador("PRJ_JVA")` — la excepción explícita de `PRJ_ROVIEDO` queda redundante con el nuevo default y se retira.
- **BREAKING** (comportamiento observable): cualquier PRJ que no sea `PRJ_JVA` y hoy exige apellido materno y/o dirección (incluidos `PRJ_ROVIEDO`/`PRJ_PY_JDPAZ` para apellido materno, y `PRJ_ROVIEDO` para dirección) pasa a no exigirlos más.

## Capabilities

### New Capabilities
- `frame_editar_prospecto_crm/obligatoriedad-apellido-materno-por-prj`: define qué PRJ exige el dato de apellido materno y de dirección del prospecto, y cuándo el label de cada uno debe mostrar el asterisco de obligatorio.

### Modified Capabilities
(ninguna — no hay spec previa archivada para este formulario)

## Impact

- **Formulario/controles afectados**: `JK3-ADA/Forms/111741600-frame_editar_prospecto_crm` — controles `FRAME_PROSPECTO_txtApellidoMaterno` (`COD_PROCESO_SISTEMA_CONTROL` 1117410700) y `FRAME_PROSPECTO_txtDireccion` (`COD_PROCESO_SISTEMA_CONTROL` 1117410706).
- **Tool MCP para el cambio estructural**: `modificar_control` sobre ambos controles, para cambiar `TITULO` de `"Apellido materno*"`/`"Dirección*"` a `"Apellido materno"`/`"Dirección"`.
- **Evento a editar** (ya existente, se edita el `.js` directo): `JK3-ADA/Forms/111741600-frame_editar_prospecto_crm/eventos/111741600-FORM_SCRIPTS.js` — bloque cerca de la línea 27 (`PRJ_JVA`), bloque cerca de la línea 29-32 (`PRJ_ROVIEDO`/`PRJ_PY_JDPAZ`, ya tocado para Apellido materno), y la condición de Dirección dentro de `FRAME_PROSPECTO_ValidarCliente` (línea ~541).
- **Mecanismo distinto por campo**: Apellido materno usa `FRAME_PROSPECTO_esCampoObligatorio()` (el label es la fuente de verdad de la obligatoriedad); Dirección usa una condición hardcodeada independiente en `FRAME_PROSPECTO_ValidarCliente` que se retarget de `PRJ_ROVIEDO` a `PRJ_JVA` — no se unifican ambos mecanismos, el label de Dirección queda como reflejo visual pero no dispara la validación por sí solo.
- **Cambios de BD**: sin cambios de esquema. Ya verificado para Apellido materno (`APELLIDO_MATERNO` nullable en `MM_PROC_SET_PROSPECCION_MOVILB2`); para Dirección se verificó que `DOMICILIOS.DIRECCION` (`VARCHAR(100)`) tampoco tiene restricción `NOT NULL`. No requiere ningún script en `db-scripts/`.
- **Dependencias nuevas**: ninguna — no se agrega ni modifica ningún webservice/browser/reporte declarado en `dependencias/dependencias.json`.
