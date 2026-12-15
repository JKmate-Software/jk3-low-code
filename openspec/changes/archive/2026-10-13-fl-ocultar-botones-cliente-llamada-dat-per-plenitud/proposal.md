**Tarea JKmate:** #6320 -- Ocultar botones Crear/Modificar cliente en llamada_dat_per con PRJ_PLENITUD

## Why

En la instalación PRJ_PLENITUD, el formulario Llamadas Datos Personales (`llamada_dat_per`) permite
hoy crear y modificar el cliente/solicitante desde los botones de esta pantalla, lo que genera
confusión al operador porque para ese cliente esa operación no corresponde hacerse desde acá.

## What Changes

- En el formulario `llamada_dat_per` (abm), ocultar los tres botones de alta/edición de
  cliente/solicitante cuando la instalación activa sea `PRJ_PLENITUD`, usando el patrón multi-tenant
  por precompilador (`existePrecompilador("PRJ_PLENITUD")`), igual que el bloqueo ya aplicado a otro
  control en `funeraria_datos_generales` (`bloqueo-tipo-servicio-por-instalacion`):
  - `btnNuevoSolicitante` ("Crear Cliente" sobre el solicitante -- abre el modal `clientes_resumido`
    en modo alta o edición según si ya hay un código de solicitante cargado).
  - `btnNuevoCliente` ("Crear Cliente" sobre el cliente -- mismo modal, en modo alta o edición según
    si ya hay un código de cliente cargado).
  - `btnModDifunto` ("Mod. Cliente"/"Modificar cliente" -- botón de edición del cliente ya asociado al
    difunto, contenido en `divModDifunto`).
- En cualquier otra instalación, los tres botones siguen funcionando sin cambios de comportamiento.
- No se modifica la lógica de creación/edición de cliente en sí (el modal `clientes_resumido`, ni los
  webservices que invoca), solo la visibilidad de estos tres botones.

## Capabilities

### New Capabilities
- `llamada_dat_per/ocultar-botones-cliente-por-instalacion`: reglas de visibilidad de los botones de
  alta/edición de cliente/solicitante según la instalación (precompilador) activa.

### Modified Capabilities
(ninguna -- es la primera spec de este formulario en este repo)

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/100384994-llamada_dat_per/` -- evento de formulario
  `onLoad` (`eventos/100384994-FORM_ONLOAD.js`), que ya tiene un bloque equivalente
  `if (existePrecompilador("PRJ_AREVALO")) {...}` ocultando otros controles de la sección cliente; los
  controles a ocultar son `btnNuevoSolicitante` (`COD_PROCESO_SISTEMA_CONTROL` 11258140),
  `btnNuevoCliente` (`COD_PROCESO_SISTEMA_CONTROL` 11258146) y `btnModDifunto`
  (`COD_PROCESO_SISTEMA_CONTROL` 11258173, dentro del panel `divModDifunto`,
  `COD_PROCESO_SISTEMA_CONTROL` 11258172). `divModDifunto`/`btnModDifunto` ya alternan visibilidad en
  otra lógica existente (`eventos/100384994-10038922-CONTROL_FORM_10038922_CLICK.js` y
  `eventos/100384994-FORM_SCRIPTS.js`, vía `addClass("d-none")`/`removeClass("d-none")`), por lo que
  ocultarlo para PRJ_PLENITUD tiene que convivir con esa lógica sin reactivarlo.
- **Tools MCP:** ninguna de estructura (no se crea/modifica/mueve/elimina ningún control) -- el cambio
  es enteramente de comportamiento JS dentro de un evento ya existente
  (`eventos/100384994-FORM_ONLOAD.js`), editable directo por archivo.
- **Cambios de BD:** sin cambios de esquema. No se modifica ningún procedure/tabla.
- **Dependencias nuevas:** ninguna a declarar en `dependencias/dependencias.json`.
