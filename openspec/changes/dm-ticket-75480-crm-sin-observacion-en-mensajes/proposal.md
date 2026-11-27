**Tarea JKmate:** #6975 -- CRM: no mostrar la observación del prospecto/evento en mensajes del cliente (Jardín de la Paz)
**Ticket JKmate:** #75480 -- CARGA DE EVENTOS CRM

## Why

Cada gestión que se guarda desde el CRM (alta o modificación de un prospecto o de un evento) copia el texto de la observación (notas) en `MENSAJES_CLIENTES`, y ese texto aparece en los mensajes del cliente. Jardín de la Paz-Asunción pidió que la observación no aparezca ahí (el ticket está redactado al revés; el pedido real se confirmó internamente). La fila no se puede eliminar: `DET_RECLAMOS_CLIENTES.COD_MENSAJE_CLIENTE` es NOT NULL con FK, y de ese reclamo sale el resultado de cada gestión que usan los listados y las estadísticas del CRM.

Además, el frame de prospecto completa la categoría, el resultado y la comercializadora con valores fijos en el JS para `PRJ_PY_JDPAZ`. Hay que sacarlos de ahí para que salgan de la configuración de cada base. Y el JS manda las fechas en formato de 12 horas, así que las gestiones y agendas de la tarde quedan grabadas como de la madrugada.

## What Changes

- `PROC_SET_MENSAJE_RECLAMO_MOVIL`: la fila de `MENSAJES_CLIENTES` se sigue grabando (con su reclamo y su detalle), pero `MENSAJE` pasa a ser `<categoría> - <resultado>` (por ejemplo, "PROSPECTO - No contesta") en lugar del texto de la observación. Aplica a **todos los clientes** y a los tres llamadores (`MM_PROC_SET_PROSPECCION_MOVIL`, `MM_PROC_SET_PROSPECCION_MOVILB`, `MM_PROC_SET_PROSPECCION_MOVILB2`). La observación sigue guardada en `PROSPECTACION_MOVIL.MENSAJE` (de ahí la lee el detalle del CRM) y en la descripción del evento.
- `PROC_SET_MENSAJE_RECLAMO_MOVIL`: con categoría NULL o negativa devuelve `RESULTADO` = -1 y un `MENSAJE_ERROR` explicativo. Hoy devuelve `RESULTADO` NULL y no graba nada. `MOVIL` y `MOVILB` no leen `RESULTADO`, así que no les cambia el comportamiento.
- `MM_PROC_SET_PROSPECCION_MOVILB2`:
  - Resuelve los valores por defecto **antes de grabar nada**: categoría desde `CRM_CAT`, resultado desde `CRM_ASIP` (ya existían) y comercializadora desde la macro nueva `CRM_COMERC`.
  - Si después de leer la configuración falta la categoría o el resultado, devuelve `SALIDA` = -1 con el motivo y no graba prospecto, domicilio ni prospección. Hoy, sin categoría, graba la prospección, devuelve OK y no deja mensaje ni reclamo. Sin resultado, falla por el NOT NULL de `DET_RECLAMOS_CLIENTES`.
  - `IF (:RESULTADO <> 1)` pasa a `IF (:RESULTADO IS DISTINCT FROM 1)`.
  - Misma firma: 36 parámetros y salida `COD_PROSPECTACION_MOVIL`/`SALIDA`/`MENSAJE_SALIDA`.
- `CONFIGURACION_GENERAL`: alta de la macro `CRM_COMERC` (sin valor en DESARROLLO).
- `abm/frame_editar_prospecto_crm`, `FRAME_PROSPECTO_GuardarCliente`:
  - Se comentan los tres defaults de `PRJ_PY_JDPAZ` (comercializadora 2001454, categoría 16, resultado 5). Los de `PRJ_ROVIEDO` quedan intactos.
  - `FECHA_HORA` y `FECHA_HORA_AGENDA` se arman en formato de 24 horas (`HH` en lugar de `hh`).
