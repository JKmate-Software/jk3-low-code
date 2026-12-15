**Tarea JKmate:** #7116 -- Agregar checks de tipos de notificacion faltantes en panel de filtros de Notificaciones

## Why

El panel flotante de filtros de `abm/notificaciones` (`PANEL_FILTROS_NOTIF`) solo ofrece check de
tipo para 4 de los 6 `COD_TIPO_NOTIF` que existen hoy en `TIPO_NOTIF_TICKET`. Los tipos 5 ("Ticket
asignado") y 6 ("Evento de ticket agendado") no tienen check en el panel ni entrada en el
diccionario `IDS_CHECK_TIPO_NOTIF` del evento de formulario, por lo que hoy es imposible filtrar la
grilla por esos dos tipos desde la UI, aunque el procedure que las trae ya los soporta.

## What Changes

- Agregar al panel `PANEL_FILTROS_NOTIF` dos checks nuevos: `CHK_TIPO_NOTIF_5` ("Ticket asignado") y
  `CHK_TIPO_NOTIF_6` ("Evento de ticket agendado"), mismo tipo de control y layout responsive que los
  existentes `CHK_TIPO_NOTIF_1`..`CHK_TIPO_NOTIF_4`.
- Actualizar el diccionario `IDS_CHECK_TIPO_NOTIF` y la función `aplicarFiltrosNotif` en
  `eventos/170771189-FORM_SCRIPTS.js` para incluir las claves 5 y 6.
- Verificar end-to-end (no solo por lectura de código) que `PROC_LIST_NOTIF_MSJ_TICKET` filtra
  correctamente por los tipos 5 y 6, solos y combinados con los demás; ajustar el procedure o el
  webservice si aparece algún caso no contemplado.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `notificaciones/panel-filtros`: el panel `PANEL_FILTROS_NOTIF` pasa a incluir un check por cada uno
  de los 6 `COD_TIPO_NOTIF` vigentes (no solo 4), y el requirement que hoy dice que un
  `COD_TIPO_NOTIF` nuevo "requiere agregar su check correspondiente como tarea de desarrollo aparte"
  queda cumplido para los tipos 5 y 6.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170771189-notificaciones/` -- formulario
  "Notificaciones Portal" (`COD_PROCESO_SISTEMA` 170771189), panel `PANEL_FILTROS_NOTIF`
  (`COD_PROCESO_SISTEMA_CONTROL` 170772739), evento `eventos/170771189-FORM_SCRIPTS.js`.
- **Tools MCP para el cambio estructural**: `crear_control` (los dos checks nuevos, mismo
  `COD_TIPO_CONTROL` 2 y `RESPONSIVE` "col-md-3" que los existentes), seguido de
  `compilar_y_previsualizar`. Edición directa del `.js` del evento ya existente (no requiere
  `crear_evento_control`/`crear_evento_formulario`, pero sí recompilar igual).
- **Cambios de BD**: sin cambios de esquema previstos -- `PROC_LIST_NOTIF_MSJ_TICKET` ya recibe
  `P_TIPOS_NOTIF` como CSV genérico. Si la verificación end-to-end revela que el procedure necesita
  ajuste, el script correspondiente se escribe en
  `db-scripts/170771189-notificaciones/pendientes/` (ver tasks.md) y queda condicionado a
  confirmación del desarrollador antes de ejecutarse.
- **Dependencias nuevas**: ninguna -- `PROC_LIST_NOTIF_MSJ_TICKET` ya está linkeado al formulario.
- **Consumidores de `PROC_LIST_NOTIF_MSJ_TICKET`** (vía `JKMT_DONDE_SE_USA`, evidencia de texto, no
  dependencia estructural garantizada) que podrían verse afectados si la verificación end-to-end
  (tasks.md, sección 3) termina requiriendo un ajuste del procedure/webservice:
  - `abm/detalleTicket` (riesgo MEDIO): invoca el mismo webservice en `FORM_SCRIPTS`.
  - `abm/detalleTicketInterno` (riesgo MEDIO): invoca el mismo webservice en `FORM_SCRIPTS`.
  - `abm/pruebaAdjuntos` (riesgo MEDIO): invoca el mismo webservice en `FORM_onLoad`.
  - `abm/notificaciones` (el propio formulario de este change) también lo invoca en `FORM_onLoad`
    además del `FORM_SCRIPTS` ya contemplado.
  Riesgo MEDIO porque el alcance de este change es "cambiar solo lógica interna, misma firma"
  (`P_TIPOS_NOTIF` ya es un CSV genérico) -- si al verificar aparece la necesidad de agregar/quitar/
  renombrar un parámetro o campo de resultado, ese riesgo pasa a ALTO y hay que volver a confirmar
  con el desarrollador antes de tocar el procedure.
