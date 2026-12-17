# Proposal

## Why

PROMED necesita saber quien y cuando modifico la cabecera de una lista de precios (vigencia, categoria, moneda, redondeo, etc.). Hoy el detalle de la lista ya tiene auditoria y el boton "Ver Historial" (`AUDITORIA_DET_LISTA_PRECIO`), pero la cabecera (`LISTAS_PRECIOS_ARTICULOS`) no deja ningun registro. Es un pendiente de la ronda de pruebas del 2026-12-16; Promed lo pidio junto con el boton "Ver registro de modificaciones".

## What Changes

- Nueva tabla `AUDITORIA_LISTA_PRECIO_CAB` con una foto de las columnas de la pestana Configuracion (mas el nombre) cada vez que se da de alta o se modifica una lista, con usuario, fecha y hora y accion (`ALTA`, `MODIFICACION`, `INICIAL`).
- Nuevo procedure `PROC_INS_AUDIT_LISTA_PRECIO_CAB` (graba la foto leyendo el estado actual de la lista; no graba si la modificacion no cambio ninguna columna auditada) y `PROC_GET_AUDIT_LISTA_PRECIO_CAB` (devuelve el historial con descripciones y la lista de campos modificados respecto de la foto anterior).
- Formulario `abm/ListaPrecioArticulos` (1111210196): eventos `onAfterInsertRecord` y `onAfterUpdateRecord` llaman al webservice de alta de auditoria con el usuario logueado.
- Nuevo boton **Ver registro de modificaciones** junto a "Mostrar Lista de Precio" que abre una ventana con filtro por fechas y la tabla del historial (mismo patron que "Ver Historial" de Detalle Precios).
- Script opcional de punto de partida: una fila `INICIAL` por cada lista existente, para que la primera modificacion posterior ya tenga contra que compararse.
- Fuera de alcance: auditar la baja de listas, las columnas de otras pestanas (Asociaciones, Redondeo por rangos), y cambios hechos desde otros formularios o scripts de base.

## Capabilities

### New Capabilities
- `lista_precio_articulos/auditoria-cabecera`: registro de las altas y modificaciones de la cabecera de una lista de precios y su consulta desde el formulario.

### Modified Capabilities
<!-- Ninguna: no hay spec previo del formulario. -->

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/1111210196-ListaPrecioArticulos/` (DESARROLLO; en Promed figura como "Lista de Precios Articulos JK3"). Eventos de formulario y `FORM_SCRIPTS`.
- **Tools MCP:** `crear_control` (boton y ventana con su contenido), `crear_evento_formulario` (`onAfterInsertRecord`, `onAfterUpdateRecord`), `crear_evento_control` (click del boton), `crear_webservice_desde_procedure` + `linkear_webservice_formulario` para los dos procedures, `compilar_y_previsualizar`.
- **Base de datos (scripts en `db-scripts/ListaPrecioArticulos/pendientes/`):** tabla, generador e indice nuevos y dos procedures nuevos; ningun objeto existente se modifica, por eso no hay `rollback/` (el `DROP` inverso va en el encabezado del script). Sin cambios en `LISTAS_PRECIOS_ARTICULOS`.
- **Dependencias nuevas en `dependencias.json`:** los dos webservices nuevos (`PROC_INS_AUDIT_LISTA_PRECIO_CAB`, `PROC_GET_AUDIT_LISTA_PRECIO_CAB`).
- **Riesgo:** bajo. La auditoria se graba despues de guardar la lista; si falla, la lista queda guardada y se avisa al usuario (ver design.md).
- **Entorno:** DESARROLLO esta desalineado con promed (el formulario cambio de nombre y la tabla de promed puede tener columnas extra); verificar el DDL contra `promed-test` antes de aplicar.
- **Trazabilidad:** sin tarea ni ticket asociados.
