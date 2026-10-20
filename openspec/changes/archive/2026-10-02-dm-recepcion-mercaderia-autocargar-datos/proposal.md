## Why

En `recepcion_mercaderia` (1002011643), el operador abre el formulario y, aunque los tres combos
(`perfil`, `tipo_comp`, `talonario`) ya se autocompletan cuando cada uno tiene una única opción,
igual tiene que presionar `BTN_CARGAR_DATOS` para ver las órdenes de compra. Es un clic que no
aporta nada en el caso automático. Además, el filtro del combo `talonario` se arma con
`$("#tipoCbte").val()`, un control que no existe en el formulario, así que la búsqueda manual del
talonario se hace sin el tipo de comprobante elegido.

## What Changes

- Al abrir el formulario, cuando la cadena automática termina con los tres combos con valor
  (perfil desde sesión, tipo de comprobante único y talonario único), la grilla `ORDENES_COMPRAS`
  se carga sola, igual que si se hubiera presionado `BTN_CARGAR_DATOS`.
- La carga automática ocurre una sola vez, solo durante la apertura. Cualquier cambio manual
  posterior de un combo, aunque el talonario se autocomplete, no recarga la grilla: el operador
  sigue usando `BTN_CARGAR_DATOS`, que no cambia y sigue visible.
- Si algún combo no se autocompleta (varias opciones, sin opciones, perfil no viene de sesión), no
  se dispara la carga automática.
- Corrección: el filtro `COD_TIPO_COMPROBANTE` del combo `talonario` toma el valor de `#tipo_comp`
  en vez de `#tipoCbte`, inexistente, en `FORM_ONLOAD` y en `TIPO_COMP_ONSELECTITEM`.

## Capabilities

### New Capabilities
- `recepcion_mercaderia/carga-inicial-combos`: autocompletado de los combos perfil / tipo de
  comprobante / talonario al abrir el formulario, carga automática de la grilla al completarse, y
  filtrado del talonario por el tipo de comprobante seleccionado.

### Modified Capabilities
_(ninguna)_

## Impact

- **Código / formulario afectado** (`JK3-ADA/Forms/1002011643-recepcion_mercaderia/`), solo JS de
  eventos ya existentes:
  - `eventos/1002011643-FORM_SCRIPTS.js`: flag de carga inicial y función que intenta la autocarga;
    `CargarPerfilxUsuario()` desactiva el flag cuando el tipo de comprobante no se autoselecciona.
  - `eventos/1002011643-100202443-TIPO_COMP_ONSELECTITEM.js`: consume el flag y dispara la
    autocarga tras autoseleccionar el talonario; corrección `#tipoCbte` → `#tipo_comp`.
  - `eventos/1002011643-FORM_ONLOAD.js`: corrección `#tipoCbte` → `#tipo_comp`.
- **Tools MCP**: ningún cambio estructural (no hay controles, columnas ni eventos nuevos). Solo
  edición de `.js` de eventos existentes + `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema. Se reutilizan los webservices `getTipoComprXPerfilEmpresa`,
  `getTalonarioXTipoCbte` y los de `CargarDatosGenerales()` sin modificarlos.
- **Dependencias**: ninguna nueva en `dependencias/dependencias.json`.
