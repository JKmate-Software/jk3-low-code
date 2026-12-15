## Why

En `abm/crm_paso3`, el input `NRO_DOCUMENTO${i}` (generado dinámicamente en el JS del
formulario para cada integrante/beneficiario) acepta espacios en blanco como si fuera un
número de documento válido: el HTML no tiene `pattern`/filtro de caracteres, la validación
de obligatoriedad compara contra `""` sin `trim()` (por lo que `"   "` la pasa), y el valor
se envía tal cual a `PROC_INSERT_PRE_CONFIG_CLI_JK3`, que tampoco lo trimea. El resultado es
que un usuario puede cargar un "documento" compuesto solo de espacios y el sistema lo acepta
como si fuera un dato real.

## What Changes

- El input `NRO_DOCUMENTO${i}` de `abm/crm_paso3` descarta espacios en blanco a medida que
  se tipean (no se pueden ingresar espacios sueltos ni pegar un valor compuesto solo de
  espacios).
- Las validaciones cliente de obligatoriedad y de duplicado entre integrantes (función
  `guardarPersona`, `eventos/1002011661-FORM_SCRIPTS.js`) comparan el valor recortado
  (`trim()`), no el valor crudo del input.
- El valor enviado a `ws_crm_agregar_beneficiario` (`parametros.NRO_DOCUMENTO`) llega ya
  recortado, para que no quede un documento con espacios internos/perimetrales persistido en
  `PRE_CONFIG_CLIENTE`.
- Alcance acotado a `abm/crm_paso3`: no se toca `PROC_GET_EXISTE_NRO_DOC` ni
  `PROC_INSERT_PRE_CONFIG_CLI_JK3` (compartidos por otros 8-9 formularios — ver Impact), ni
  se replica el fix en los formularios hermanos que puedan tener el mismo patrón de input
  (queda fuera de este change).

## Capabilities

### New Capabilities
- `crm_paso3/carga-nro-documento-integrante`: valida y sanitiza el ingreso del número de
  documento de cada integrante/beneficiario en `abm/crm_paso3`, evitando que espacios en
  blanco se acepten como valor válido.

### Modified Capabilities

(ninguna — no existe spec previo para `crm_paso3`)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1002011661-crm_paso3/eventos/1002011661-FORM_SCRIPTS.js`
  — evento ya existente (`FORM_SCRIPTS`), se edita el `.js` directamente (no requiere tools
  MCP de estructura, no es un control fijo de `form.json`).
  - Template del input `NRO_DOCUMENTO${i}` (~línea 2472): agregar filtro de espacios.
  - `guardarPersona()` (~líneas 790-827): usar `.val().trim()` en las comparaciones de
    obligatoriedad y de duplicado.
  - Armado de `parametros` antes de `ws_crm_agregar_beneficiario` (~línea 1267): trimear
    `NRO_DOCUMENTO` antes de asignarlo.
- **Tools MCP**: ninguna — es edición directa de JS de evento ya existente, permitido según
  las reglas del repo.
- **Cambios de BD**: sin cambios de esquema. No se modifica `PROC_GET_EXISTE_NRO_DOC` ni
  `PROC_INSERT_PRE_CONFIG_CLI_JK3` en este change (son compartidos — `PROC_GET_EXISTE_NRO_DOC`
  lo usan también `abm/crm_carga_titular`, `abm/crm_carga_beneficiarios`,
  `abm/crm_datos_afiliados` y `abm/clientes`; `PROC_INSERT_PRE_CONFIG_CLI_JK3` lo usan también
  `abm/crm_cotizar_ss`, `abm/cotizador_paso_3`, `abm/vss_paso2`, `abm/vss_paso3`,
  `abm/sf_paso1`, `abm/sf_paso3`, `abm/crm_paso2` y `abm/modificarcontratos` — confirmado con
  `JKMT_DONDE_SE_USA`). Endurecer el backend queda para un change aparte si se decide encarar
  el problema a nivel de todos los formularios que comparten estos SPs.
- **Dependencias nuevas**: ninguna — no se agrega ni modifica ningún webservice/browser/reporte
  en `dependencias/dependencias.json`.
