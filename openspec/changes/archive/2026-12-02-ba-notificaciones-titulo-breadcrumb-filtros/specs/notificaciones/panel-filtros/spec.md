## Purpose

Permite acotar server-side el historial que trae `GRID_NOTIFICACIONES` en `abm/notificaciones` por
tipo de notificación, número de ticket y rango de fechas, con el mismo patrón de botón + contador +
panel flotante que ya usa `abm/misTareas`.

## ADDED Requirements

### Requirement: Botón de filtros con contador de filtros activos
`abm/notificaciones` SHALL mostrar un botón `BTN_FILTROS_NOTIF` que abre/cierra un panel flotante
(`togglePopoverFiltrosNotif`) y SHALL mostrar junto a él un contador con la cantidad de filtros
actualmente aplicados (tipo(s) seleccionados, ticket, fecha desde, fecha hasta cuentan cada uno por
separado), igual que `actualizarContadorFiltrosTareas` en `abm/misTareas`. El contador SHALL NOT
mostrarse (o mostrar 0) cuando no hay ningún filtro aplicado.

#### Scenario: Sin filtros aplicados
- **WHEN** el usuario abre `abm/notificaciones` sin haber aplicado ningún filtro
- **THEN** el botón de filtros no muestra contador (o muestra 0)

#### Scenario: Dos filtros aplicados
- **WHEN** el usuario aplica un filtro de tipo y un filtro de ticket
- **THEN** el contador del botón de filtros muestra "2"

### Requirement: Panel de filtros con checks de tipo, ticket y rango de fechas
El panel flotante SHALL incluir: un check por cada `COD_TIPO_NOTIF` existente en
`TIPO_NOTIF_TICKET` (catálogo real, consultado al abrir el formulario -- no hardcodeado a los tipos
1/2 ya mapeados en el JS actual), un input numérico para `COD_RECLAMO` (número de ticket), y dos
inputs de fecha (`FECHA_DESDE_FILTRO_NOTIF`, `FECHA_HASTA_FILTRO_NOTIF`) para acotar `FECHA_HORA`.

#### Scenario: Catálogo de tipos completo
- **WHEN** `TIPO_NOTIF_TICKET` tiene 5 tipos dados de alta
- **THEN** el panel de filtros muestra 5 checks, uno por cada tipo, con su `DESCRIPCION`

### Requirement: "Aplicar" filtra server-side y cierra el panel
El botón `BTN_BUSCAR_FILTROS_NOTIF` SHALL leer los valores vigentes del panel, invocar de nuevo
`PROC_LIST_NOTIF_MSJ_TICKET` con los parámetros de filtro correspondientes (tipo(s), `COD_RECLAMO`,
rango de fechas), actualizar el contador de filtros activos, recargar `GRID_NOTIFICACIONES` con el
resultado filtrado, y cerrar el panel. El filtrado SHALL resolverse en el `WHERE` del procedure
(server-side) y no sobre los registros ya cargados en el cliente.

#### Scenario: Aplicar filtro de ticket puntual
- **WHEN** el usuario ingresa `COD_RECLAMO = 456` y hace click en "Aplicar"
- **THEN** `PROC_LIST_NOTIF_MSJ_TICKET` se invoca de nuevo con el parámetro de ticket en `456`, la
  grilla muestra solo notificaciones de ese ticket, el contador pasa a "1" y el panel se cierra

#### Scenario: Aplicar rango de fechas incluye los límites del día
- **WHEN** el usuario ingresa fecha desde = hoy y fecha hasta = hoy y hace click en "Aplicar"
- **THEN** el filtro aplicado cubre desde las 00:00:00 de hoy hasta las 23:59:59 de hoy (`FECHA_HORA`
  dentro de ese rango), sin excluir notificaciones de última hora del día

### Requirement: "Limpiar" resetea todos los filtros
El botón `BTN_LIMPIAR_FILTROS_NOTIF` SHALL resetear cada control del panel (ningún tipo marcado,
ticket vacío, fechas vacías), volver a invocar `PROC_LIST_NOTIF_MSJ_TICKET` sin parámetros de filtro
(mismo comportamiento que antes de este change), y dejar el contador en 0.

#### Scenario: Limpiar con filtros aplicados
- **WHEN** el usuario tiene un filtro de tipo y un rango de fechas aplicados y hace click en
  "Limpiar"
- **THEN** la grilla vuelve a mostrar el historial completo (hasta 100, sin filtrar) y el contador
  queda en 0
