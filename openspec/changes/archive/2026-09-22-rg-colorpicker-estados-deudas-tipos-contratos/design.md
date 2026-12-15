## Context

Ver proposal.md - Why. Verificado contra la base `futuro_nuevo` el 2026-09-21:

- `ESTADOS_DEUDAS.COLOR_WEB` y `TIPOS_CONTRATOS.COLOR_WEB` ya existen (`VARCHAR(20)`), sin colores
  cargados hoy.
- `abm/estados_deudas` (1111111479) ya tiene un control COLORPICKER huérfano (`color_picker`,
  `COD_PROCESO_SISTEMA_CONTROL` 1117411984, `CAMPO` vacío) y un control duplicado
  (`CONTROL_FORM_10084649`, aparece triplicado en `PROCESOS_SISTEMAS_CONTROLES` con el mismo
  `COD_PROCESO_SISTEMA_CONTROL`) — ninguno conectado a `COLOR_WEB`. El desarrollador confirmó no
  tocarlos: se agregan controles nuevos, sin reusar ni limpiar los existentes.
- El patrón de referencia real (`abm/estados_lugares`, 1111111468) usa 3 piezas: un HTMLBOX con
  `<input type="color" id="favcolor">` nativo, un `INPUT TEXT` visible (`CODIGO_COLOR`,
  `CAMPO=COLOR_WEB`) que muestra el hex, y un `INPUT HIDDEN` (`COLOR_WEB`, `CAMPO=COLOR_WEB`) que
  es el que el ABM persiste. Se relevó el historial completo de sus eventos de formulario
  (`PROCESOS_SISTEMAS_EVENTOS`): en la revisión vigente (2026-09-08),
  `FORM_ONBEFOREINSERTRECORD`/`FORM_ONBEFOREUPDATERECORD` quedaron como `return true;` sin copiar
  el valor elegido al hidden — el color se ve pero nunca se guarda. Confirmado con el desarrollador:
  se replica la intención (colorpicker + hidden, sincronizados) pero corrigiendo ese paso, no el
  bug.
- Se descartó el patrón más simple de `abm/estadosparcelas` (un único control tipo 41 COLORPICKER
  con `CAMPO=COLOR_WEB`, sin JS) porque el desarrollador pidió explícitamente el patrón de dos
  controles (colorpicker + hidden) — no es una decisión técnica de este design, es un requisito
  dado.

## Goals / Non-Goals

**Goals:**
- Que elegir un color en cualquiera de los dos ABM lo persista realmente en `COLOR_WEB` al
  insertar o actualizar el registro.
- Precargar el color ya guardado al editar un registro existente.
- Mismo patrón de controles/eventos en ambos formularios, para que sea consistente y fácil de
  mantener.

**Non-Goals:**
- No se corrige el bug de guardado de `abm/estados_lugares` (queda anotado como hallazgo, no como
  tarea de este change).
- No se reutilizan ni se limpian los controles COLORPICKER huérfanos/duplicados ya existentes en
  `abm/estados_deudas`.
- No se agrega validación de formato de color más allá de la que ya da el `<input type="color">`
  nativo del navegador (siempre devuelve un hex de 6 dígitos válido).

## Decisions

**Un solo `INPUT HIDDEN` con `CAMPO=COLOR_WEB`, sin el `INPUT TEXT` visible intermedio que tiene
`abm/estados_lugares`.** Ese texto visible (`CODIGO_COLOR`) no agrega información que el propio
selector de color no muestre ya (el navegador pinta el swatch con el color elegido) — es
redundancia visual del formulario de referencia, no parte de la lógica de guardado en sí. Se
mantiene el mínimo: colorpicker nativo (`COLOR_PICKER_WEB`, ver decisión de tipo de control abajo)
+ hidden (`COLOR_WEB`, INPUT HIDDEN, `CAMPO=COLOR_WEB`).

