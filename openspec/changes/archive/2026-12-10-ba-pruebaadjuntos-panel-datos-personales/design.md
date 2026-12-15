## Context

`abm/pruebaAdjuntos` ya expone `_usuario` como objeto global client-side (usado hoy en
`eventos/170421180-FORM_SCRIPTS.js` para leer `_usuario.ALIAS`/`_usuario.COLOR_PERFIL_JK`), y
`api/apiJKMT.js:1547` ya consulta `_usuario.ES_ADMIN == 1` en otro contexto del mismo formulario --
no hace falta ningún webservice nuevo para resolver el admin-check. El formulario ya tiene
`eventos/170421180-FORM_onLoad.js`, así que la condición de visibilidad se agrega ahí (evento
existente, no uno nuevo). Ver proposal.md para la motivación completa.

## Goals / Non-Goals

**Goals:**
- Definir el tipo de control a usar para los 4 campos nuevos y cómo quedan "bloqueados".
- Definir en qué evento va la lógica de ocultar el panel de `#PERFIL_FOTO` y cómo precargar los
  valores ficticios de los 4 campos nuevos.

**Non-Goals:**
- No se diseña persistencia de estos datos (fuera de alcance de la tarea).
- No se rediseña el prototipo de recorte de imagen en sí (`#PERFIL_FOTO` y su modal) más allá del
  ancho y la visibilidad del panel que lo contiene.

## Decisions

- **Tipo de control de los 4 campos nuevos**: `INPUT` (texto) para Nombre/Alias/Email e `INPUT`
  numérico para Teléfono, con la propiedad de solo-lectura nativa del control (no deshabilitado
  vía `.prop("disabled", true)` en JS). La tarea pide explícitamente "controles tipo input"
  precargados y bloqueados -- no un control `STATIC` (como se usó en
  `actualizardatos/campos-no-editables-datos-personales` para otro formulario, un caso distinto
  donde el objetivo era corregir una inconsistencia visual de inputs ya existentes). Al ser
  controles nuevos creados directamente como solo-lectura, no aplica esa inconsistencia.
- **Precarga de valores ficticios**: se fijan como `propiedades.VALOR`/equivalente al crear cada
  control vía `crear_control` (no requiere JS de `onLoad` para precargarlos).
- **Visibilidad condicional de `#PERFIL_FOTO`**: se agrega al evento ya existente
  `eventos/170421180-FORM_onLoad.js` un chequeo `if (_usuario.ES_ADMIN == 1) { ... } else { $(...).hide(); }`
  sobre el panel contenedor, siguiendo el mismo patrón ya usado en `api/apiJKMT.js:1547` del mismo
  formulario. No se crea un evento nuevo.
- **RESPONSIVE de ambos paneles**: se fija a `col-12` vía `modificar_control` sobre cada panel
  contenedor (propiedad `RESPONSIVE`), sin tocar estilos en línea.

## Risks / Trade-offs

- [El bloqueo de los 4 campos depende de que el tipo de control `INPUT` soporte una propiedad
  nativa de solo-lectura en el esquema de este formulario] → Mitigación: confirmar contra
  `skills/esquema-controles.json` el nombre exacto de esa propiedad antes de llamar a
  `crear_control`; si no existiera tal propiedad, usar `readonly` HTML estándar del control en vez
  de alternativas con JS.
- [Ocultar `#PERFIL_FOTO` solo con `.hide()` en `onLoad` deja el markup en el DOM] → Aceptado: es
  consistente con el alcance de prototipo descartable (sin requisito de seguridad real sobre ese
  contenido).
