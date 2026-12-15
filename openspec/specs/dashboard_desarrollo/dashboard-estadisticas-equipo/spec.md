# dashboard-estadisticas-equipo Specification

## Purpose

Darle al equipo de desarrollo una pantalla compartida (`abm/dashboardDesarrollo`) con el pulso de
trabajo del equipo -- tickets y tareas cerradas, tendencias, salud del backlog y calidad -- con
datos reales, reutilizando el layout ya resuelto en el mockup de `abm/pruebaAdjuntos`.

## Requirements

### Requirement: Encabezado estándar del portal
El formulario `abm/dashboardDesarrollo` SHALL mostrar, igual que el resto de los formularios del
portal (p.ej. `abm/misTicketsInterno`), un control `Titulo JK3` con el título de la pantalla y un
breadcrumb seteado en su `FORM_ONLOAD` vía `setBreadcrumb([...])`.

#### Scenario: El formulario muestra título y breadcrumb al cargar
- **WHEN** un usuario abre `abm/dashboardDesarrollo`
- **THEN** se ve un control `Titulo JK3` (`TITULO_DASHBOARD_DESARROLLO`) con el nombre de la
  pantalla, y el breadcrumb queda seteado por el `FORM_ONLOAD` del formulario vía `setBreadcrumb`

### Requirement: Layout del dashboard reutilizado tal cual del mockup
El formulario `abm/dashboardDesarrollo` SHALL reproducir el layout y contenido de los 2 `HTMLBOX`
de nivel superior y los 4 `PANEL` (cada uno con un único `HTMLBOX` adentro) que forman el dashboard
en `abm/pruebaAdjuntos` -- responsive, colores y estructura de cada bloque tal cual el mockup --
con la excepción de 4 bloques (`PANEL_TENDENCIA_7D`, `PANEL_SALUD_BACKLOG`, `PANEL_CALIDAD` y
`PANEL_TIEMPO_RESOLUCION`), que SHALL tener su tamaño/espaciado interno ajustado respecto del
mockup para que el dashboard completo entre sin scroll vertical en resoluciones de desktop estándar
y tablets grandes (ej. iPad landscape):
`HTMLBOX_STATS_HOY` (tarjetas Tickets Cerrados Hoy / Tareas Cerradas Hoy / Tickets Creados Hoy, sin
cambios), `HTMLBOX_RECONOCIMIENTO_SEMANA` (banner Reconocimiento de la semana, sin cambios),
`PANEL_TENDENCIA_7D` con `HTMLBOX_TENDENCIA_7D` (Cerrados vs. creados - últimos 7 días, mismo
contenido con menor altura/espaciado), `PANEL_TIEMPO_RESOLUCION` con `HTMLBOX_TIEMPO_RESOLUCION`
(panel "Tiempo de resolución" rediseñado, ver requirement dedicado), `PANEL_SALUD_BACKLOG` con
`HTMLBOX_SALUD_BACKLOG` (Salud del backlog, texto descriptivo movido a tooltip) y `PANEL_CALIDAD`
con `HTMLBOX_CALIDAD` (Calidad, visualización simplificada y más compacta). Ningún otro bloque del
dashboard (`HTMLBOX_STATS_HOY`, `HTMLBOX_RECONOCIMIENTO_SEMANA`) cambia de contenido o
comportamiento.

#### Scenario: Los 6 bloques del dashboard aparecen con el mismo layout que el mockup
- **WHEN** un usuario abre `abm/dashboardDesarrollo`
- **THEN** ve los mismos 6 bloques (2 htmlbox + 4 panel con htmlbox adentro), con
  `HTMLBOX_STATS_HOY` y `HTMLBOX_RECONOCIMIENTO_SEMANA` idénticos al mockup de
  `abm/pruebaAdjuntos`, y los otros 4 bloques con su contenido equivalente pero tamaño/espaciado
  ajustado

#### Scenario: El dashboard completo entra sin scroll vertical en desktop/tablets grandes
- **WHEN** un usuario abre `abm/dashboardDesarrollo` en una resolución de desktop estándar o en una
  tablet grande (ej. iPad landscape)
- **THEN** los 6 bloques del dashboard son visibles sin necesidad de hacer scroll vertical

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
obtenidos vía `WebserviceJKMT.Ejecutar` contra 6 stored procedures invocados desde `FORM_ONLOAD`:
`PROC_GET_DASH_DES_RESUMEN` (tarjetas del día), `PROC_GET_DASH_DES_RECONOC` (reconocimiento de la
semana), `PROC_GET_DASH_DES_TENDENCIA` (cerrados vs. creados últimos 7 días),
`PROC_GET_DASH_DES_TIEMPO_RES` (tiempo de resolución -- ver requirement dedicado para cómo se
consume su resultado), `PROC_GET_DASH_DES_BACKLOG` (salud del backlog) y
`PROC_GET_DASH_DES_CALIDAD` (% reabiertos y % dentro de SLA). Ninguno de estos 6 procedures cambia
de firma ni de lógica de negocio como parte de este requirement.

