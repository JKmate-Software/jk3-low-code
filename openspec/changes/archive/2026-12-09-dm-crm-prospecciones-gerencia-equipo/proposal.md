**Tarea JKmate:** #7105 -- Filtro por gerencia y equipo en la descarga de prospecciones de crm_cotizaciones
**Ticket JKmate:** #75074 -- Ver prospectos y cotizaciones perfil supervisor

## Why

La descarga de prospecciones de `abm/crm_cotizaciones` (change `dm-crm-cotizaciones-prospecciones-csv`)
trae lo del vendedor y, si es jefe, todo lo de sus equipos, sin poder acotarlo. El 03/12 el cliente
sugirió filtrar también por gerente. Hoy un jefe de muchos equipos (en Jardines Paraguay, el 1592
encabeza 34) baja todo junto. Un gerente que no es jefe de ningún equipo (el 4314, gerencia 11, con 3
equipos activos) solo ve lo suyo, aunque la jerarquía `GERENCIAS_VENTAS` -> `EQUIPO_VENDEDORES` ya
existe en la base.

## What Changes

- El alcance de la descarga suma un nivel: además de lo propio y de los equipos donde el vendedor es
  `COD_JEFE_EQUIPO`, entran todos los equipos de las gerencias donde es `COD_VENDEDOR_GERENTE` o
  `COD_VENDEDOR_DIRECTOR`. El SP valida el alcance con el vendedor recibido, no lo resuelve la
  pantalla.
- Dos filtros nuevos en `PANEL_PROSPECCIONES`, en cascada, que solo achican ese alcance:
  - **Gerencia** (`SEL_GERENCIA_PROSP`): "Todas" por defecto.
  - **Equipo** (`SEL_EQUIPO_PROSP`): "Todos" por defecto, con los equipos de la gerencia elegida.
  - Cada filtro con una sola opción queda fijo en esa opción y deshabilitado.
  - Sin equipos a cargo (vendedor común), los dos se ocultan y la descarga sigue como hoy.
  - Los equipos dados de baja se listan como "<equipo> (baja)" y los equipos sin gerencia se agrupan
    en "Sin gerencia".
- `V_PROSPECTACION_MOVIL` agrega al final `COD_GERENCIA_VENTA`, `COD_VENDEDOR_GERENTE` y
  `COD_VENDEDOR_DIRECTOR`.
- **BREAKING (interno)**: `PROC_LIST_PROSPECCIONES_VEND` agrega al final los parámetros
  `P_COD_GERENCIA` y `P_COD_EQUIPO`. Su único consumidor es este formulario, que se actualiza en el
  mismo change.
- SPs nuevos para las listas de los filtros, con un privado común que resuelve qué equipos ve el
  vendedor.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `crm_cotizaciones/descarga-prospecciones-vendedor`: cambia el alcance (agrega gerente y director),
  se agregan los filtros de gerencia y equipo y las columnas nuevas de la vista.

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/111741610-crm_cotizaciones/` (`abm/crm_cotizaciones`,
  `COD_PROCESO_SISTEMA` 111741610). Hoy no está montado: hay que volver a tomarlo (`jkmate-form-checkout`).
  - Controles nuevos: dos SELECT AJAX (17) y un HTMLBOX (29) de estilos dentro de `PANEL_PROSPECCIONES`.
  - Eventos: `FORM_SCRIPTS` y `FORM_ONLOAD` (existentes, se editan). La cascada se arma en
    `onSelectItem` de la instancia `SelectJKMT`.
  - Sin cambios en el listado de cotizaciones (`cargarCotizaciones`, `selVendedores`).
- **Tools MCP**: `tomar_formulario_vcs` (vía `jkmate-form-checkout`), `crear_control`,
  `mover_control` (si hace falta), `crear_webservice_desde_procedure`,
  `consultar_parametros_webservice`, `agregar_parametro_webservice`/`modificar_webservice`,
  `compilar_y_previsualizar`, `capturar_vista_previa_formulario`.
- **Cambios de BD** (scripts en `db-scripts/crm_cotizaciones/pendientes/`, respaldo en `rollback/`):
  - `V_PROSPECTACION_MOVIL`: `CREATE OR ALTER VIEW` con 3 columnas nuevas al final.
  - `PRV_LIST_EQUIPOS_ALCANCE_VEND`: SP privado nuevo.
  - `PROC_LIST_GERENCIAS_ALC_VEND` y `PROC_LIST_EQUIPOS_ALC_VEND`: SPs nuevos de lista.
  - `PROC_LIST_PROSPECCIONES_VEND`: `CREATE OR ALTER` con 2 parámetros nuevos y el alcance ampliado.
- **Dependencias nuevas** en `dependencias/dependencias.json`: webservices
  `PROC_LIST_GERENCIAS_ALC_VEND` y `PROC_LIST_EQUIPOS_ALC_VEND`. El webservice
  `PROC_LIST_PROSPECCIONES_VEND` ya está declarado: se le agregan los dos parámetros y se actualiza su
  `SSQL`. Para eso el desarrollador tiene que tenerlo tomado en el IDE.
- **Consumidores de objetos existentes modificados** (`JKMT_DONDE_SE_USA`):
  - `PROC_LIST_PROSPECCIONES_VEND` (riesgo ALTO por cambio de firma): lo usan solo
    `abm/crm_cotizaciones` (`FORM_SCRIPTS`, `descargarProspecciones()`) y el webservice del mismo
    nombre. Los dos se actualizan en este change.
  - `V_PROSPECTACION_MOVIL` no es SP/webservice/browser/reporte, así que `JKMT_DONDE_SE_USA` no aplica.
    Su consumidor conocido es `PROC_LIST_PROSPECCIONES_VEND`. Riesgo BAJO: solo se agregan columnas al
    final.
- **Todos los clientes**: la vista y los SPs viajan por migración al archivar. En jardines-paraguay-test
  (una copia) la vista todavía es la vieja y los datos llegan hasta el 22/10. Hay que llevarle antes la
  versión del change anterior para probar ahí.
