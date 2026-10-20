**Tarea JKmate:** #6130 -- Bloquear select ajax Tipo de Servicio en Datos Generales para PRJ_PLENITUD

## Why

En la instalación PRJ_PLENITUD, una vez cargado el registro de Datos Generales el valor de Tipo de
Servicio no debe poder modificarse por el usuario -- hoy el control queda editable igual que en el
resto de las instalaciones, lo que permite un cambio de dato que para este cliente no corresponde
permitir.

## What Changes

- En el formulario `funeraria_datos_generales` (abm), deshabilitar el control `ddlTipSer` ("Tipo de
  Servicio", select ajax) cuando la instalación sea `PRJ_PLENITUD`, usando el patrón multi-tenant por
  precompilador (`existePrecompilador("PRJ_PLENITUD")`).
- En cualquier otra instalación, el control sigue editable sin cambios de comportamiento.
- El valor ya cargado de Tipo de Servicio se sigue visualizando correctamente estando bloqueado.

## Capabilities

### New Capabilities
- `funeraria_datos_generales/bloqueo-tipo-servicio-por-instalacion`: reglas de habilitación/
  bloqueo del control Tipo de Servicio según la instalación (precompilador) activa.

### Modified Capabilities
(ninguna -- es la primera spec de este formulario en este repo)

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/1118515015-funeraria_datos_generales/` -- evento
  de formulario `onLoad` (`eventos/1118515015-FORM_ONLOAD.js`), control `ddlTipSer`
  (`COD_PROCESO_SISTEMA_CONTROL` 11185694, select ajax -- reemplaza el `<select>` nativo por un
  `input hidden` + `input` de búsqueda; al deshabilitar hay que cubrir ambos elementos, no solo el
  `<select>` subyacente).
- **Tools MCP:** ninguna de estructura (no se crea/modifica/mueve/elimina ningún control) -- el
  cambio es enteramente de comportamiento JS dentro de un evento ya existente
  (`eventos/1118515015-FORM_ONLOAD.js`), editable directo por archivo.
- **Cambios de BD:** sin cambios de esquema. No se modifica `PROC_GET_TIPO_SERVICIO` ni ningún otro
  procedure/tabla.
- **Dependencias nuevas:** ninguna a declarar en `dependencias/dependencias.json`.