#### Scenario: Cada bloque se completa con el resultado de su procedure
- **WHEN** `abm/dashboardDesarrollo` termina de cargar
- **THEN** cada uno de los 6 bloques muestra los valores devueltos por su stored procedure
  correspondiente (listados arriba)

#### Scenario: Error de un procedure no rompe el resto del dashboard
- **WHEN** una de las 6 llamadas a `WebserviceJKMT.Ejecutar` falla
- **THEN** se muestra un aviso de error para ese bloque puntual (mismo patrón que
  `PROC_GET_DASH_TICKETS_ADMIN`/`PROC_GET_ACTIVIDAD_RECIENTE` en `abm/misTicketsInterno`) y el
  resto de los bloques que sí resolvieron correctamente se muestran igual

### Requirement: Panel "Tiempo de resolución" sin switch decorativo
`HTMLBOX_TIEMPO_RESOLUCION` SHALL mostrar el gráfico de 4 barras (S-3, S-2, S-1, Esta semana) con
los valores `PROMEDIO_DIAS_SEMANA_1..4` de `PROC_GET_DASH_DES_TIEMPO_RES`, sin el switch "7D/30D"
que hoy no refiltra ningún dato. En el espacio donde antes estaban los 3 botones del switch SHALL
quedar un elemento vacío del mismo ancho, de forma que el header de este panel quede alineado con
el header de `HTMLBOX_TENDENCIA_7D` (que sí conserva sus 3 botones reales). `PROC_GET_DASH_DES_TIEMPO_RES`
y la forma en que se lo invoca no se modifican.
Además, SHALL incluir una aclaración explícita (tooltip con icono de info, o texto breve bajo el
título) que indique que el gráfico muestra el promedio de días que tardaron en resolverse los
tickets cerrados en cada una de las últimas semanas, de forma que el usuario entienda qué mide la
estadística sin ambigüedad.

#### Scenario: El switch 7D/30D ya no aparece
- **WHEN** un usuario abre `abm/dashboardDesarrollo` y mira el panel "Tiempo de resolución"
- **THEN** no ve ningún botón o control "7D"/"30D", y el gráfico de 4 barras (S-3, S-2, S-1, Esta
  semana) muestra `PROMEDIO_DIAS_SEMANA_1`, `PROMEDIO_DIAS_SEMANA_2`, `PROMEDIO_DIAS_SEMANA_3` y
  `PROMEDIO_DIAS_SEMANA_4` tal como los devuelve `PROC_GET_DASH_DES_TIEMPO_RES`

#### Scenario: El usuario entiende qué mide el gráfico sin ambigüedad
- **WHEN** un usuario abre `abm/dashboardDesarrollo` y mira el panel "Tiempo de resolución"
- **THEN** ve una aclaración (tooltip o texto) que indica explícitamente que el gráfico muestra el
  promedio de días que tardaron en resolverse los tickets cerrados, por semana

#### Scenario: El header del panel queda alineado con el de Tendencia 7D
- **WHEN** un usuario compara visualmente el header de "Tiempo de resolución" con el header de
  "Tickets - Cerrados vs. Creados - últimos 7 días"
- **THEN** ambos headers tienen la misma altura/alineación, porque "Tiempo de resolución" reserva
  un espacio vacío del mismo ancho que los 3 botones del switch de "Tendencia 7D" en lugar de
  omitir ese espacio

### Requirement: Texto descriptivo de "Salud del backlog" en tooltip
`HTMLBOX_SALUD_BACKLOG` SHALL mostrar el texto descriptivo que hoy aparece fijo debajo del gráfico
únicamente dentro de un tooltip (icono de info o hover sobre el título/gráfico), sin ocupar espacio
vertical fijo en el panel.

#### Scenario: El texto descriptivo no aparece fijo debajo del gráfico
- **WHEN** un usuario abre `abm/dashboardDesarrollo` y mira el panel "Salud del backlog"
- **THEN** no ve el texto descriptivo como bloque fijo debajo del gráfico

#### Scenario: El texto descriptivo se puede consultar vía tooltip
- **WHEN** un usuario pasa el mouse sobre el icono de info (o el título/gráfico) de "Salud del
  backlog"
- **THEN** aparece un tooltip con el mismo texto descriptivo que antes estaba fijo

### Requirement: Visualización simplificada de "Calidad"
`HTMLBOX_CALIDAD` SHALL mostrar `% dentro de SLA` y `% Reabiertos` (devueltos por
`PROC_GET_DASH_DES_CALIDAD`, ventana fija de 30 días) en un formato más compacto que las dos barras
de progreso actuales, ocupando menos altura vertical, sin alterar los valores ni la lógica de
cálculo de SLA/reapertura.

#### Scenario: Calidad muestra los mismos valores en formato compacto
- **WHEN** un usuario abre `abm/dashboardDesarrollo` y mira el panel "Calidad"
- **THEN** ve `% dentro de SLA` y `% Reabiertos` tal como los devuelve `PROC_GET_DASH_DES_CALIDAD`,
  en un bloque de menor altura que el de las dos barras de progreso previas
