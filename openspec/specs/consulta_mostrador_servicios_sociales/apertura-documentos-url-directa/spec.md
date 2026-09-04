# apertura-documentos-url-directa Specification

## Purpose

Define cómo `verarchivo` (columna `ACCION` de la grilla `grddocumentos` en
`abm/ConsultaMostradorServiciosSociales`) debe abrir un documento cuando el valor recibido ya es una
URL absoluta, en vez de una ruta de archivo de red que requiere resolución server-side.

## Requirements

### Requirement: Apertura directa cuando el valor es una URL absoluta
Cuando `verarchivo(ruta)` recibe un `ruta` que empieza con `http://` o `https://`, el sistema SHALL
abrirlo directamente en una ventana nueva (`window.open`), sin invocar la resolución de archivo
server-side (`WebapiJKMT.llamada` con `controlador: "archivos"`, `metodo: "getftp"`) y sin depender
de qué precompilador (`PRJ_FUTURO`, `PRJ_ODONTOS` u otro) esté activo en la instancia.

#### Scenario: ACCION recibe una URL absoluta
- **WHEN** el usuario hace clic en el botón de la columna `ACCION` de `grddocumentos` y el valor
  asociado (`ruta` pasado a `verarchivo`) empieza con `http://` o `https://`
- **THEN** el sistema abre esa URL directamente con `window.open`, sin llamar a
  `WebapiJKMT.llamada` con `metodo: "getftp"`

### Requirement: Comportamiento existente sin cambios para rutas de archivo
Cuando `verarchivo(ruta)` recibe un `ruta` que NO empieza con `http://` ni `https://`, el sistema
SHALL seguir resolviéndolo según las ramas existentes (`PRJ_FUTURO`, `PRJ_ODONTOS`, o el `getftp` con
`FOLDER: "visaciones"` por defecto), sin alterar su comportamiento actual.

#### Scenario: ACCION recibe una ruta de archivo de red
- **WHEN** el usuario hace clic en el botón de la columna `ACCION` de `grddocumentos` y el valor
  asociado (`ruta` pasado a `verarchivo`) NO empieza con `http://` ni `https://`
- **THEN** el sistema sigue el flujo existente de resolución por precompilador
  (`PRJ_FUTURO`/`PRJ_ODONTOS`/`getftp` con `FOLDER: "visaciones"`) sin cambios de comportamiento
