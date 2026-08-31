## Why

En `abm/contratos_agregados`, la grilla `GRILLA_AGREGADOS` (y su reporte linkeado
`reporteContratosAgregados`) existen para que se revisen/autoricen las altas sobre un contrato,
pendientes o ya aprobadas. Ambos leen exclusivamente de `PROC_GET_CONTRATOS_AGREGADOS`, que hoy
solo cubre el alta de una persona nueva en el contrato (`CONFIG_CUOTA_PER_CLIENTES` /
`CONFIG_CUOTA_PER_CLI_TEMP`). Cuando en `100841137-modificarcontratos` se agrega un plan adicional
individual a un integrante que YA está en el contrato (`clickPlanAdicInd()` ->
`ws_crm_agregar_plan_grupal_a_contrato` -> `PROC_INSERT_ADIC`, que inserta en
`CONFIG_CLIENTE_SERV_ADIC_TEMP`), esa alta queda invisible en `abm/contratos_agregados`: no pasa
por el mismo circuito de revisión/aprobación que un agregado nuevo, a pesar de que también implica
un costo/cobertura adicional sobre el contrato.

## What Changes

- `PROC_GET_CONTRATOS_AGREGADOS` agrega dos ramas UNION nuevas, simétricas a las dos existentes,
  para cubrir el plan adicional individual sobre un integrante ya existente:
  - Autorizado: `CONFIG_CLIENTE_SERV_ADIC` (contraparte definitiva de `_TEMP`, poblada por
    `ACT_CONFIG_DESDE_TEMP`) join `PRE_CONFIG_PENDIENTES` por
    `FECHA_ALTA = CAST(P.FECHA_HORA_LLENADO AS DATE)`.
  - Pendiente sin autorizar: `CONFIG_CLIENTE_SERV_ADIC_TEMP` (staging poblada por
    `PROC_INSERT_ADIC`) con lógica equivalente a la rama pendiente existente.
- Se agrega una columna de salida al procedure (ej. `TIPO_AGREGADO`) que distingue "Agregado nuevo"
  (ramas actuales) de "Plan adicional a integrante existente" (ramas nuevas), para que quien revise
  la grilla no confunda un alta de persona con un alta de plan sobre alguien que ya estaba.
- `GRILLA_AGREGADOS` (control `100841137...` no aplica acá, es en `abm/contratos_agregados`) agrega
  la columna correspondiente a `TIPO_AGREGADO` para mostrar esa distinción en pantalla.
- Alcance acotado al caso individual (`PROC_INSERT_ADIC` / `CONFIG_CLIENTE_SERV_ADIC[_TEMP]`); el
  caso grupal (`PROC_INSERT_ADIC_GRUPAL`) queda explícitamente fuera.
- El circuito de estados (Pendiente/Aprobado/Auditoria/Rechazado, vía
  `PRE_CONFIG_PENDIENTES.ESTADO_COTIZACION`) se reutiliza sin cambios — ya se genera al
  solicitar/guardar cambios en `abm/modificarcontratos`, no es parte de este change.

## Capabilities

### New Capabilities
- `contratos_agregados/planes-adicionales-individuales`: visibilidad, en el circuito de revisión
  de `abm/contratos_agregados`, de un plan adicional individual agregado a un integrante que ya
  está en el contrato — distinguido explícitamente de un alta de agregado nuevo.

### Modified Capabilities
(ninguna — no existe spec previo para `abm/contratos_agregados` en `openspec/specs/`)

## Impact

- **Código/formulario afectado**: ninguno del lado del formulario `100841137-modificarcontratos`
  (no se toca `clickPlanAdicInd()` ni `PROC_INSERT_ADIC` — solo se lee lo que ya escriben). Del
  lado de `abm/contratos_agregados` (COD_PROCESO_SISTEMA=111741486): agregar columna a
  `GRILLA_AGREGADOS` para `TIPO_AGREGADO`, y revisar `FORM_SCRIPTS.js` si construye la grilla a
  mano (a confirmar en design/tasks, la carpeta no está montada todavía en este workspace).
- **Tools MCP para el cambio estructural**: `agregar_columna_grilla` sobre `GRILLA_AGREGADOS` para
  la nueva columna `TIPO_AGREGADO`; posible `modificar_columna_salida_browser`/ajuste del reporte
  si el reporte Stimulsoft (`reporteContratosAgregados`) necesita mostrarla también.
- **Cambios de BD**: sí — `PROC_GET_CONTRATOS_AGREGADOS` se modifica (2 ramas UNION nuevas + columna
  de salida `TIPO_AGREGADO`). El script queda en
  `db-scripts/100841137-modificarcontratos/pendientes/` (a confirmar la carpeta exacta con el
  desarrollador, dado que el procedure es compartido y no pertenece a un único formulario) hasta
  confirmación explícita antes de aplicarse. Sin cambios de esquema de tablas — se reutilizan
  `CONFIG_CLIENTE_SERV_ADIC` y `CONFIG_CLIENTE_SERV_ADIC_TEMP`, ya existentes.
- **Dependencias nuevas**: ninguna — `PROC_GET_CONTRATOS_AGREGADOS` ya está linkeado como
  webservice (`COD_METODO_WEBSERVICE=111741061`) tanto al formulario como al reporte.