**Selector nativo vía el tipo de control `COLORPICKER` (tipo 41) de la plataforma, no `HTMLBOX`
con HTML crudo (revisado — decisión original descartada).** La primera versión de este design usaba
un `HTMLBOX` con `<input type="color">` embebido a mano en `TEXTO`, con un id interno separado
(`favcolor_web`) anidado dentro del `HTMLBOX` contenedor (`COLOR_PICKER_WEB`). Al reconsiderarlo:
`COLORPICKER` ya es el tipo de control real de la plataforma para esto — confirmado en el
`color_picker` huérfano de `abm/estados_deudas` y en `slt_color_web` de `abm/estadosparcelas`,
ambos tipo 41, ambos renderizando el mismo `<input type="color">` nativo pero con el marcado/estilo
consistente del resto de los formularios ABM (label, wrapper `form-control`), en vez de HTML libre
sin ese contexto. Se mantiene **sin** `CAMPO` (la decisión de arriba no cambia: el binding sigue
siendo manual vía el `INPUT HIDDEN` + JS, no el binding automático de `abm/estadosparcelas` — el
desarrollador pidió explícitamente mantener el patrón de dos controles, solo cambiar el tipo del
widget visual). Al no depender de `TEXTO`, el propio `<input type="color">` que genera el control
COLORPICKER **es** `COLOR_PICKER_WEB` directamente — ya no hay un id interno separado
(`favcolor_web` desaparece); todo evento que antes apuntaba a `#favcolor_web` pasa a apuntar a
`#COLOR_PICKER_WEB`.

**Formato guardado: hex sin `#` (6 dígitos), igual que el resto de las columnas `COLOR_WEB` del
sistema (`ESTADOS_PARCELA.COLOR_WEB`, y las que agregó el change ya archivado sobre
`ESTADOS_DEUDAS`/`TIPOS_CONTRATOS`).** El `<input type="color">` nativo siempre devuelve
`#rrggbb`; el JS le saca el `#` antes de copiarlo al hidden, igual que hace
`FORM_SCRIPTS`/`FORM_ONBEFOREINSERTRECORD` de `abm/estados_lugares` (esa parte del patrón de
referencia sí es correcta, se mantiene igual).

**IDs de control:** `COLOR_PICKER_WEB` (COLORPICKER, tipo 41, sin `CAMPO`) y `COLOR_WEB` (INPUT
HIDDEN, `CAMPO=COLOR_WEB`), iguales en ambos formularios — mismo naming, cada uno en su propio
namespace de formulario (no hay colisión entre `abm/estados_deudas` y `abm/tipos_contratos`, ni con
el `color_picker`/`CODIGO_COLOR`/`COLOR_WEB` de `abm/estados_lugares`, que es un formulario
distinto, ni con el `color_picker` huérfano ya existente dentro de `abm/estados_deudas` — nombres
distintos, `COLOR_PICKER_WEB` vs `color_picker`).

**Eventos de formulario, no de control.** El sync vive en `FORM_SCRIPTS` (bind del `input` de
`#COLOR_PICKER_WEB`), `FORM_ONLOADRECORD` (precarga) y `FORM_ONBEFOREINSERTRECORD`/
`FORM_ONBEFOREUPDATERECORD` (commit al hidden antes de guardar) — mismo esquema de eventos que
usa `abm/estados_lugares`, vía `crear_evento_formulario`.

## Risks / Trade-offs

- [Copiar la estructura de `abm/estados_lugares` sin copiar su bug depende de acordarse de incluir
  la línea de sync en `FORM_ONBEFOREINSERTRECORD`/`FORM_ONBEFOREUPDATERECORD` — es exactamente el
  paso que se perdió ahí] → Mitigación: `tasks.md` lo deja como criterio de verificación explícito
  (probar que el color efectivamente persiste, no solo que se ve en el picker).
- [Los controles COLORPICKER huérfanos ya existentes en `abm/estados_deudas` pueden confundir a un
  desarrollador futuro que no sepa cuál es el vigente] → Mitigación: documentado acá y en
  proposal.md - Impact; no se resuelve en este change por decisión explícita del desarrollador.
