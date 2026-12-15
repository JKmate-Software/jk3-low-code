# grilla-prioridad-tickets Specification

## Purpose

Muestra, con datos reales traídos por webservice, qué procesos generan más carga de tickets y cuáles
no tienen documentación publicada, para que el equipo priorice qué documentar primero.

## Requirements

### Requirement: Origen de datos real de la grilla
La grilla principal de la vista "Prioridad por tickets" (`GRID_PRIORIDAD_DOC_PROC`) SHALL obtener sus
filas invocando `WebserviceJKMT.Ejecutar('PROC_GET_PROCESOS_DASHD', { P_DUMMY: 1 }, ...)` desde
`eventos/170771186-FORM_onLoad.js`, sin usar ningún array de data ficticia ni
`fetch`/`XMLHttpRequest`/`$.ajax` directos. `PROC_GET_PROCESOS_DASHD` SHALL filtrar `PROCESOS_SISTEMAS`
por `JKMTWEB3 = 1`, devolviendo exclusivamente procesos web.

#### Scenario: Carga de la grilla al abrir la vista
- **WHEN** el usuario entra a la vista "Prioridad por tickets"
- **THEN** la grilla se puebla con el resultado de `PROC_GET_PROCESOS_DASHD`, sin rastros del array
  `mockGridPrioridadDocProc`

#### Scenario: Error al consultar el procedure
- **WHEN** `WebserviceJKMT.Ejecutar('PROC_GET_PROCESOS_DASHD', ...)` devuelve error
- **THEN** se oculta el spinner de carga de la grilla y se muestra un `BSAlert` indicando el error,
  sin dejar la grilla en estado de carga infinita

#### Scenario: Proceso de escritorio excluido
- **WHEN** un proceso de `PROCESOS_SISTEMAS` tiene `JKMTWEB3 <> 1` (proceso de escritorio)
- **THEN** `PROC_GET_PROCESOS_DASHD` no incluye ese proceso entre las filas devueltas y, por lo tanto,
  no aparece como fila en `GRID_PRIORIDAD_DOC_PROC`

### Requirement: Columna Proceso sin prefijo "Escritorio: "
La columna "Proceso" de `GRID_PRIORIDAD_DOC_PROC` (campo `RUTA_PROCESO`, pintado por
`eventos/170771186-170772652-GRID_PRIORIDAD_DOC_PROC_ONPINTARCELDA.js`) SHALL mostrar el nombre de
ruta del proceso tal cual lo devuelve `PROC_GET_PROCESOS_DASHD`, sin que el procedure anteponga el
prefijo "Escritorio: " (dado que, al filtrar por `JKMTWEB3 = 1`, todo proceso devuelto es siempre
web).

#### Scenario: Nombre de proceso sin prefijo
- **WHEN** `PROC_GET_PROCESOS_DASHD` devuelve una fila para un proceso web
- **THEN** la columna "Proceso" muestra `RUTA_PROCESO` sin ningún prefijo "Escritorio: " antepuesto

### Requirement: Columnas de la grilla de prioridad
La grilla SHALL mostrar exactamente estas columnas, en este orden: número de fila (#), Proceso (id +
nombre, con el módulo en texto muted/small debajo), Tickets 30 d, Consultas de uso, Guía usuario,
Guía técnica, Video, Prioridad. La columna "Reabiertos" SHALL NOT estar presente.

#### Scenario: Fila de la grilla con todos los datos
- **WHEN** el procedure devuelve una fila para un proceso con tickets en los últimos 30 días
- **THEN** la grilla muestra el número de fila, el id y nombre del proceso con el módulo debajo en
  estilo muted/small, y los valores de tickets 30 días, consultas de uso, las 3 columnas de
  documentación y la prioridad, sin ninguna columna "Reabiertos"

### Requirement: Tendencia de tickets 30 días
La columna "Tickets 30 d" SHALL mostrar el valor numérico junto a un ícono de tendencia de
`lucide-react`: flecha roja hacia arriba si el valor aumentó respecto del período anterior, flecha
verde hacia abajo si disminuyó, o el símbolo "=" si quedó igual. El dato de tendencia SHALL venir
calculado desde el procedure, no calculado en el frontend.

#### Scenario: Proceso con aumento de tickets
- **WHEN** el procedure indica que el proceso tuvo más tickets en los últimos 30 días que en el
  período anterior
