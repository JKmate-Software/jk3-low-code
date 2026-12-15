**Tarea JKmate:** #5966 -- Implementar dashboard de estadisticas de equipo (tickets/tareas) segun mockup

## Why

El equipo de desarrollo no tiene hoy una pantalla compartida (tipo pantalla de oficina) con el
pulso de trabajo del equipo -- tickets/tareas cerradas, tendencias, salud del backlog y calidad.
El formulario `abm/pruebaAdjuntos` ya tiene, como mockup funcional hecho con Claude Design, los 2
htmlbox y 4 paneles (con htmlbox adentro) que resuelven exactamente ese contenido y layout, pero
viven pegados a un formulario de prueba, con datos ficticios hardcodeados y el JS de cada gráfico
metido inline dentro del propio htmlbox. Hay que trasladar ese mockup, tal cual está resuelto, al
formulario real `abm/dashboardDesarrollo` -- con el encabezado estándar del portal (breadcrumb +
título), el JS de inicialización de cada gráfico movido al onload del formulario, y datos reales
en vez de ficticios.

## What Changes

- En `abm/dashboardDesarrollo`, agregar el encabezado estándar que ya usan otros formularios del
  portal (`abm/misTicketsInterno`, `abm/dashboardTicketsInterno`): un control `Titulo JK3` con el
  título de la pantalla, y un `setBreadcrumb([...])` en el `FORM_ONLOAD`.
- Migrar a `abm/dashboardDesarrollo`, respetando el layout/responsive y el HTML de cada uno tal
  cual están resueltos en `abm/pruebaAdjuntos` (sin reescritura innecesaria):
  - Los 2 `HTMLBOX` de nivel superior: tarjetas de "Tickets Cerrados Hoy / Tareas Cerradas Hoy /
    Tickets Creados Hoy" y el banner "Reconocimiento de la semana".
  - Los 4 `PANEL` (cada uno con un único `HTMLBOX` adentro): "Cerrados vs. creados - últimos 7
    días", el panel de 7d/30d + "Últimas 4 semanas" (tiempo de resolución), "Salud del backlog" y
    "Calidad".
- A diferencia de `abm/pruebaAdjuntos` (donde el `<script>` de inicialización de cada gráfico
  Chart.js vive inline dentro del propio `HTMLBOX`, junto con el `<script src>` que carga la
  librería), en `abm/dashboardDesarrollo` ese JS de inicialización se mueve al
  `FORM_ONLOAD`/`FORM_SCRIPTS` del formulario: el `HTMLBOX` conserva únicamente el `<canvas>` del
  gráfico, sin volver a cargar Chart.js/plugin por `<script src>` (la plantilla estándar del
  portal ya lo carga globalmente), y el onload arma los datasets con datos reales y crea/actualiza
  cada `Chart`.
- Reemplazar los valores hardcodeados de los 6 bloques (tarjetas, reconocimiento, tendencia 7
  días, tiempo de resolución, salud del backlog, calidad) por datos reales, obtenidos vía
  `WebserviceJKMT.Ejecutar` contra 6 stored procedures nuevos (uno por bloque), siguiendo el
  mismo patrón que los dashboards de tickets existentes (`PROC_GET_DASH_TICKETS_ADMIN`,
  `PROC_GET_DASH_TICKETS_INICIO`, `PROC_GET_CANT_X_PRIORIDAD`, `PROC_GET_ACTIVIDAD_RECIENTE`).
- Ningún cambio en `abm/pruebaAdjuntos`: sigue siendo el mockup de referencia, sin tocar.

## Capabilities

### New Capabilities
- `dashboard_desarrollo/dashboard-estadisticas-equipo`: dashboard de estadísticas del equipo de
  desarrollo (tickets y tareas) en `abm/dashboardDesarrollo`, con encabezado estándar del portal,
  layout reutilizado tal cual del mockup de `abm/pruebaAdjuntos`, inicialización de gráficos desde
  el onload del formulario, y datos reales servidos por procedimientos nuevos.

### Modified Capabilities
(sin capabilities existentes modificadas -- `abm/pruebaAdjuntos` no se toca, solo se usa como
referencia de layout/HTML)

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/170421184-dashboardDesarrollo/` (`abm/dashboardDesarrollo`).
  Formulario actualmente vacío (sin controles ni eventos propios más allá del scaffold). No se
  modifica `JK3-ADA/Forms/170421180-pruebaAdjuntos/` (`abm/pruebaAdjuntos`), solo se lee como
  referencia de layout/HTML/Chart.js ya resuelto.
- **Tools MCP para el cambio estructural:** `crear_control` (título `Titulo JK3`, 2 `HTMLBOX` de
  nivel superior, 4 `PANEL` con su `HTMLBOX` hijo cada uno -- 11 controles en total),
  `crear_evento_formulario` (`FORM_ONLOAD`, y `FORM_SCRIPTS` si las funciones de armado de cada
  gráfico se separan del onload), y `compilar_y_previsualizar` al final de la tanda de cambios.
- **Cambios de BD:** sí. 6 stored procedures nuevos, uno por bloque de datos (resumen del día,
  reconocimiento de la semana, tendencia cerrados vs. creados 7 días, tiempo de resolución
  7d/30d, salud del backlog, calidad). Se escriben como scripts en
  `db-scripts/dashboardDesarrollo/pendientes/` a la espera de confirmación del desarrollador (ver
  `db-scripts/README.md`) -- ningún DDL se ejecuta directo. Tablas involucradas identificadas hoy:
  `RECLAMOS`/`DET_RECLAMOS_CLIENTES`/`RESULTADOS_RECLAMOS`/`ESTADOS_RECLAMOS` (tickets, mismo
  esquema que usan los procedimientos de dashboard de tickets existentes) y `ASIGNACION_JK3`
  (tareas de desarrollador); el detalle exacto de columnas a leer/agregar se termina de confirmar
  al escribir cada script.
- **Dependencias nuevas a declarar en `dependencias.json`:** los 6 webservices nuevos (uno por
  procedimiento) deben quedar linkeados a `abm/dashboardDesarrollo` y declarados en
  `JK3-ADA/Forms/170421184-dashboardDesarrollo/dependencias/dependencias.json` (se linkean solos
  al crearlos con `crear_webservice_desde_procedure`, que además reutiliza si el webservice ya
  existiera).
