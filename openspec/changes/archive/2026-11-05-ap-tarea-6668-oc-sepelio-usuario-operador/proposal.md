**Tarea JKmate:** #6668 -- Analizar por qué reasignar_articulos genera las OC con usuario admin en Plenitud

# Proposal

## Why

Las órdenes de compra que genera **Guardar Cambios** (`CONTROL_FORM_100381505`) del formulario
`reasignar_articulos` quedan con `COD_USUARIO = 0` (`admin`) en `COMPROBANTES_PROVEEDORES`, en vez del
usuario que operó. La causa está en `PROC_GENE_ORDENES_SERV_SEP_JK3`: recibe `COD_USUARIO` pero en el
`INSERT INTO COMPROBANTES_PROVEEDORES` graba un `0` fijo. El mismo SP sí usa `:COD_USUARIO` en
`CIRCUITO_PROCESO_HISTORIAL`, así que el usuario real queda registrado en el historial del circuito.

En la copia local de Plenitud (2026-08-15) hay 7 OC afectadas (`C-0001-00000001` a `C-0001-00000007`,
del 27/05/2026 al 12/08/2026). En producción puede haber más. En DESARROLLO no hay ninguna.

## What Changes

- **Corrección de datos (Plenitud)**: script `UPDATE` que asigna a cada OC afectada el usuario del
  primer registro de `CIRCUITO_PROCESO_HISTORIAL` de ese comprobante (el que grabó el propio SP), con
  un respaldo previo de las filas afectadas.
- **SP**: `PROC_GENE_ORDENES_SERV_SEP_JK3` graba `:COD_USUARIO` en `COMPROBANTES_PROVEEDORES.COD_USUARIO`
  en lugar del `0` fijo. La firma no cambia.
- **Front**: el evento `CONTROL_FORM_100381505_CLICK` envía `COD_USUARIO: _cod_usuario`, igual que el
  resto del formulario, en lugar de `_usuario.COD_USUARIO`. Hoy los dos valen lo mismo. El cambio es
  solo para unificar.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `reasignar_articulos/asignacion-proveedor-articulos`: se agrega el requisito de que cada orden
  generada por **Guardar Cambios** quede registrada con el usuario que operó el formulario.

## Impact

- **Formulario**: `JK3-ADA/Forms/100385023-reasignar_articulos/eventos/100385023-100381505-CONTROL_FORM_100381505_CLICK.js`
  (evento existente, edición directa del `.js` y `compilar_y_previsualizar`). Sin cambios de estructura,
  sin tools `crear_*`/`modificar_*`.
- **BD**:
  - `CREATE OR ALTER PROCEDURE PROC_GENE_ORDENES_SERV_SEP_JK3`, con la misma firma y solo un cambio de
    lógica interna. Script en `db-scripts/reasignar_articulos/pendientes/`, con su respaldo en `rollback/`.
  - `UPDATE COMPROBANTES_PROVEEDORES` de corrección de datos, con destino Plenitud. Como `db-scripts/`
    nunca se aplica en una base de cliente, lo corre el desarrollador a mano en Plenitud. En DESARROLLO
    afecta 0 filas.
- **Consumidores (`JKMT_DONDE_SE_USA`)**: `PROC_GENE_ORDENES_SERV_SEP_JK3` lo usa solo el webservice
  `Insertar_Orden_Serv_Sep`, desde `abm/reasignar_articulos` → `CONTROL_FORM_100381505_CLICK`
  (**riesgo MEDIO**: cambia la lógica interna y la firma se mantiene).
- **Dependencias**: no hay que declarar ninguna nueva en `dependencias.json`.
- **Fuera de alcance**: el `COD_USUARIO = 65` fijo bajo `PRJ_SANTA_ROSA` (filtros de perfil/circuito,
  no relacionado) y los comprobantes `I-0101-*` que repiten la observación, que ya tienen el usuario
  correcto.
