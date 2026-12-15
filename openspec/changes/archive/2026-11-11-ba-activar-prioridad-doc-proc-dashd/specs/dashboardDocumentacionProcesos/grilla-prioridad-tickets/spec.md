## MODIFIED Requirements

### Requirement: Origen de datos real de la grilla
La grilla principal de la vista "Prioridad por tickets" (`GRID_PRIORIDAD_DOC_PROC`) SHALL obtener sus
filas invocando `WebserviceJKMT.Ejecutar('PROC_GET_PROCESOS_DASHD', { P_DUMMY: 1 }, ...)` desde
`eventos/170771186-FORM_onLoad.js`, sin usar ningún array de data ficticia ni
`fetch`/`XMLHttpRequest`/`$.ajax` directos.

#### Scenario: Carga de la grilla al abrir la vista
- **WHEN** el usuario entra a la vista "Prioridad por tickets"
- **THEN** la grilla se puebla con el resultado de `PROC_GET_PROCESOS_DASHD`, sin rastros del array
  `mockGridPrioridadDocProc`

#### Scenario: Error al consultar el procedure
- **WHEN** `WebserviceJKMT.Ejecutar('PROC_GET_PROCESOS_DASHD', ...)` devuelve error
- **THEN** se oculta el spinner de carga de la grilla y se muestra un `BSAlert` indicando el error,
  sin dejar la grilla en estado de carga infinita

### Requirement: Badges de estado de documentación
Las columnas "Guía usuario", "Guía técnica" y "Video" SHALL mostrar el texto del estado ("Publicada",
"Borrador", "Falta") coloreado según el estado, sin badge ni fondo de color, reusando las clases
Bootstrap `text-success`/`text-warning`/`text-danger` (mismo patrón de reuso que `ESTILOS_PRIORIDAD`
en `Plantillas/Portal de Tickets/plantilla.js` para colores sin clase `text-*` propia), y ese estado
SHALL reflejar la cabecera (`ARTICULOS_HELPDESK`) y sus versiones (`ARTICULOS_HELPDESK_VERSIONES`)
reales para el proceso de cada fila: "Falta" si no existe ningún artículo de esa audiencia para el
proceso, "Borrador" si existe artículo pero ninguna de sus versiones está publicada, "Publicada" si
al menos una versión de ese artículo tiene `ESTADO = 'Publicado'`.

#### Scenario: Guía de usuario publicada
- **WHEN** el proceso tiene un artículo en `ARTICULOS_HELPDESK` con `AUDIENCIA` 0 o 2 y al menos una
  fila en `ARTICULOS_HELPDESK_VERSIONES` con `ESTADO = 'Publicado'`
- **THEN** la columna "Guía usuario" muestra el texto "Publicada" en verde (`text-success`), sin badge

#### Scenario: Guía técnica en borrador
- **WHEN** el proceso tiene un artículo en `ARTICULOS_HELPDESK` con `AUDIENCIA` 1 o 2, pero ninguna de
  sus versiones en `ARTICULOS_HELPDESK_VERSIONES` tiene `ESTADO = 'Publicado'`
- **THEN** la columna "Guía técnica" muestra el texto "Borrador" en amarillo (`text-warning`), sin
  badge

#### Scenario: Video faltante
- **WHEN** el proceso no tiene ningún artículo en `ARTICULOS_HELPDESK` con `URL_VIDEO` cargado
- **THEN** la columna "Video" muestra el texto "Falta" en rojo (`text-danger`), sin badge

## ADDED Requirements

### Requirement: Columna Módulo
La columna de grilla `CONTROL_GRID_PRIORIDAD_4` (campo `MODULO`) SHALL mostrar el título "Módulo",
consistente con el dato que expone (módulo del sistema al que pertenece el proceso), y no "Consultas
de uso" ni ninguna otra etiqueta que sugiera una métrica de uso inexistente en el modelo de datos.

#### Scenario: Título de la columna
- **WHEN** el usuario ve la grilla "Prioridad por tickets"
- **THEN** la cuarta columna tiene el encabezado "Módulo" y muestra el módulo real del proceso (p. ej.
  "Ventas", "Compras")

### Requirement: Cálculo de prioridad por falta de documentación
La columna `PRIORIDAD` SHALL combinar el ranking del proceso por `TICKETS_30D` con la cantidad de
guías (`GUIA_USUARIO`, `GUIA_TECNICA`, `VIDEO`) que no estén en estado "Publicada", sumando un nivel
de prioridad por cada guía faltante o en borrador, sin distinguir entre las 3.

#### Scenario: Falta una sola guía
- **WHEN** un proceso tiene `GUIA_USUARIO` y `GUIA_TECNICA` publicadas pero `VIDEO` en "Falta"
- **THEN** su nivel de prioridad es uno más alto que el que le correspondería solo por su ranking de
  `TICKETS_30D`

#### Scenario: Faltan las 3 guías
- **WHEN** un proceso tiene `GUIA_USUARIO`, `GUIA_TECNICA` y `VIDEO` en "Falta"
- **THEN** su nivel de prioridad sube en 3 respecto del que le correspondería solo por ranking de
  `TICKETS_30D` (tope `CRITICA`)
