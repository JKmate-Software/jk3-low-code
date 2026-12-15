# panel-motivo-tickets-datos-reales Specification

## Purpose

Reemplaza el contenido quemado del panel "Motivo de los tickets" por la distribución real de
tickets por tipo (`RECLAMOS.COD_TIPO_TICKET`), con un selector de período propio.

## Requirements

### Requirement: Selector de período propio del panel
El panel "Motivo de los tickets" (`HTMLBOX_PANEL_MOTIVO_TICKETS`) SHALL mostrar, en su `TEXTO`, un
selector con exactamente tres opciones: "Esta semana", "Este mes" y "Todos", con el mismo maquetado
y clases que el selector de vistas del dashboard (`SELECTOR_VISTAS_DASHD`: grupo de botones
`.selector-mostrar-grupo`/`.selector-mostrar-btn`, con toggle de clase `active`), SHALL NOT
implementarse como un `<select>` nativo.

#### Scenario: Selector visible al cargar el panel
- **WHEN** se carga el formulario `abm/dashboardDocumentacionProcesos`
- **THEN** `HTMLBOX_PANEL_MOTIVO_TICKETS` muestra el selector con las opciones "Esta semana", "Este
  mes" y "Todos"

### Requirement: Distribución real de tickets por tipo según período
El panel SHALL mostrar la cantidad y el porcentaje de `RECLAMOS` agrupados directamente por
`COD_TIPO_TICKET` / `TIPOS_TICKET.DESCRIPCION` (todo ticket tiene un `COD_TIPO_TICKET` asignado --
la columna tiene `DEFAULT 9`, por lo que SHALL NOT filtrarse ni excluirse por `COD_PROCESO_SISTEMA`),
calculados sobre el período seleccionado, obtenidos desde un webservice `DATASET_PROCEDURE` asociado
al procedure `PROC_GET_MOTIVO_TICKETS_DASHD`, SHALL NOT contener datos hardcodeados en el HTML del
panel. El procedure SHALL devolver siempre una fila por cada `TIPOS_TICKET` con `ACTIVO = 1`, incluso
con `CANTIDAD`/`PORCENTAJE` en 0 para los tipos sin tickets en el período.

El filtro de período SHALL aplicarse sobre `RECLAMOS.FECHA_HORA` (fecha de **creación** del ticket),
nunca sobre `RECLAMOS.FECHA_HORA_AUDITO` (fecha de la última auditoría/actualización). "Esta semana"
SHALL calcularse como la semana calendario actual: desde el lunes de la semana en curso hasta la
fecha actual (NO "últimos 7 días"). "Este mes" SHALL calcularse desde el día 1 del mes en curso hasta
la fecha actual (NO "últimos 30 días"). "Todos" SHALL NOT aplicar ningún filtro de fecha.

#### Scenario: Cambio de período recalcula la distribución
- **WHEN** el usuario cambia la opción del selector de `HTMLBOX_PANEL_MOTIVO_TICKETS` de "Esta
  semana" a "Este mes"
- **THEN** el panel vuelve a invocar el webservice asociado a `PROC_GET_MOTIVO_TICKETS_DASHD` con el
  nuevo período y actualiza la barra y la leyenda con los datos devueltos

#### Scenario: Siempre se muestran todos los tipos de ticket activos
- **WHEN** en el período seleccionado solo hay tickets de 2 tipos distintos de `TIPOS_TICKET`
- **THEN** el panel muestra un segmento/ítem de leyenda por cada `TIPOS_TICKET` con `ACTIVO = 1`
  (no solo los que tuvieron tickets en el período), mostrando 0% para los tipos sin tickets en ese
  período

#### Scenario: Período sin ningún ticket muestra una barra gris de "sin datos"
- **WHEN** el período seleccionado no tiene ningún `RECLAMO` (todos los tipos en 0%)
- **THEN** la barra se pinta como un único segmento gris (`#ADB5BD`) ocupando el 100% del ancho, en
  vez de una barra vacía o con segmentos de 0% de ancho, mientras la leyenda sigue listando todos
  los tipos en 0%

#### Scenario: Los porcentajes mostrados suman 100%
- **WHEN** el webservice devuelve la distribución de tickets por tipo para un período con al menos
  un `RECLAMO`
- **THEN** la suma de los porcentajes mostrados en la leyenda del panel es 100% (con redondeo
  razonable) y cada porcentaje coincide con el conteo real de `RECLAMOS` de ese tipo sobre el total
  del período (el período sin ningún `RECLAMO` es la excepción documentada en el escenario de
  "barra gris de sin datos", donde todos los porcentajes son 0%)
