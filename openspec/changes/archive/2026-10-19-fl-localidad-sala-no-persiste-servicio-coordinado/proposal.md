**Tarea JKmate:** #6356 -- Localidad de sala no persiste en servicio coordinado (ser_sala)

## Why

En el formulario Ser Sala (`100385005-ser_sala`), la localidad elegida para el servicio coordinado
(`COD_LOCALIDAD_SALA_SEP`) se guarda correctamente en la base, pero al reabrir un servicio ya cargado
el control `localidadsala` no retiene ese valor: lo pinta y casi de inmediato lo pierde o lo sobrescribe
con un dato distinto. Si el usuario no nota el campo vacío/incorrecto y guarda desde ahí, se sobrescribe
el valor existente, perdiendo el dato real del servicio.

## What Changes

- Corregir la secuencia de eventos que pinta el control `localidadsala` al reabrir un servicio
  coordinado existente, para que conserve el valor guardado (`COD_LOCALIDAD_SALA_SEP`) en vez de que
  un evento posterior lo sobrescriba con la localidad genérica del domicilio de la sala
  (`COD_LOCALIDAD_SALA`, resuelta por `Get_Datos_Sala` vía `DOMICILIO_COMPLETO_TODOS_PARAM`).
- No se modifica ningún stored procedure ni estructura de base: el dato ya persiste bien en el
  guardado inicial (confirmado) — el problema es exclusivamente de JS cliente (orden/condición de
  pintado de eventos).

## Capabilities

### New Capabilities
- `ser_sala/localidad-sala-servicio-coordinado`: comportamiento esperado del control `localidadsala`
  al cargar y reabrir un servicio coordinado — qué valor debe mostrar y de qué fuente, y qué eventos
  no deben pisarlo.

### Modified Capabilities
(ninguna — no hay spec existente para este comportamiento)

## Impact

- **Código/formulario afectado**: `100385005-ser_sala` (JK3, instancia PLENITEST).
  - `eventos/100385005-FORM_SCRIPTS.js` — función `cargarGrid()`: pinta `localidadsala` con
    `COD_LOCALIDAD_SALA_SEP`/`LOCALIDAD_SALA_SEP` (vía `Get_Detalle_Ser_Sep`) y, en el mismo callback,
    si `COD_SALA` no es null, repinta `ddlSal` llamando `JKSelectInstances["ddlSal"].selectItem(...)`
    (vía un segundo llamado a `Get_Datos_Sala`).
  - `eventos/100385005-100381311-DDLSAL_ONSELECTITEM.js` — evento `ONSELECTITEM` del control `ddlSal`:
    llama a `Get_Datos_Sala` y, si la respuesta trae `COD_LOCALIDAD_SALA`/`LOCALIDAD` (la localidad del
    domicilio de la sala, no la del servicio), pisa y deshabilita `localidadsala` con ese valor.
- **Tools MCP para el cambio estructural**: ninguna tool de estructura (`crear_control`,
  `modificar_control`, etc.) — el fix es edición directa del `.js` de un evento ya existente
  (`eventos/100385005-FORM_SCRIPTS.js` y/o `eventos/100385005-100381311-DDLSAL_ONSELECTITEM.js`),
  permitido sin pasar por tools MCP de estructura.
- **Cambios de BD**: sin cambios de esquema. No hay tareas de BD en este change.
- **Dependencias nuevas**: ninguna — los webservices involucrados (`Get_Detalle_Ser_Sep`,
  `Get_Datos_Sala`) ya están declarados en `dependencias/dependencias.json`.
