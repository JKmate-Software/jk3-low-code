**Tarea JKmate:** #6975 -- CRM: no mostrar la observación del prospecto/evento en mensajes del cliente (Jardín de la Paz)
**Ticket JKmate:** #75480 -- CARGA DE EVENTOS CRM

## Why

En Jardín de la Paz, cada gestión de prospecto del CRM graba una fila en `MENSAJES_CLIENTES` con la observación del vendedor, y esas filas aparecen en la grilla de mensajes de `abm/consultageneralcliente`. El cliente no quiere verlas ahí. Reemplaza al change anulado `dm-ticket-75480-crm-sin-observacion-en-mensajes`: en lugar de cambiar lo que graba el CRM, se oculta al consultar, de forma configurable por categoría.

## What Changes

- Nueva columna `CAT_MENSAJE.OCULTA_EN_MENSAJES_CLIENTE` (`SMALLINT DEFAULT 0`): marca las categorías cuyos mensajes no se muestran en las consultas de mensajes del cliente.
- `PROC_GET_MENSAJES_CLIENTES` excluye los mensajes cuya categoría tenga la marca en 1. Los mensajes sin categoría o con categoría sin marca se siguen mostrando. Misma firma y mismas columnas de salida.
- En DESARROLLO y en todas las bases la marca queda en 0: sin configurarla, nada cambia.
- En Jardín de la Paz el desarrollador marca, fuera de `db-scripts/`, las categorías 16 PROSPECTO, 17 GESTIÓN DE VENTAS, 40 CONTACTO INICIAL, 41 CIERRE DE VENTA, 42 SEGUIMIENTO y 53 CAMPAÑA HOMENAJE (las 5 del combo "Tipo de evento" del CRM, `PROC_GET_CAT_MENSAJES_PROSP(1)`, más la 16, default JS de `PRJ_PY_JDPAZ`).
- No se toca el CRM, ni lo que se graba, ni ningún JS.

## Capabilities

### New Capabilities
- `consultageneralcliente/ocultar-mensajes-por-categoria`: las consultas de mensajes del cliente omiten las categorías marcadas como ocultas en `CAT_MENSAJE`.

### Modified Capabilities
(ninguna)

## Impact

- **Formulario objetivo**: `JK3-ADA/Forms/1002011519-consultageneralcliente/`, grilla `GRID_MENSAJE_USUARIOS` (webservice `GET_MENSAJES_X_CLIENTE`, llamado desde `FORM_SCRIPTS`, `OBS_GUARDAR_CLICK` y `BTN_GUARDAR_AGENDA_CLICK`). Sin cambios en el formulario. `GRILLA_CC` (`PROC_GET_MENSAJESCLIE_X_CLIE`) no se toca: ya filtra por `GESTION_COBRANZA = 1`.
- **Tools MCP estructurales**: ninguna.
- **BD**:
  - `ALTER TABLE CAT_MENSAJE ADD OCULTA_EN_MENSAJES_CLIENTE SMALLINT DEFAULT 0` (nuevo).
  - `CREATE OR ALTER PROCEDURE PROC_GET_MENSAJES_CLIENTES` (misma firma, solo lógica interna).
  - Scripts en `db-scripts/consultageneralcliente/pendientes/`, respaldo del SP en `rollback/`.
- **Dependencias nuevas**: ninguna.
- **Consumidores de `PROC_GET_MENSAJES_CLIENTES`** (`JKMT_DONDE_SE_USA`; webservices `GET_MENSAJES_X_CLIENTE`, `PROC_GET_MENSAJES_CLIENTE`, `PROC_GET_MENSAJES_CLIENTES`, `getMensajesClientes`). Todos riesgo **MEDIO** (cambia solo la lógica interna, misma firma). En una base con categorías marcadas, sus mensajes dejan de verse en todos ellos; sin marcas, no cambia nada:
  - `abm/consultageneralcliente`, `abm/clientes`, `abm/imputyfacturacion`, `abm/OtorgamientoTurnos`, `abm/ConsultaTurno`, `abm/AutorizarVenta`, `abm/AutorizarVentaTemporal`, `abm/autorizar_contrato_credito`, `abm/otorgamiento_de_servicios`, `abm/visualizar_estado_ventaxvendedor`, `abm/ConsultaMostradorServiciosSociales`, `abm/ficha_visaciones`, `abm/infoparcelas`, `abm/mensajes_clientes_frame`, `abm/consultageneralxcliente`, `abm/creditos`, `abm/pedido_placas`, `abm/contratos_exhumaciones`; reporte `DatosCliente`.
  - No afecta a `PROC_GET_MENSAJES_CLIENTES_EXT` ni `PROC_GET_MENSAJES_CLIENTES_AGG` (SPs distintos; aparecen en la búsqueda por coincidencia de texto).
- **Datos (jardines-paraguay-test)**: unos 23.700 mensajes con prospecto de esas categorías, más 198 de las mismas categorías cargados fuera del CRM, que también se ocultan (aceptado por el desarrollador).
- **Columnas descartadas**: `GESTION_PROSPECTOS` y `PROSPECCION` ya existen pero las usan ~15 SPs de paneles y pendientes del CRM; reutilizarlas cambiaría esos paneles.
