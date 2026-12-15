## MODIFIED Requirements

### Requirement: Origen de datos real de la grilla
La grilla principal de la vista "Prioridad por tickets" (`GRID_PRIORIDAD_DOC_PROC`) SHALL obtener sus
filas de un array de data ficticia definido en `eventos/170771186-FORM_onLoad.js`, sin invocar
`WebserviceJKMT.Ejecutar()` contra `PROC_GET_PROCESOS_DASHD` ni ningún otro webservice, y sin usar
`fetch`/`XMLHttpRequest`/`$.ajax` directos.

#### Scenario: Carga de la grilla al abrir la vista
- **WHEN** el usuario entra a la vista "Prioridad por tickets"
- **THEN** la grilla se puebla con el array de data ficticia definido en el JS del formulario, sin
  disparar ninguna llamada de red a `PROC_GET_PROCESOS_DASHD`

### Requirement: Badges de estado de documentación
Las columnas "Guía usuario", "Guía técnica" y "Video" SHALL mostrar el texto del estado ("Publicada",
"Borrador", "Falta") coloreado según el estado, sin badge ni fondo de color, reusando las clases
Bootstrap `text-success`/`text-warning`/`text-danger` (mismo patrón de reuso que `ESTILOS_PRIORIDAD`
en `Plantillas/Portal de Tickets/plantilla.js` para colores sin clase `text-*` propia).

#### Scenario: Guía de usuario publicada
- **WHEN** el valor de guía de usuario del proceso es "Publicada"
- **THEN** la columna "Guía usuario" muestra el texto "Publicada" en verde (`text-success`), sin badge

#### Scenario: Guía técnica en borrador
- **WHEN** el valor de guía técnica del proceso es "Borrador"
- **THEN** la columna "Guía técnica" muestra el texto "Borrador" en amarillo (`text-warning`), sin badge

#### Scenario: Video faltante
- **WHEN** el valor de video del proceso es "Falta"
- **THEN** la columna "Video" muestra el texto "Falta" en rojo (`text-danger`), sin badge

## ADDED Requirements

### Requirement: Ancho de la columna contenedora de la grilla
La columna que contiene `GRID_PRIORIDAD_DOC_PROC` (`COL_GRID_PRIORIDAD_DASHD`) SHALL ocupar el ancho
completo del formulario (`RESPONSIVE col-12`), sin columna vacía al costado.

#### Scenario: Visualización de la grilla a ancho completo
- **WHEN** el usuario está en la vista "Prioridad por tickets"
- **THEN** la grilla "Tickets por proceso" se muestra ocupando todo el ancho horizontal disponible del
  formulario
