**Tarea JKmate:** #7329 -- Funeraria Datos Generales (Futuro): bloquear edición con servicio terminado y corregir la reversión

# Proposal

## Why

En `abm/funeraria_datos_generales` se pueden modificar los datos de un servicio de sepelio aunque ya
esté terminado. En la instalación de Futuro (`PRJ_FUTURO`) un servicio terminado no debe modificarse,
salvo que antes se revierta su finalización.

Hoy "Revertir Servicio" no alcanza para reabrirlo: `PROC_REVERT_FINALIZ_SERV_SEP` borra
`COD_USUARIO_FIN_SERV` pero deja `FECHA_HORA_FIN_SERV`, que es el dato con el que la grilla de
`abm/consulta_serv_sepelio` muestra "Terminada".

## What Changes

- Con `PRJ_FUTURO` activo y el servicio terminado (`FECHA_HORA_FINALIZO` con valor),
  `funeraria_datos_generales` queda en solo lectura:
  - `ddlTipSer`, `ddlVendedor` y `ddlSuc` bloqueados; `obsservsep` de solo lectura.
  - `BTN_CONTINUAR` ("Modificar") deshabilitado.
  - Alta y baja de "Empresas Comparten el servicio" (`#plus`, `#minus`) ocultas.
- `PROC_REVERT_FINALIZ_SERV_SEP` borra también `FECHA_HORA_FIN_SERV`: un servicio revertido vuelve a
  "Activo" en la grilla y se puede editar de nuevo. Este cambio rige para **todas** las instalaciones.
- Sin `PRJ_FUTURO`, el formulario no cambia.

## Capabilities

### New Capabilities

- `funeraria_datos_generales/bloqueo-servicio-terminado`: cuándo los datos generales quedan en solo
  lectura según el estado del servicio y la instalación.
- `consulta_serv_sepelio/reversion-finalizacion-servicio`: qué datos de finalización se limpian al
  revertir un servicio terminado.

### Modified Capabilities

(ninguna; `funeraria_datos_generales/bloqueo-tipo-servicio-por-instalacion` rige `PRJ_PLENITUD` y no
cambia)

## Impact

- **Código/formulario afectado:**
  `JK3-ADA/Forms/1118515015-funeraria_datos_generales/eventos/1118515015-FORM_SCRIPTS.js`
  (`cargarDatos`, `insertarEntidadPres`, `agregarEntidadPrest`, `eliminarEntidadPres`,
  `guardarContinuar` y funciones nuevas).
- **Tools MCP:** ninguna de estructura; se edita un evento existente y se corre
  `compilar_y_previsualizar`.
- **Cambios de BD:** sin cambios de esquema. Se modifica la lógica de `PROC_REVERT_FINALIZ_SERV_SEP`,
  misma firma: `db-scripts/consulta_serv_sepelio/pendientes/PROC_REVERT_FINALIZ_SERV_SEP.sql`.
- **Consumidores del SP** (`JKMT_DONDE_SE_USA`): `abm/consulta_serv_sepelio` (riesgo MEDIO), webservice
  `Revertir_Ser_Sep`, en `FORM_SCRIPTS` y `CONTROL_FORM_100381120_CLICK`.
- **Lectores de `FECHA_HORA_FIN_SERV`**: `CONSULTA_SERV_SEPELIOS_JK3`, `PROC_GET_ESTADOS_SERVICIO_SEP`,
  `PROC_GET_ESTADO_LOGIS_SERV_SEP`, `PROC_GET_SERVICIOS_A_ASIGNAR`, `PROC_GET_CRONOGRAMA`, entre otros,
  pasan a ver un servicio revertido como no finalizado.
- **Dependencias nuevas:** ninguna; `Get_Serv_Sep_Fecha` ya devuelve `FECHA_HORA_FINALIZO`.
