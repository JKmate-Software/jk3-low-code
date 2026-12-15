## Why

El change archivado `2026-09-21-fl-mensaje-guardado-destino-final` (Tarea JKmate #6087) modificó,
dentro de `guardarF()` en `funeraria_des_fin`, la rama gateada por
`existePrecompilador("PRJ_SANTA_ROSA")` para que el mensaje distinga alta ("Alta destino final: ...
- Fecha salida compromiso: ... - Fecha logística salida: ...") de modificación ("Modificar destino
final"). Antes de ese change, esa rama insertaba siempre el mismo texto fijo "Modificar destino
final", sin distinguir alta de modificación.

El desarrollador aclaró que esa rama de PRJ_SANTA_ROSA no debía tocarse: Santa Rosa ya tenía su
propia forma de insertar el mensaje (el texto fijo, sin distinguir alta de modificación) y debe
quedar exactamente como estaba antes del change #6087. Lo que en realidad se pidió es que el
mensaje diferenciado (alta vs. modificación, con destino y fechas) se inserte para el RESTO de los
precompiladores -- no para Santa Rosa.

## What Changes

- Revertir, dentro del `if (existePrecompilador("PRJ_SANTA_ROSA"))` de `guardarF()`, al
  comportamiento previo al change #6087: el mensaje insertado vuelve a ser siempre el texto fijo
  "Modificar destino final" (sin distinguir alta de modificación).
- Agregar un `else` (para cualquier precompilador que no sea PRJ_SANTA_ROSA, o ausencia de
  precompilador) que ejecute la lógica de mensaje diferenciado que hoy vive dentro del `if` de
  Santa Rosa: alta ("Alta destino final: ... - Fecha salida compromiso: ... - Fecha logística
  salida: ...") vs. modificación ("Modificar destino final"), usando la misma condición
  `esAltaDestinoFinal`.
- Sin cambios en el webservice (`Insertar_Mensaje_x_Fuente`) ni en `agregarMensajeModSepelio`.
- Sin generalizar a otros formularios -- descartado explícitamente, fuera de alcance.

## Capabilities

### Modified Capabilities
- `funeraria_des_fin/mensaje-guardado-destino-final`: el mensaje diferenciado (alta/modificación)
  deja de aplicar bajo PRJ_SANTA_ROSA y pasa a aplicar para cualquier otro precompilador (o
  ninguno).

### Added Capabilities
- `funeraria_des_fin/mensaje-guardado-destino-final` (rama PRJ_SANTA_ROSA): formaliza que, bajo
  PRJ_SANTA_ROSA, el mensaje sigue siendo siempre el texto fijo "Modificar destino final" --
  comportamiento preexistente al change #6087, ahora explícito porque pasa a ser el caso
  contrastante.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/100384967-funeraria_des_fin/eventos/100384967-FORM_SCRIPTS.js`,
  función `guardarF()`. Esta vez sí se modifica el contenido de la rama
  `existePrecompilador("PRJ_SANTA_ROSA")` (se simplifica al texto fijo), y se agrega el `else` con
  la lógica de mensaje diferenciado que hoy tiene Santa Rosa.
- **Tools MCP para el cambio estructural**: ninguna -- edición de código de un evento ya existente.
- **Cambios de BD**: sin cambios de esquema, mismo webservice y función compartida ya usados hoy.
- **Dependencias nuevas**: ninguna.
