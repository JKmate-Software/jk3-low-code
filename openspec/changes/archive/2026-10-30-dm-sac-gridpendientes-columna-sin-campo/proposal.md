## Why

En el formulario SAC (`100384960-sac`), al buscar un cliente aparece el aviso
`DataTables warning: table id=DataTables_Table_1 - Requested unknown parameter 'COL_1003887_1' for row 0, column 1`.
El aviso sale de la grilla de pendientes del cliente (`gridPendientes`, control 1003887) e interrumpe la
operatoria del asistente cada vez que busca por documento, contrato, ticket o parcela.

Hay dos causas:

1. La columna `CONTROL_GRID_1003887_15` ("Acción") tiene `CAMPO` vacío. El motor de grillas
   (`api/cFuncionesGrillas.js:413`) le asigna entonces el nombre de dato `COL_1003887_<índice>`, que
   ninguna fila trae. El `CAMPO` `ACCION` que espera `GRIDPENDIENTES_ONPINTARCELDA.js` quedó cargado en
   el control grilla padre en vez de en la columna.
2. `BTNBUSCLI_CLICK.js` (control 1003834, botón "Buscar") llena `gridPendientes` con las filas crudas de
   `Get_Mens_Pend_Cli`, sin armar las columnas calculadas en JS (`BTNSEGUIMIENTO`, `BTNDOCUMENTOS`,
   `BTNMSJ`, `SEMAFORO`, `BTNFIN`, `MACRO_FORMULARIO`). Esas columnas sí las arman
   `seleccionarCliente` (`FORM_SCRIPTS.js`, vía "Ver Gestiones") y `BTNFILTRARPENDIENTES_CLICK.js`. Aun
   corregida la columna "Acción", el aviso pasaría a la siguiente columna faltante.

## What Changes

- La columna "Acción" (`CONTROL_GRID_1003887_15`) de `gridPendientes` pasa a tener `CAMPO = "ACCION"`.
- `BTNBUSCLI_CLICK.js` deja de llenar `gridPendientes`: se comentan, con fecha, las 4 llamadas a
  `Get_Mens_Pend_Cli` de las ramas documento, contrato, ticket y parcela. La búsqueda sigue llenando
  `gridBuscar` como hoy, y los pendientes se cargan al elegir "Ver Gestiones" (`seleccionarCliente`).
- Opcional (decidir en el apply): vaciar el `CAMPO` `ACCION` del control grilla padre 1003887, que no
  tiene efecto en una grilla.

## Capabilities

### New Capabilities

- `sac/pendientes-cliente`: carga de la grilla de gestiones pendientes del cliente en el SAC, sin
  avisos de DataTables y con el botón de ticket de autogestión en la columna "Acción".

### Modified Capabilities

(ninguna)

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/100384960-sac/` — grilla `gridPendientes` (control 1003887), columna
    `CONTROL_GRID_1003887_15`.
  - `JK3-ADA/Forms/100384960-sac/eventos/100384960-1003834-BTNBUSCLI_CLICK.js` (evento existente,
    edición directa del `.js`).
- **Tools MCP**: `modificar_columna_grilla` (columna "Acción"), opcionalmente `modificar_control`
  (grilla padre) y `compilar_y_previsualizar`.
- **Base de datos**: sin cambios de esquema ni datos. No se modifica ningún SP, webservice, browser ni
  reporte compartido, así que no hay consumidores externos afectados.
- **Dependencias**: `Get_Mens_Pend_Cli` (100388) y `Get_Mens_Pend_Cli_Band` (1003811) ya se linkearon
  al formulario el 2026-10-29, fuera de este change y a pedido del desarrollador. No hay dependencias
  nuevas.
- **Comportamiento visible**: después de buscar un cliente por documento, contrato, ticket o parcela, la
  solapa de pendientes ya no se llena sola con filas incompletas. Se llena completa al hacer clic en
  "Ver Gestiones", igual que en la búsqueda por nombre.