- Fuera de alcance:
  - Validar antes de grabar el error de usuario sin agenda y deshacer todo si falla (grupo 2 del comentario de la tarea).
  - Respetar `IN_COD_RECLAMO` y no abrir un reclamo nuevo por gestión.
  - Limpieza de código muerto y `MAX+1` en `GRUPOS_PROSPECTOS_CLIENTES.CODIGO`.
  - Corregir los mensajes y las horas ya grabados.
  - Cargar las macros en las bases de clientes (lo hace el desarrollador en el pase; ver design.md).

## Capabilities

### New Capabilities
- `crm_agenda/registro-gestion-crm`: qué se graba en `MENSAJES_CLIENTES` y en el reclamo por cada gestión del CRM, de dónde salen la categoría, el resultado y la comercializadora cuando no llegan, y qué responde el SP cuando faltan.
- `frame_editar_prospecto_crm/envio-gestion-crm`: qué valores manda el frame de prospecto al guardar (sin defaults fijos para Jardín de la Paz, fechas en 24 horas).

### Modified Capabilities
(ninguna: `crm_agenda/actualizacion-prospecto-al-guardar-evento` no cambia; la firma y el alta o actualización del prospecto quedan igual)

## Impact

- **Código/formularios afectados**:
  - `JK3-ADA/Forms/111741600-frame_editar_prospecto_crm/eventos/111741600-FORM_SCRIPTS.js` (`FRAME_PROSPECTO_GuardarCliente`). Hay que tomar el formulario en DESARROLLO.
  - Consumidores de `setProspeccionMovilB_2` (`MM_PROC_SET_PROSPECCION_MOVILB2`) según `JKMT_DONDE_SE_USA`, todos de **riesgo MEDIO** (cambia lógica interna, misma firma): `abm/crm_agenda`, `abm/crm_calendario_prospeccion`, `abm/crm_clientes`, `abm/crm_datos_cliente`, `abm/crm_inicio`, `abm/crm_prospeccion_nuevo`, `abm/crm_prospectacion`, `abm/frame_editar_prospecto_crm`, `abm/widget_cotizar_producto`. Cambio visible: si no mandan acción o resultado y la base no tiene `CRM_CAT`/`CRM_ASIP`, ahora reciben `SALIDA` = -1 con el motivo.
  - `PROC_SET_MENSAJE_RECLAMO_MOVIL` (riesgo MEDIO, misma firma): lo llaman `MM_PROC_SET_PROSPECCION_MOVIL` y `MM_PROC_SET_PROSPECCION_MOVILB` (webservice `setProspeccionMovilB`, mismos 9 formularios por búsqueda de texto, y posiblemente la app móvil por fuera de JK3). Para ellos solo cambia el texto del mensaje del cliente.
  - Mensajes del cliente, en todas las bases: las gestiones nuevas del CRM se ven como "categoría - resultado", sin la observación.
- **Tools MCP para cambio estructural**: ninguna (solo se edita el JS de un evento existente; después, `compilar_y_previsualizar`).
- **Cambios de BD**:
  - `CREATE OR ALTER PROCEDURE PROC_SET_MENSAJE_RECLAMO_MOVIL`: `db-scripts/crm_agenda/pendientes/01-proc-set-mensaje-reclamo-movil-sin-observacion.sql`.
  - `CREATE OR ALTER PROCEDURE MM_PROC_SET_PROSPECCION_MOVILB2`: `db-scripts/crm_agenda/pendientes/02-mm-proc-set-prospeccion-movilb2-defaults-config.sql`.
  - `INSERT` de la macro `CRM_COMERC` en `CONFIGURACION_GENERAL`: `db-scripts/crm_agenda/pendientes/03-configuracion-general-crm-comerc.sql`.
  - Respaldos previos de los dos SPs en `db-scripts/crm_agenda/rollback/`. Sin cambios de esquema.
- **Dependencias nuevas**: ninguna (`setProspeccionMovilB_2` ya está linkeado al frame).
