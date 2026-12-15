**Tarea JKmate:** #6009 -- Implementar formulario abm/salidasFunerariaInstalacion (clon de salidasFuneraria, instalacion en vez de destino final)

## Why

El formulario `abm/salidasFunerariaInstalacion` (COD_PROCESO_SISTEMA 1125813954) existe en la instancia pero está vacío: no hay pantalla operativa que muestre, para las salidas del día, la instalación involucrada en vez del destino final del servicio. Hoy solo existe la variante `abm/salidasFuneraria`, que muestra el destino final (entidad) y no cubre el caso de instalación.

## What Changes

- Clonar visualmente `abm/salidasFuneraria` en `abm/salidasFunerariaInstalacion`: mismo control HTMLBOX (HTML/CSS) y mismo evento `FORM_SCRIPTS` (reloj en vivo, navegación de día, resaltado de la fila "próxima", refresco automático cada 1 minuto), con `MODULO_FUNERARIA` activo y `COD_PLANTILLA_JK3 = 1117440`.
- Crear el stored procedure `PROC_GET_SALIDAS_FUN_DIA_INST` (29 caracteres, dentro del límite de 31 de Firebird 3 — `PROC_GET_SALIDAS_FUN_DIA_INSTALACION` sin abreviar excede el límite), equivalente a `PROC_GET_SALIDAS_FUN_DIA`, que en la columna `DESTINO` devuelve `ENTIDADES.NOMBRE` vía `SERVICIO_SEPELIO.COD_ENTIDAD_RET_INSTAL` (entidad de retiro de la instalación) en vez de `COD_ENTIDAD_DESTINO`. Decisión confirmada por el desarrollador: `COD_ENTIDAD_RET_INSTAL`, no `COD_INSTALADOR`.
- Crear el webservice DATASET_SQL correspondiente (`SELECT * FROM PROC_GET_SALIDAS_FUN_DIA_INST(@PFECHA)`) y linkearlo al nuevo formulario.

## Capabilities

### New Capabilities
- `salidas_funeraria_instalacion/listado-salidas-por-instalacion`: pantalla de solo lectura (dashboard) que lista, para el día seleccionado, las salidas funerarias con la instalación (entidad de retiro) como destino mostrado en pantalla, con navegación de día, reloj en vivo y refresco automático.

### Modified Capabilities
(ninguna — no se modifica `abm/salidasFuneraria`)

## Impact

- **Formulario afectado**: `abm/salidasFunerariaInstalacion` (COD_PROCESO_SISTEMA 1125813954), actualmente vacío — ruta completa a confirmar al tomarlo en el IDE (checkout por desarrollador, `JK3-ADA/Forms/1125813954-salidasFunerariaInstalacion/`).
- **Tools MCP para el cambio estructural**: `crear_control` (HTMLBOX), `crear_evento_formulario` (FORM_SCRIPTS), `modificar_control`/`modificar_json_reporte` según corresponda para plantilla y módulo, `crear_webservice_desde_procedure`, `linkear_webservice_formulario`, `compilar_y_previsualizar`.
- **Cambios de BD**: nuevo stored procedure `PROC_GET_SALIDAS_FUN_DIA_INST` (script SQL en `db-scripts/salidasFunerariaInstalacion/pendientes/`, no se ejecuta directo). No modifica `PROC_GET_SALIDAS_FUN_DIA` ni ningún objeto existente — es una creación nueva, no hay consumidores previos que medir con `JKMT_DONDE_SE_USA`.
- **Dependencias nuevas a declarar** en `dependencias/dependencias.json` del formulario: el nuevo webservice DATASET_SQL.
