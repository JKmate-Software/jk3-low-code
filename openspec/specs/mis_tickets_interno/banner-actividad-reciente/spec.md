# banner-actividad-reciente Specification

## Purpose

Define si el panel "Actividad reciente" de `misTicketsInterno` se muestra al usuario y si el
formulario pide sus datos al cargar, para poder ocultarlo temporalmente sin perder el control ni el
webservice que lo alimenta.

## Requirements

### Requirement: Panel "Actividad reciente" oculto
El control `CP1_CONTROL_FORM_17042207` (banner `#banner-notificacion`, "Actividad reciente") del
formulario `170421179-misTicketsInterno` SHALL permanecer inactivo (`ACTIVO: 0`) y no renderizarse en
`form.html`.

#### Scenario: Carga de la página sin el banner
- **WHEN** un usuario abre `abm/misTicketsInterno`
- **THEN** `form.html` no muestra el bloque `#banner-notificacion` ("Actividad reciente")

### Requirement: Sin carga de datos de actividad reciente en el onLoad
El evento `eventos/170421179-FORM_onLoad.js` del formulario `170421179-misTicketsInterno` SHALL NOT
ejecutar `WebserviceJKMT.Ejecutar('PROC_GET_ACTIVIDAD_RECIENTE', ...)` mientras el panel esté oculto.

#### Scenario: onLoad no pide actividad reciente
- **WHEN** se dispara el evento `onLoad` del formulario `misTicketsInterno`
- **THEN** no se invoca `PROC_GET_ACTIVIDAD_RECIENTE` ni se llama a `cargarBanner`
