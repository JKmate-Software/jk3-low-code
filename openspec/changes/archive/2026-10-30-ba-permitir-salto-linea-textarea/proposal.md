**Tarea JKmate:** #6532 -- Permitir salto de linea con Enter en todos los textarea

## Why

Los `TEXTAREA` del sistema (tipo de control nativo, `COD_TIPO_CONTROL=5`) no insertan un salto de
línea cuando el usuario presiona Enter, mientras que un `<textarea>` HTML crudo embebido a mano en un
HTMLBOX (caso `editar-descripcion`, modal de `misTareas`) sí lo hace correctamente. Esta
inconsistencia rompe la expectativa básica de edición de texto multilínea y obliga a los usuarios a
usar atajos (Shift+Enter, pegar texto con saltos ya puestos) para lograr algo que debería funcionar
con solo Enter.

## What Changes

- Identificar el mecanismo (handler de teclado o config de control) que intercepta/anula Enter en los
  `TEXTAREA` nativos de JK3 y corregirlo para que Enter inserte un salto de línea normal.
- Verificar que el salto de línea se persiste tal cual al guardar (sin perderse ni convertirse en
  espacio) en el dato que viaja al webservice de guardado.
- Si el mecanismo es común a todos los `TEXTAREA` del sistema (no específico de `misTareas`), la
  corrección se aplica en ese punto común para que beneficie a todos los formularios que usan el tipo
  de control `TEXTAREA`, no solo a `descripcionAEA`.
- No se toca el `<textarea>` de `editar-descripcion` (HTML crudo en HTMLBOX): ya funciona
  correctamente y sirve como referencia de comportamiento esperado.

## Capabilities

### New Capabilities
- `misTareas/salto-linea-textarea`: comportamiento de Enter dentro del control `TEXTAREA` nativo de
  JK3 (reproducible en `descripcionAEA` del modal de alta/edición de tarea de `misTareas`), que debe
  insertar un salto de línea en vez de ser ignorado o disparar otra acción.

### Modified Capabilities
(ninguna — no hay specs existentes sobre el comportamiento de teclado de `TEXTAREA`)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/` — control `descripcionAEA`
  (`COD_PROCESO_SISTEMA_CONTROL=17042468`, modal de alta/edición de tarea). La causa raíz puede estar
  en un handler de teclado compartido por todos los controles `TEXTAREA` del sistema, fuera de los
  archivos propios de este formulario (API/eventos de `misTareas` no muestran ningún `keydown`/
  `keypress` atado a `TEXTAREA` o a `.form-control` en general) — localizar ese punto es la primera
  tarea de implementación, antes de tocar nada.
- **Tools MCP**: ninguna de estructura de formulario (no se agrega/mueve/elimina ningún control). Si
  la corrección termina siendo JS de un evento ya existente, se edita el `.js` directo en `eventos/`;
  si requiere un evento nuevo, se usa `crear_evento_control`/`crear_evento_formulario`.
- **Cambios de BD**: sin cambios de esquema (no hay tarea de BD en este change).
- **Dependencias nuevas**: ninguna — no se usa ningún webservice/browser/reporte nuevo.
- **Otros formularios**: si la causa raíz es un mecanismo global (no exclusivo de `misTareas`), el
  fix beneficia a todos los formularios del sistema con controles `TEXTAREA` — no se relevó cada uno
  individualmente porque el repo usa checkout por desarrollador (`JK3-ADA/Forms/` solo monta lo que
  ya se tomó en esta instancia).
