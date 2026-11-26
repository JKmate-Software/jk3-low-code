**Tarea JKmate:** #6941 -- Sección plegable "Prospecciones" con descarga CSV en crm_cotizaciones (V_PROSPECTACION_MOVIL)
**Ticket JKmate:** #75074 -- Ver prospectos y cotizaciones perfil supervisor

## Why

Hoy un vendedor no tiene forma de bajar sus propias prospecciones: el único listado,
`abm/crm_prospectossupervisor` (`PROC_GET_PROSPECTOS_SUPERVISOR`), solo devuelve datos si el vendedor
seleccionado es jefe de un equipo (`EQUIPO_VENDEDORES.COD_JEFE_EQUIPO`). Un vendedor común no ve nada
(en jardines-paraguay-test, `VENDEDORCRM`, vendedor 1583, obtiene 0 filas aunque tiene 165
prospecciones). Además ese SP deja afuera el último día del rango y su CSV no escapa comillas. Se
necesita una descarga que sirva a cualquier vendedor, y que a un jefe le sume las de su equipo.

## What Changes

- Nueva sección plegable "Prospecciones" en `abm/crm_cotizaciones`, arriba de los filtros de
  cotizaciones: fecha desde, fecha hasta (por defecto, último mes) y botón "Descargar CSV". Sin grilla:
  el resultado solo se descarga.
- El encabezado de la sección se pliega/despliega con un clic, con flecha y texto de ayuda que lo
  indican. Arranca abierta.
- La descarga trae las prospecciones del vendedor del usuario (`_usuario.COD_VENDEDOR_POR_DEFECTO`) y,
  si ese vendedor es jefe de uno o más equipos, también las de todos los vendedores de esos equipos.
  El filtro de fechas es por `FECHA_HORA` (fecha de la prospección), con el día "hasta" completo.
- `V_PROSPECTACION_MOVIL` se adapta con `CREATE OR ALTER VIEW` (se crea donde no existe; hoy solo
  existe en Jardines Paraguay):
  - Mantiene nombre, orden y significado de sus 19 columnas actuales.
  - `NOMBRE_PROSPECTO`, `EMAIL` y `DOMICILIO` se completan desde `CLIENTES`/`DOMICILIOS` cuando la
    prospección es de un cliente existente (sin `COD_PROSPECTO`); antes salían en NULL.
  - Agrega al final `FECHA_HORA`, `COD_VENDEDOR`, `COD_EQUIPO`, `COD_JEFE_EQUIPO` y `COD_CLIENTE`.
- Nuevo SP de listado `PROC_LIST_PROSPECCIONES_VEND` que lee solo de la vista y resuelve el filtro
  vendedor/jefe y el rango de fechas, expuesto por un webservice del mismo nombre.

## Capabilities

### New Capabilities
- `crm_cotizaciones/descarga-prospecciones-vendedor`: descarga en CSV, desde Cotizaciones, de las
  prospecciones del vendedor (y de su equipo si es jefe) en un rango de fechas, con la sección
  plegable que la contiene.

### Modified Capabilities
(ninguna: `crm_cotizaciones/cierre-venta-cotizacion` no cambia)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/111741610-crm_cotizaciones/` (`abm/crm_cotizaciones`,
  `COD_PROCESO_SISTEMA` 111741610).
  - Controles nuevos: PANEL COLLAPSE (201), dos INPUT DATE (18) y un BUTTON (25), antes de
    `BUSCARCOTIZACION`.
  - Eventos: `eventos/111741610-FORM_SCRIPTS.js` y `eventos/111741610-FORM_ONLOAD.js` (existentes, se
    editan); evento click nuevo del botón.
  - Sin cambios en el listado de cotizaciones (`cargarCotizaciones`, `PROC_GET_COTIZACIONES_VEND_CRM`).
- **Tools MCP**: `crear_control`, `mover_control` (si hace falta), `crear_evento_control`,
  `crear_webservice_desde_procedure` (linkea el webservice), `compilar_y_previsualizar`,
  `capturar_vista_previa_formulario`.
- **Cambios de BD** (scripts en `db-scripts/crm_cotizaciones/pendientes/`):
  - `V_PROSPECTACION_MOVIL`: `CREATE OR ALTER VIEW` (nueva en DESARROLLO y en los clientes que no la
    tienen; alterada en Jardines Paraguay).
  - `PROC_LIST_PROSPECCIONES_VEND`: SP nuevo.
- **Dependencias nuevas** en `dependencias/dependencias.json`: webservice
  `PROC_LIST_PROSPECCIONES_VEND`.
- **Consumidores de objetos existentes modificados**:
  - `V_PROSPECTACION_MOVIL` no es SP/webservice/browser/reporte, así que `JKMT_DONDE_SE_USA` no
    aplica (y no existe en DESARROLLO). Búsqueda manual en jardines-paraguay-test (copia): ningún
    SP, vista, webservice (`METODOS_WEBSERVICES.SSQL`), browser (`FORMULARIOS_BROWSERS.SSQL`),
    reporte (`REPORTES`, `REPORTES_WEB`) ni evento la usa. Si la usa algo, es externo a JK3 (BI,
    consultas a mano). **Riesgo BAJO**: se agregan columnas al final y las existentes solo cambian
    de NULL a un valor en las filas sin prospecto (puede ensancharse el largo de `NOMBRE_PROSPECTO`,
    `EMAIL` y `DOMICILIO`).
- **Todos los clientes**: la vista y el SP viajan por migración al archivar. Tablas usadas verificadas
  en DESARROLLO, jardines-paraguay-test, plenitud-test, medellin-test, valles-unidos-test y
  proteccion-familiar-test (tepic-test no respondió).
