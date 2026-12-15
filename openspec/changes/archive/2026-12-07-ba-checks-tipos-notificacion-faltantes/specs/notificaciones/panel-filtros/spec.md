## MODIFIED Requirements

### Requirement: Panel de filtros con checks de tipo, ticket y rango de fechas
El panel flotante `PANEL_FILTROS_NOTIF` SHALL incluir: un check nativo por cada `COD_TIPO_NOTIF` de
`TIPO_NOTIF_TICKET` dado de alta (`CHK_TIPO_NOTIF_1`..`CHK_TIPO_NOTIF_6`, uno por tipo real confirmado
por consulta a la tabla -- controles fijos agregados con `crear_control`, no renderizados
dinámicamente por JS contra el catálogo en cada apertura del formulario), un input numérico
`INPUT_COD_RECLAMO_FILTRO_NOTIF` (número de ticket), y dos inputs de fecha
(`FECHA_DESDE_FILTRO_NOTIF`, `FECHA_HASTA_FILTRO_NOTIF`) para acotar `FECHA_HORA`. Un nuevo
`COD_TIPO_NOTIF` dado de alta en `TIPO_NOTIF_TICKET` después de este change requiere agregar su check
correspondiente como tarea de desarrollo aparte -- no aparece solo.

#### Scenario: Catálogo de tipos vigente al implementar
- **WHEN** `TIPO_NOTIF_TICKET` tiene dados de alta los 6 `COD_TIPO_NOTIF` vigentes (1 a 6)
- **THEN** el panel de filtros muestra 6 checks (`CHK_TIPO_NOTIF_1`..`CHK_TIPO_NOTIF_6`), uno por cada
  tipo, con su `TITULO` correspondiente

#### Scenario: Filtrar por "Ticket asignado"
- **WHEN** el usuario tilda `CHK_TIPO_NOTIF_5` ("Ticket asignado") y hace click en
  `BTN_BUSCAR_FILTROS_NOTIF`
- **THEN** `PROC_LIST_NOTIF_MSJ_TICKET` se invoca con `P_TIPOS_NOTIF` incluyendo `5`, y la grilla
  muestra solo notificaciones con `TIPO_NOTIF = 5`

#### Scenario: Filtrar por "Evento de ticket agendado"
- **WHEN** el usuario tilda `CHK_TIPO_NOTIF_6` ("Evento de ticket agendado") y hace click en
  `BTN_BUSCAR_FILTROS_NOTIF`
- **THEN** `PROC_LIST_NOTIF_MSJ_TICKET` se invoca con `P_TIPOS_NOTIF` incluyendo `6`, y la grilla
  muestra solo notificaciones con `TIPO_NOTIF = 6`

#### Scenario: Combinar tipos nuevos y existentes
- **WHEN** el usuario tilda `CHK_TIPO_NOTIF_5`, `CHK_TIPO_NOTIF_6` y `CHK_TIPO_NOTIF_1` y hace click
  en `BTN_BUSCAR_FILTROS_NOTIF`
- **THEN** `PROC_LIST_NOTIF_MSJ_TICKET` se invoca con `P_TIPOS_NOTIF` incluyendo `1`, `5` y `6`, y la
  grilla muestra la unión de notificaciones de esos tres tipos

### Requirement: "Limpiar" resetea todos los filtros
El botón `BTN_LIMPIAR_FILTROS_NOTIF` (función `limpiarFiltrosNotif`) SHALL resetear cada control del
panel (ningún `CHK_TIPO_NOTIF_*` marcado, incluyendo `CHK_TIPO_NOTIF_5` y `CHK_TIPO_NOTIF_6`,
`INPUT_COD_RECLAMO_FILTRO_NOTIF` vacío, `FECHA_DESDE_FILTRO_NOTIF`/`FECHA_HASTA_FILTRO_NOTIF`
vacíos), volver a invocar `PROC_LIST_NOTIF_MSJ_TICKET` sin parámetros de filtro (mismos sentinels de
"sin filtro", mismo comportamiento que antes de este change), y dejar el contador en 0.

#### Scenario: Limpiar con filtros aplicados
- **WHEN** el usuario tiene un filtro de tipo y un rango de fechas aplicados y hace click en
  `BTN_LIMPIAR_FILTROS_NOTIF`
- **THEN** la grilla vuelve a mostrar el historial completo (hasta 100, sin filtrar) y el contador
  queda en 0

#### Scenario: Limpiar con los tipos nuevos tildados
- **WHEN** el usuario tiene `CHK_TIPO_NOTIF_5` y `CHK_TIPO_NOTIF_6` tildados y hace click en
  `BTN_LIMPIAR_FILTROS_NOTIF`
- **THEN** ambos checks quedan destildados junto con el resto del panel, y el contador queda en 0
