## Why

Las tablas `ESTADOS_DEUDAS` y `TIPOS_CONTRATOS` ya tienen la columna `COLOR_WEB` (agregada por el
change `mapa-manzanas-modos-mantenimiento-tipos-contrato`, ya archivado), pero ningún ABM permite
cargarla todavía — hoy solo se puede escribir con un `UPDATE` manual. Es el follow-up ya anotado en
ese change: sin esta carga, el modo "Tipos Contratos" del mapa de manzanas pinta todo gris.

## What Changes

- `abm/estados_deudas`: se agregan un control COLORPICKER (selector HTML5 nativo) y un
  `INPUT HIDDEN` ligados a `COLOR_WEB`, con la lógica de sincronización JS para que el color
  elegido efectivamente se guarde al insertar/actualizar un registro.
- `abm/tipos_contratos`: mismos dos controles y misma lógica, sobre la tabla `TIPOS_CONTRATOS`.
- La lógica replica la intención del patrón ya usado en `abm/estados_lugares` (HTML5
  `<input type="color">` + campo hidden con el hex, sincronizados por JS) — **corrigiendo** un bug
  real detectado ahí: en su última revisión (2026-09-08), `FORM_ONBEFOREINSERTRECORD`/
  `FORM_ONBEFOREUPDATERECORD` quedaron como `return true;` sin copiar el color elegido al campo
  hidden, así que el color se ve pero nunca se persiste. Los dos formularios nuevos llevan el
  sync completo y funcional; `abm/estados_lugares` no se toca (fuera de alcance, ver Impact).
- No hay cambios de esquema de base de datos: `COLOR_WEB` ya existe en ambas tablas.

## Capabilities

### New Capabilities
- `estados_deudas/colorpicker-color-web`: selector de color HTML5 para `ESTADOS_DEUDAS.COLOR_WEB`
  en el ABM, con guardado funcional al insertar/modificar.
- `tipos_contratos/colorpicker-color-web`: mismo selector para `TIPOS_CONTRATOS.COLOR_WEB` en su
  ABM.

### Modified Capabilities
(ninguna — no hay specs previos de `abm/estados_deudas` ni `abm/tipos_contratos` en
`openspec/specs/`)

## Impact

- **Código/formulario:** `abm/estados_deudas` (`COD_PROCESO_SISTEMA` 1111111479) y
  `abm/tipos_contratos` (`COD_PROCESO_SISTEMA` 1002011687). Controles nuevos vía `crear_control`:
  un COLORPICKER (tipo 41, sin `CAMPO`, binding manual por JS) y un INPUT HIDDEN
  (`CAMPO = COLOR_WEB`, el que persiste el ABM). Eventos de formulario (`FORM_SCRIPTS`,
  `FORM_ONLOADRECORD`, `FORM_ONBEFOREINSERTRECORD`, `FORM_ONBEFOREUPDATERECORD`) vía
  `crear_evento_formulario`.
- **Controles preexistentes sin usar, no tocados:** `abm/estados_deudas` ya tiene un COLORPICKER
  huérfano (`color_picker`, `COD_PROCESO_SISTEMA_CONTROL` 1117411984, sin `CAMPO`) y un control
  duplicado (`CONTROL_FORM_10084649`, aparece triplicado en la base, posible inconsistencia de
  datos preexistente) — no se reutilizan ni se limpian en este change, quedan tal cual están.
- **Base de datos:** sin cambios de esquema — `COLOR_WEB` ya existe en ambas tablas (`VARCHAR(20)`,
  agregado por el change ya archivado `mapa-manzanas-modos-mantenimiento-tipos-contrato`).
- **Fuera de alcance:** no se corrige el bug de guardado detectado en `abm/estados_lugares` (queda
  como hallazgo para un change aparte, si se decide encararlo); no se limpian los controles
  COLORPICKER huérfanos/duplicados ya existentes en `abm/estados_deudas`.
- **Dependencias nuevas a declarar:** ninguna — no se agrega webservice/browser/reporte.