- **THEN** la celda muestra el valor junto a una flecha roja hacia arriba

#### Scenario: Proceso con disminución de tickets
- **WHEN** el procedure indica que el proceso tuvo menos tickets en los últimos 30 días que en el
  período anterior
- **THEN** la celda muestra el valor junto a una flecha verde hacia abajo

#### Scenario: Proceso sin cambios en tickets
- **WHEN** el procedure indica que el proceso tuvo la misma cantidad de tickets que en el período
  anterior
- **THEN** la celda muestra el valor junto al símbolo "="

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

### Requirement: Badge y borde de prioridad
La columna "Prioridad" SHALL mostrar un badge con la misma paleta de colores de prioridad usada en
`misTicketsInterno` (plantilla `portal_de_tickets`), según el valor devuelto por el procedure. Cada
fila de la grilla SHALL tener un borde izquierdo coloreado según esa misma prioridad, igual al
comportamiento ya implementado en `misTicketsInterno`.

#### Scenario: Fila de prioridad alta
- **WHEN** el procedure devuelve prioridad "Alta" para un proceso
- **THEN** la fila muestra el badge de prioridad "Alta" y el borde izquierdo con el color de prioridad
  alta de la paleta de `misTicketsInterno`

### Requirement: Ancho de la columna contenedora de la grilla
La columna que contiene `GRID_PRIORIDAD_DOC_PROC` (`COL_GRID_PRIORIDAD_DASHD`) SHALL ocupar el ancho
completo del formulario (`RESPONSIVE col-12`), sin columna vacía al costado.

#### Scenario: Visualización de la grilla a ancho completo
- **WHEN** el usuario está en la vista "Prioridad por tickets"
- **THEN** la grilla "Tickets por proceso" se muestra ocupando todo el ancho horizontal disponible del
  formulario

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

### Requirement: Mensaje de sin resultados en GRID_PRIORIDAD_DOC_PROC
Cuando `PROC_GET_PROCESOS_DASHD` (invocado desde `eventos/170771186-FORM_onLoad.js`) devuelve 0 filas,
`GRID_PRIORIDAD_DOC_PROC` SHALL mostrar el texto "No se encontraron procesos." dentro de un elemento
acotado exclusivamente a esa grilla (selector `$('#GRID_PRIORIDAD_DOC_PROC')` o equivalente, nunca un
selector global compartido con `GRID_CONSULTAR_DOC_PROC`). El mismo mensaje SHALL reaparecer cuando el
usuario filtra con `BUSCAR_PRIORIDAD_DASHD` y el resultado filtrado queda en 0 filas, y SHALL
desaparecer en cuanto vuelva a haber al menos una fila (ya sea por recarga o por cambio del filtro).

#### Scenario: Carga inicial sin datos
- **WHEN** `PROC_GET_PROCESOS_DASHD` devuelve 0 filas en el `onLoad` del formulario
- **THEN** `GRID_PRIORIDAD_DOC_PROC` muestra "No se encontraron procesos." y no muestra ningún mensaje
  dentro de `GRID_CONSULTAR_DOC_PROC`

#### Scenario: Carga inicial con datos
- **WHEN** `PROC_GET_PROCESOS_DASHD` devuelve al menos una fila
- **THEN** `GRID_PRIORIDAD_DOC_PROC` no muestra ningún mensaje de sin resultados

#### Scenario: Filtro sin coincidencias
- **WHEN** el usuario escribe en `BUSCAR_PRIORIDAD_DASHD` un texto que no matchea ninguna fila ya
  cargada
- **THEN** `GRID_PRIORIDAD_DOC_PROC` muestra "No se encontraron procesos."

#### Scenario: Filtro con coincidencias tras estar vacío
- **WHEN** el usuario borra o ajusta el filtro de `BUSCAR_PRIORIDAD_DASHD` y vuelve a haber al menos
  una fila visible
- **THEN** el mensaje de sin resultados de `GRID_PRIORIDAD_DOC_PROC` desaparece

#### Scenario: Sin interferencia entre grillas
- **WHEN** `GRID_PRIORIDAD_DOC_PROC` queda en 0 filas mientras `GRID_CONSULTAR_DOC_PROC` tiene datos
  cargados y visibles
- **THEN** el mensaje de sin resultados aparece únicamente debajo de `GRID_PRIORIDAD_DOC_PROC`, sin
  afectar la visualización de `GRID_CONSULTAR_DOC_PROC`
