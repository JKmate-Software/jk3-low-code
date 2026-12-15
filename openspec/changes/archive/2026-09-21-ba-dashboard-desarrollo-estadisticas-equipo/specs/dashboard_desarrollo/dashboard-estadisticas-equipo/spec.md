## Purpose

Darle al equipo de desarrollo una pantalla compartida (`abm/dashboardDesarrollo`) con el pulso de
trabajo del equipo -- tickets y tareas cerradas, tendencias, salud del backlog y calidad -- con
datos reales, reutilizando el layout ya resuelto en el mockup de `abm/pruebaAdjuntos`.

## ADDED Requirements

### Requirement: Encabezado estándar del portal
El formulario `abm/dashboardDesarrollo` SHALL mostrar, igual que el resto de los formularios del
portal (p.ej. `abm/misTicketsInterno`), un control `Titulo JK3` con el título de la pantalla y un
breadcrumb seteado en su `FORM_ONLOAD` vía `setBreadcrumb([...])`.

#### Scenario: El formulario muestra título y breadcrumb al cargar
- **WHEN** un usuario abre `abm/dashboardDesarrollo`
- **THEN** se ve un control `Titulo JK3` (`TITULO_DASHBOARD_DESARROLLO`) con el nombre de la
  pantalla, y el breadcrumb queda seteado por el `FORM_ONLOAD` del formulario vía `setBreadcrumb`

### Requirement: Layout del dashboard reutilizado tal cual del mockup
El formulario `abm/dashboardDesarrollo` SHALL reproducir, sin reescritura de su HTML/CSS, el
layout y contenido de los 2 `HTMLBOX` de nivel superior y los 4 `PANEL` (cada uno con un único
`HTMLBOX` adentro) que forman el dashboard en `abm/pruebaAdjuntos` -- responsive, colores y
estructura de cada bloque tal cual el mockup:
`HTMLBOX_STATS_HOY` (tarjetas Tickets Cerrados Hoy / Tareas Cerradas Hoy / Tickets Creados Hoy),
`HTMLBOX_RECONOCIMIENTO_SEMANA` (banner Reconocimiento de la semana), `PANEL_TENDENCIA_7D` con
`HTMLBOX_TENDENCIA_7D` (Cerrados vs. creados - últimos 7 días), `PANEL_TIEMPO_RESOLUCION` con
`HTMLBOX_TIEMPO_RESOLUCION` (7d/30d + Últimas 4 semanas), `PANEL_SALUD_BACKLOG` con
`HTMLBOX_SALUD_BACKLOG` (Salud del backlog) y `PANEL_CALIDAD` con `HTMLBOX_CALIDAD` (Calidad).

#### Scenario: Los 6 bloques del dashboard aparecen con el mismo layout que el mockup
- **WHEN** un usuario abre `abm/dashboardDesarrollo`
- **THEN** ve los mismos 6 bloques (2 htmlbox + 4 panel con htmlbox adentro) con el mismo
  layout/responsive/estilo que en `abm/pruebaAdjuntos`, sin controles ni estilos ad-hoc nuevos por
  fuera de lo que ya trae el mockup

### Requirement: Inicialización de gráficos movida al ciclo de vida del formulario
La plantilla estándar del portal ya carga Chart.js/plugins globalmente, así que -- a diferencia de
`abm/pruebaAdjuntos` (donde cada `HTMLBOX` trae inline tanto el `<script src>` que carga Chart.js
como el `<script>` que arma el gráfico) -- en `abm/dashboardDesarrollo` cada `HTMLBOX` con gráfico
SHALL conservar únicamente su `<canvas>`, sin ningún `<script>` propio, y la lógica de armado de
cada gráfico (instanciar `Chart`, cargar datasets) SHALL vivir en funciones declaradas en
`FORM_SCRIPTS` e invocadas desde `FORM_ONLOAD`.

#### Scenario: Los HTMLBOX de gráficos no traen lógica de armado inline
- **WHEN** se inspecciona el `TEXTO` de `HTMLBOX_TENDENCIA_7D` y `HTMLBOX_TIEMPO_RESOLUCION` en
  `abm/dashboardDesarrollo`
- **THEN** cada uno contiene únicamente el `<canvas>` del gráfico, sin `<script src>` que cargue
  Chart.js/plugins (ya cargados globalmente por la plantilla) ni un `<script>` inline que cree el
  `Chart` con datos hardcodeados

#### Scenario: El onload arma los gráficos con las funciones del formulario
- **WHEN** `abm/dashboardDesarrollo` termina de cargar
- **THEN** `FORM_ONLOAD` invoca las funciones declaradas en `FORM_SCRIPTS` (por ejemplo
  `iniciarGraficoTendencia7d`, `iniciarGraficoTiempoResolucion`) para instanciar cada `Chart` con
  los datos recibidos de los webservices, en vez de depender de un `<script>` embebido en el
  htmlbox

### Requirement: Datos reales por stored procedure, no ficticios
El formulario `abm/dashboardDesarrollo` SHALL poblar los 6 bloques del dashboard con datos reales
obtenidos vía `WebserviceJKMT.Ejecutar` contra 6 stored procedures nuevos invocados desde
`FORM_ONLOAD`, en vez de los valores hardcodeados que trae el mockup de `abm/pruebaAdjuntos`:
`PROC_GET_DASH_DES_RESUMEN` (tarjetas del día), `PROC_GET_DASH_DES_RECONOC` (reconocimiento de la
semana), `PROC_GET_DASH_DES_TENDENCIA` (cerrados vs. creados últimos 7 días),
`PROC_GET_DASH_DES_TIEMPO_RES` (tiempo de resolución 7d/30d y últimas 4 semanas),
`PROC_GET_DASH_DES_BACKLOG` (salud del backlog) y `PROC_GET_DASH_DES_CALIDAD` (% reabiertos y %
dentro de SLA).

#### Scenario: Cada bloque se completa con el resultado de su procedure
- **WHEN** `abm/dashboardDesarrollo` termina de cargar
- **THEN** cada uno de los 6 bloques muestra los valores devueltos por su stored procedure
  correspondiente (listados arriba), no los valores fijos que trae el mockup de
  `abm/pruebaAdjuntos`

#### Scenario: Error de un procedure no rompe el resto del dashboard
- **WHEN** una de las 6 llamadas a `WebserviceJKMT.Ejecutar` falla
- **THEN** se muestra un aviso de error para ese bloque puntual (mismo patrón que
  `PROC_GET_DASH_TICKETS_ADMIN`/`PROC_GET_ACTIVIDAD_RECIENTE` en `abm/misTicketsInterno`) y el
  resto de los bloques que sí resolvieron correctamente se muestran igual
