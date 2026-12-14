# Design

## Context

Los avisos del alcance están en tres eventos del formulario `abm/emisiondebitosautomaticos` (1005010253):

- click (`COD_TIPO_EVENTO` 2) de `btnCombinar` (`COD_PROCESO_SISTEMA_CONTROL` 100201904): valida en este orden
  `selBanco`, `comercio`, `fechaDesde`, `fechaHasta`, `fechaPresentar` y `filtro`, y después invoca
  `PROC_COMBINAR_DEBITO_AUTOMATICO`;
- click de `btnActualizarComprobantes` (100201802): valida `fechaHastaComprobantes`, `fechaPresentar` y `selBanco`
  antes de `GENERAR_CUOTAS_PER_DEB_AUT`;
- `FORM_SCRIPTS`: `guardarNuevoRegistro` (valida `fechaDesde`, `fechaHasta` y `filtro` antes de
  `PROC_GUARDAR_DEBITO_AUTOMATICO`) y `GuardarArchivo` (valida `selModoFormulario` y `codEmision`; la llaman
  `btnDescargarArchivo` y `btnDescargarArchivo2`).

Títulos vigentes: `fechaDesde` = "Fecha Primer Débito", `fechaHasta` = "Fecha Segundo Débito", `fechaPresentar` =
"Presentar" (sección "Fechas del archivo"), `selBanco` = "Entidad de cobro", `selModoFormulario` = "Elegir modo".

Antes del checkout, `firebird-desarrollo` leía el evento de `btnCombinar` con los acentos rotos; después del checkout
se leen bien y el `.js` del VFS los trae correctos. La excepción es `FORM_SCRIPTS.js:677`, que tiene "acciÃ³n" en el
propio texto.

## Goals / Non-Goals

**Goals:**
- Cambiar los literales de los ocho `BSAlert` del alcance (ver proposal.md).
- Que la validación de Entidad de cobro funcione en `btnCombinar` y `btnActualizarComprobantes`.

**Non-Goals:**
- Tocar otras condiciones, el orden de validación, `return`/`return false` ni llamadas a webservices.
- Cambiar el texto "Debe seleccionar una entidad" de Actualizar comprobantes: nombra bien el campo.
- Avisos sobre datos internos (`filtro`, `codEmision`), `alert(error)`/`BSAlert(error)` y mensajes que vienen de un
  SP.
- Corregir otros acentos o redacciones del formulario fuera de estos ocho avisos.

## Decisions

- **Textos**:
  - `fechaDesde` (Combinar y Guardar): "Ingresar la Fecha Primer Débito de la emisión".
  - `fechaHasta` (Combinar y Guardar): "Ingresar la Fecha Segundo Débito de la emisión".
  - `fechaPresentar` (Combinar y Actualizar comprobantes): `Ingresar la fecha "Presentar" en "Fechas del archivo"`.
    Se nombra la sección porque "Presentar" solo no se entiende y, desde Actualizar comprobantes, el campo está
    fuera de la solapa en la que está el usuario.
  - `selBanco` (Combinar): "Seleccionar la Entidad de cobro".
  - `selModoFormulario` (`GuardarArchivo`): "Debe seleccionar el modo para ejecutar esta acción.".
  - Se quita "y/o habilitar": los checks de habilitación (`checkFechaDesde`/`checkFechaHasta`) están inactivos.
- **Condición de Entidad de cobro**: `selBanco` es un SELECT AJAX; vacío, `$("#selBanco").val()` devuelve `""` (se
  verificó en PLENITEST con el formulario recién abierto), así que `=== null` nunca se cumple. Se reemplaza por
  `!$("#selBanco").val()` en `btnCombinar` y `!banco` en `btnActualizarComprobantes`, que cubre `""` y `null`. No se
  usa `=== ""` para no depender de cuál de los dos devuelva la plataforma.
- **Comillas**: los textos con comillas dobles van como string JS entre comillas simples, sin escapar.
- **Reemplazo en el lugar**: se cambia solo el literal de cada `BSAlert`. No se comenta la línea vieja: la regla de
  comentar en vez de borrar apunta a la lógica, y acá la lógica no cambia.
- **Cómo se escribe**: editando el `.js` de cada evento en `eventos/` y releyéndolo en frío contra una copia del
  original (CLAUDE.md, "Escritura sobre el VFS").

## Risks / Trade-offs

- [Perder código al reescribir `FORM_SCRIPTS.js`, que es largo (más de 700 líneas)] → Copiar el original antes de
  editar y compararlo con `diff`: solo pueden diferir las líneas 304, 309 y 677.
- [Acentos rotos en pantalla] → Verificar el texto de cada aviso en el navegador (spec temporal de Playwright) y en
  `PROCESOS_SIS_CONTROL_EVENTOS` después de compilar.
