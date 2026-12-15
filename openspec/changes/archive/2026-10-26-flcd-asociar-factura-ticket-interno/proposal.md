**Tarea JKmate:** #6464 -- Agregar funcionalidad "Asociar Factura" en detalleTicketInterno

## Why

Hoy, un ticket interno que quedó en resultado "PARA FACTURAR" (comprobante presupuesto aprobado
pendiente de facturar) no tiene forma, desde `detalleTicketInterno`, de vincular la Factura ya
emitida (desde otro lugar del sistema) y cerrarse como facturado. El paso queda manual y fuera de
este formulario.

## What Changes

- Nuevo botón "Asociar Factura" en `detalleTicketInterno`, visible solo para usuarios con
  `USUARIOS.PERMITE_FACTURAR = 1` (columna nueva).
- Al presionarlo, abre una modal con el browser `BrowserComprobantesXNro` para buscar el comprobante
  ya emitido por número (no se emite desde este formulario).
- Al confirmar la selección, un SP nuevo valida que el comprobante sea de tipo "Factura", lo vincula
  al ticket en `RECLAMOS_COMPROBANTES`, inserta un mensaje interno informando la asociación, y lleva
  el ticket al resultado existente `RESULTADOS_RECLAMOS.COD_RESULTADO_RECLAMO = 16` ("FACTURADO",
  que ya es un estado `FINALIZADO` en `ESTADOS_RECLAMOS`). No se crea ningún estado/resultado nuevo.
- El chequeo de permiso reutiliza el webservice `PROC_GET_USUARIOS_PRESUPUESTAN` (ya ejecutado una
  vez en `onLoad` para el botón "Asociar presupuesto"), sumándole la columna `PERMITE_FACTURAR` al
  SELECT, en vez de agregar una segunda llamada solo para este chequeo.

## Capabilities

### New Capabilities

- `detalle_ticket_interno/asociar-factura-ticket`: botón, modal de búsqueda de comprobante y cierre
  del ticket como facturado desde `detalleTicketInterno`.

### Modified Capabilities

(ninguna — no se modifica el comportamiento especificado de una capability existente; el cambio al
SELECT de `PROC_GET_USUARIOS_PRESUPUESTAN` es un detalle de implementación del chequeo de permiso,
no una requirement de negocio ya documentada en specs/)

## Impact

- **Formulario**: `JK3-ADA/Forms/170421176-detalleTicketInterno/` (control BUTTON nuevo + modal,
  evento `onClick` del botón, ajuste del `onLoad` existente en
  `eventos/170421176-FORM_SCRIPTS.js` para leer `PERMITE_FACTURAR` del mismo resultado que ya trae
  `PROC_GET_USUARIOS_PRESUPUESTAN`). Tools MCP: `crear_control` (botón), `linkear_browser_formulario`
  (`BrowserComprobantesXNro`), `crear_webservice_desde_procedure` + `linkear_webservice_formulario`
  (SP nuevo de asociación), `modificar_webservice`/re-generación del webservice existente de
  `PROC_GET_USUARIOS_PRESUPUESTAN` tras el `ALTER PROCEDURE`.
- **Base de datos**:
  - `ALTER TABLE USUARIOS ADD PERMITE_FACTURAR SMALLINT DEFAULT 0` (columna nueva).
  - `ALTER PROCEDURE PROC_GET_USUARIOS_PRESUPUESTAN` (ya existente, se modifica el SELECT).
  - SP nuevo de asociación (p. ej. `PROC_ASOCIAR_FACTURA_TICKET_PORTAL`), siguiendo el patrón de
    `PRV_CERRAR_RECLAMO` (inserts en `MENSAJES_CLIENTES` + `DET_RECLAMOS_CLIENTES`) y agregando el
    insert en `RECLAMOS_COMPROBANTES`.
  - Sin cambios de esquema en `RESULTADOS_RECLAMOS`/`ESTADOS_RECLAMOS`/`RECLAMOS_COMPROBANTES`: se
    reutilizan tal cual.
- **Dependencias nuevas a declarar en `dependencias/dependencias.json`**: browser
  `BrowserComprobantesXNro` y el webservice del SP nuevo de asociación.
- **Impact de `PROC_GET_USUARIOS_PRESUPUESTAN` modificado** (`JKMT_DONDE_SE_USA`): único consumidor,
  `abm/detalleTicketInterno` (`FORM_SCRIPTS`, el mismo formulario de este change) — riesgo BAJO
  (solo se agrega un campo de resultado, no se quita ni renombra nada de la firma existente).
