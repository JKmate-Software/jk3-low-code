**Tarea JKmate:** #6406 — Agregar columna Estado de Deuda del Crédito en grilla de detalle pendiente de cobro

## Why

En `abm/funeraria_calendario_cierre`, la modal de detalle de "Pendiente de Cobro" muestra por
servicio el monto adeudado, pero no distingue en qué estado está el crédito que genera esa deuda
(activo, en mora, etc.). El equipo de cobranzas necesita ver ese estado sin salir del formulario
para priorizar gestión.

## What Changes

- `PROC_GET_DET_PEND_COB_SERV_SEP` agrega un nuevo campo de salida `ESTADO_DEUDA` (texto resuelto
  desde `CREDITOS.COD_ESTADO_DEUDA` → `ESTADOS_DEUDAS.ESTADO`) y un nuevo campo `COD_CREDITO`
  (oculto, identificador de fila).
- **Cambio de granularidad de filas**: cuando un servicio tiene cuotas impagas de más de un
  crédito (créditos de facturas distintas del mismo servicio — caso real confirmado en los datos
  actuales), el procedure devuelve **una fila por crédito** en vez de una única fila agregada por
  servicio. La porción de deuda sin crédito asociado (comprobantes directos pendientes) se sigue
  devolviendo agregada en una fila sin `COD_CREDITO` ni `ESTADO_DEUDA`.
- `gridDetallePendCobro` agrega la columna visible "Estado de Deuda" mapeada a `ESTADO_DEUDA`.
- La clave primaria oculta de la grilla deja de ser `COD_SERVICIO_SEPELIO` (ya no es única por
  fila con el nuevo grain) y pasa a un campo que sí identifica de forma única cada fila.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `funeraria_calendario_cierre/detalle-pendiente-cobro`: cambia el contrato de salida del
  procedure de detalle y la granularidad de las filas devueltas cuando hay más de un crédito por
  servicio; agrega la columna de estado de deuda a la grilla.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1125813940-funeraria_calendario_cierre/`
  (grilla `gridDetallePendCobro`, `COD_PROCESO_SISTEMA_CONTROL 11258263`); evento
  `pendienteCobroBtn_CLICK` no cambia su lógica (solo recibe más columnas en la respuesta).
- **Tools MCP para el cambio estructural**: `agregar_columna_grilla` (columna "Estado de Deuda")
  y `modificar_columna_grilla` (quitar `CLAVE_PRIMARIA` de `COD_SERVICIO_SEPELIO`, agregarla al
  nuevo campo clave) sobre `gridDetallePendCobro`.
- **Cambios de BD**: `CREATE OR ALTER PROCEDURE PROC_GET_DET_PEND_COB_SERV_SEP` — agrega campos de
  salida y cambia el agrupamiento interno de la consulta. Sin cambios de esquema de tablas
  (`CREDITOS.COD_ESTADO_DEUDA` y `ESTADOS_DEUDAS` ya existen). El script se escribe en
  `db-scripts/funeraria_calendario_cierre/pendientes/` y espera confirmación del desarrollador
  antes de aplicarse.
- **Dependencias nuevas**: ninguna — `PROC_GET_DET_PEND_COB_SERV_SEP` ya está linkeado en
  `dependencias/dependencias.json`.
- **Consumidores existentes del procedure modificado** (`JKMT_DONDE_SE_USA`): un único consumidor,
  el propio formulario `abm/funeraria_calendario_cierre` (el mismo evento que este change
  actualiza). Riesgo: **BAJO** — se agregan campos de salida, no se quita ni renombra ninguno de
  los ya existentes (`CODIGO`, `FECHA_INICIO`, `FALLECIDO`, `MONTO` mantienen su significado), y no
  hay otro consumidor externo que pueda verse afectado por el cambio de granularidad de filas.
