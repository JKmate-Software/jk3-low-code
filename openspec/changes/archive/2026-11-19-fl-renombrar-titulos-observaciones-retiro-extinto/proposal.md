**Tarea JKmate:** #6876 -- Renombrar títulos en observacionesRetiroExtinto: panel "Datos del servicio" y búsqueda "Indumentaria"

## Why

Dos títulos de `observacionesRetiroExtinto` no describen bien su contenido para el usuario final:
el primer panel se llama "Encabezado" (término técnico) cuando lo que muestra son los datos del
servicio de sepelio, y el buscador de la modal "Agregar indumentaria" se llama "Articulo" cuando lo
que se elige es una indumentaria.

## What Changes

- `PANEL_ENCABEZADO` (11258290, PANEL): `TITULO` "Encabezado" -> "Datos del servicio".
- `MODAL_INDUM_ARTICULO` (11258318, INPUT SEARCH, dentro de `MODAL_AGREGAR_INDUMENTARIA`):
  `TITULO` "Articulo" -> "Indumentaria".
- Mensaje de validación de `agregarIndumentariaDesdeModal()` (`FORM_SCRIPTS.js`): "Elegi un articulo
  de indumentaria." -> "Elegi una indumentaria." (agregado a pedido del desarrollador durante apply).
- Fuera de eso, solo cambian los títulos visibles: no cambian `ID`, eventos (`MODAL_INDUM_ARTICULO_CLICKBUSCAR` /
  `MODAL_INDUM_ARTICULO_CLICKLIMPIAR`), el browser `BrowserIndumentariaFormIndumentaria` ni ningún
  otro título del formulario.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `observaciones_retiro_extinto/registro-control-retiro-obito`: se agrega el requirement del título
  del panel de datos del servicio.
- `observaciones_retiro_extinto/registro-indumentaria-retiro`: se agrega el requirement de la
  etiqueta del buscador de la modal de carga.

## Impact

- **Formulario:** `JK3-ADA/Forms/1125813958-observacionesRetiroExtinto/` (codProceso 1125813958).
- **Tools MCP:** `modificar_control` sobre 11258290 y 11258318 (solo `TITULO`), luego
  `compilar_y_previsualizar`.
- **Base de datos:** sin cambios de esquema.
- **Dependencias:** ninguna nueva en `dependencias/dependencias.json`.
- **Eventos JS:** solo el texto de un `BSAlert` en `eventos/1125813958-FORM_SCRIPTS.js`. Ningún
  código referencia el texto de estos títulos (verificado en la task 1.1).
- **Relación con otro change:** `MODAL_INDUM_ARTICULO` lo creó el change activo
  `fl-modal-carga-indumentaria-mobile` (tarea #6851), que todavía tiene tasks pendientes (grupo 5).
  El control ya existe en DESARROLLO, así que este change se puede aplicar sin esperar. Conviene
  archivar `fl-modal-carga-indumentaria-mobile` antes que este: su delta trae el requirement de la
  modal al que se refiere el requirement agregado acá.
